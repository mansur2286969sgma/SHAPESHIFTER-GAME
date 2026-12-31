class_name StoryLevel
extends Node2D

## Common part of every story level: ground from a list of boxes, props and people, hints,
## checkpoints saved in the story save, falling back after death, the end-of-chapter card.
## A chapter overrides _setup, _decorate, _build_encounters, _begin and _tick.

const PlayerScene = preload("res://scenes/player/player.tscn")
const HudScene = preload("res://scenes/ui/hud.tscn")
const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

var level_id := "story"
var stage := "prologue"              # GameState.story_stage while this level is played
var solids: Array = []               # [left top, right bottom, one-way]
var spawns: Array = [Vector2(100, 270)]
var level_end := 2000.0
var biome := "forest"                # terrain style
var background := "forest"
var time := "day"                    # day / evening / night (forest only)
var ground_y := 300.0                # usual height of the ground, for the scenery
var camera_top := -260
var camera_bottom := 392             # lowest line the camera shows
var world_bottom := 720.0            # the ground is drawn down to here
var death_y := 520.0

var lend: Array = []                 # animals this level lends to the hero (keys 4, 5, 6)
var clock: RunClock                  # only in a run from the board (Runs)
var player: Player
var hud: CanvasLayer
var spawn_index := 0
var encounters: Array = []
var finished := false
var _talking := false
var _hint_panel: PanelContainer
var _hint_label: Label
var _hint_left := INF
var _hint_done := Callable()
var _hint_queue: Array = []

func _setup() -> void: pass
func _decorate() -> void: pass
func _build_encounters() -> void: pass
func _begin() -> void: pass
func _tick(_delta: float) -> void: pass
func _checkpoint_reached(_index: int) -> void: pass
func _after_fall() -> void: pass
func _deep_room() -> bool: return false      # a room below the world is no fall

func _ready() -> void:
	_setup()
	GameState.lend(lend)
	GameState.current_level_id = ""
	GameState.level_deaths = 0
	spawn_index = clampi(GameState.story_checkpoint, 0, spawns.size() - 1) if GameState.story_stage == stage else 0
	_build_ground()
	_decorate()
	_build_checkpoints()
	player = PlayerScene.instantiate()
	player.position = spawns[spawn_index]
	add_child(player)
	player.holds.enabled = true
	# the bird of the story is a real eagle
	var eagle := EagleForm.new()
	eagle.unlocked = GameState.is_form_unlocked("bird")
	player.available_forms["bird"] = eagle
	hud = HudScene.instantiate()
	add_child(hud)
	player.set_camera_limits(0, camera_top, int(level_end), camera_bottom)
	hud.setup_player(player)
	player.player_died.connect(_fall_back)
	_build_hint_panel()
	_build_encounters()
	for e in encounters:
		# fights before the checkpoint we continue from are already won
		e.is_cleared = e.right < spawns[spawn_index].x
		add_child(e)
	Lighting.apply(self)
	_begin()
	if GameState.running != "":
		clock = RunClock.new()
		clock.level = self
		add_child(clock)

func _physics_process(delta: float) -> void:
	if player == null:
		return
	if player.global_position.y > death_y and not _deep_room():
		_fall_back()
	_hint_left -= delta
	if _hint_done.is_valid() and (_hint_left <= 0.0 or _hint_done.call()):
		_next_hint()
	_flown_over()
	_tick(delta)

# ------------------------------------------------------------------ world

func _build_ground() -> void:
	if background in ["forest", "heaven", "mountains"]:
		Backdrop.apply(self, background, time, ground_y)
		if biome == "forest" and time != "day":
			biome = "forest_" + time
	else:
		_old_background()
	var terrain := Node2D.new()
	terrain.name = "Terrain"
	add_child(terrain)
	for i in solids.size():
		var a: Vector2 = solids[i][0]
		var b: Vector2 = solids[i][1]
		var body := StaticBody2D.new()
		body.name = "Solid%d" % i
		body.collision_layer = 2
		body.collision_mask = 5
		body.position = (a + b) * 0.5
		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var r := RectangleShape2D.new()
		r.size = b - a
		cs.shape = r
		cs.one_way_collision = solids[i][2]
		body.add_child(cs)
		terrain.add_child(body)
	TerrainArt.build(self, biome, world_bottom, not biome in ["sky", "heaven"])
	TerrainArt.skin_ledges(self, terrain, biome)
	if biome.begins_with("forest"):
		_ledge_pillars()
	AmbientFX.add_to(self, "fireflies", 20)

## A ledge in the air stands on a pillar of rock that comes up from the ground
func _ledge_pillars() -> void:
	for s in solids:
		if not s[2]:
			continue
		var mid: float = (s[0].x + s[1].x) * 0.5
		var foot := world_bottom + 200.0
		for q in solids:
			if not q[2] and mid > q[0].x and mid < q[1].x and q[0].y > s[0].y:
				foot = minf(foot, q[0].y)
		RockShelf.column(self, s[0].x, s[1].x, s[0].y + 6.0, foot + 2.0, biome)

func _old_background() -> void:
	var pb := ParallaxBackground.new()
	pb.name = "ParallaxBackground"
	add_child(pb)
	for i in 3:
		var pl := ParallaxLayer.new()
		pl.motion_scale = [Vector2.ZERO, Vector2(0.2, 0.12), Vector2(0.4, 0.22)][i]
		pb.add_child(pl)
	SpriteLoaderClass.apply_parallax_backgrounds(pb, background)

var _posts: Array = []

## Wings and a second jump carry the hero over a checkpoint: landing behind it counts too
func _flown_over() -> void:
	if _posts.is_empty() or not player.is_on_floor() or player.current_hp <= 0:
		return
	for i in range(_posts.size() - 1, -1, -1):
		var c: Node2D = _posts[i]
		if is_instance_valid(c) and i + 1 > spawn_index and player.global_position.x > c.global_position.x + 20.0:
			c.activate()
			return

func _build_checkpoints() -> void:
	for i in range(1, spawns.size()):
		var c = (load("res://scenes/objects/checkpoint.tscn") as PackedScene).instantiate()
		c.position = spawns[i] + Vector2(-14, 6)
		c.is_active = i <= spawn_index
		add_child(c)
		_posts.append(c)
		var idx := i
		c.checkpoint_activated.connect(func(_p): _reach(idx))

func _fire(x: float, ground: float, w: float, h: float, z := -2, with_light := true) -> FireFX:
	var f := FireFX.make(w, h, with_light)
	f.position = Vector2(x, ground)
	add_child(f)
	f.z_index = z
	return f

## Sprite standing on the ground at x
func _prop(id: String, x: float, ground: float, flip := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s.png" % id)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = Vector2(x, ground - s.texture.get_height() * 0.5 + 1.0)
	s.flip_h = flip
	s.z_index = -5
	add_child(s)
	return s

const PEOPLE_ANIMS := {"idle": 5.0, "talk": 6.0, "walk": 10.0, "sit": 4.0, "kneel": 4.0, "cast": 8.0, "hurt": 8.0, "work": 5.0}

func _person(id: String, x: float, ground: float, anim := "idle") -> AnimatedSprite2D:
	var a := AnimatedSprite2D.new()
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_person(a, id)
	a.position = Vector2(x, ground - 23.0)
	a.z_index = -1
	add_child(a)
	a.play(anim)
	return a

## Give a sprite the look of another person (keeps its place)
static func set_person(a: AnimatedSprite2D, id: String) -> void:
	var defs := {}
	for n in PEOPLE_ANIMS:
		if ResourceLoader.exists("res://assets/sprites/npcs/%s/%s.png" % [id, n]):
			defs[n] = {"frames": 8 if n == "walk" else (3 if n == "hurt" else 4), "fps": PEOPLE_ANIMS[n]}
	a.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/" + id, Vector2i(48, 48), defs)

# ------------------------------------------------------------------ checkpoints

func _reach(index: int) -> void:
	if index <= spawn_index:
		return
	spawn_index = index
	GameState.set_story_checkpoint(index, stage)
	player.heal_full()
	_checkpoint_reached(index)

func _fall_back() -> void:
	GameState.level_deaths += 1
	get_tree().call_group("hud", "flash_death")
	_clear_hints()
	for e in encounters:
		e.reset()
	player.respawn_at(spawns[spawn_index])
	_after_fall()

# ------------------------------------------------------------------ hints

func _wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout

func _build_hint_panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cc.offset_top = 70
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cc)
	_hint_panel = PanelContainer.new()
	_hint_panel.add_theme_stylebox_override("panel", UIStyle.sign_board(12, 3))
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.visible = false
	cc.add_child(_hint_panel)
	_hint_label = GamePopup.label("", 9, Color(1.0, 0.96, 0.84))
	_hint_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_panel.add_child(_hint_label)

## Show a hint until done() is true; further hints wait for their turn
const TIP_TIME := 5.0            # a tip is on the screen this long at most

## A tip is shown once in a whole game, for a few seconds. `must` = the hero can't go on without it
## (a key for the scene that is running): it stays until it is done and may come again.
func _hint(text: String, done: Callable, must := false) -> void:
	if not must:
		if not Settings.show_tips or text in GameState.tips_seen:
			return
		GameState.tips_seen.append(text)
	_hint_queue.append([text, done, must])
	if not _hint_done.is_valid():
		_next_hint()

func _next_hint() -> void:
	_hint_done = Callable()
	_hint_panel.visible = false
	if _hint_queue.is_empty():
		return
	var h: Array = _hint_queue.pop_front()
	_hint_done = h[1]
	_hint_left = INF if h[2] else TIP_TIME
	var t: String = Settings.format_keys(tr(h[0]))
	t = t.replace("[Left]", "[%s]" % Settings.binding_text("move_left")).replace("[Right]", "[%s]" % Settings.binding_text("move_right"))
	_hint_label.text = t
	var long := UIStyle.big.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > 420.0
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
	_hint_label.custom_minimum_size.x = 420.0 if long else 0.0
	_hint_panel.reset_size()
	_hint_panel.visible = true
	_hint_panel.modulate.a = 0.0
	create_tween().set_ignore_time_scale(true).tween_property(_hint_panel, "modulate:a", 1.0, 0.25)

func _clear_hints() -> void:
	_hint_queue.clear()
	_next_hint()

# ------------------------------------------------------------------ chapter end

## Go on to another story level (its stage is saved, so "Continue" returns there)
func go_to_stage(next_stage: String) -> void:
	if clock:
		clock.finish()
		return
	GameState.set_story_stage(next_stage)
	SceneLoader.change_scene(GameState.story_scene(next_stage))

## Black card with a title. next_scene = "" -> only the way back to the menu.
func end_chapter(next_stage: String, title: String, next_scene: String = "") -> void:
	finished = true
	PlayerInput.locked = true
	if clock:
		clock.finish()
		return
	GameState.set_story_stage(next_stage)
	AudioManager.play_sfx("level_complete")
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color(0.02, 0.02, 0.04, 0.0)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	vb.modulate.a = 0.0
	layer.add_child(vb)
	var texts := [[title, 20, Color(1.0, 0.86, 0.5)]]
	if next_scene == "":
		texts.append(["To be continued", 10, Color(0.8, 0.82, 0.9)])
	for spec in texts:
		var l := GamePopup.label(spec[0], spec[1], spec[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
	var first: Button = null
	var buttons := [["Main Menu", GameState.TEST_SCENE if GameState.test_mode else GameState.MAIN_MENU_SCENE]]
	if next_scene != "":
		buttons.push_front(["Next chapter", next_scene])
	for spec in buttons:
		var target: String = spec[1]
		var b := GamePopup.button(spec[0], func(): SceneLoader.change_scene(target))
		b.custom_minimum_size = Vector2(100, 18)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(b)
		if first == null:
			first = b
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 1.0)
	tw.tween_property(vb, "modulate:a", 1.0, 0.6)
	tw.tween_callback(first.grab_focus)
