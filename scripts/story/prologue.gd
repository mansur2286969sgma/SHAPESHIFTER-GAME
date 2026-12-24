class_name Prologue
extends Node2D

## Chapter 1. The dragon burns the village, bandits take the guide; on the way to their camp
## the player learns to move, strike with claws, glide on wings, block and dodge.
## Only the Human is available: full animals open later in the story.

const PlayerScene = preload("res://scenes/player/player.tscn")
const HudScene = preload("res://scenes/ui/hud.tscn")
const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

const LEVEL_END := 5400.0
const BOTTOM := 400.0        # lowest line the camera shows
const WORLD_BOTTOM := 720.0  # the ground is drawn down to here
const DEATH_Y := 520.0
## [left top, right bottom, one-way]
const SOLIDS := [
	[Vector2(-60, -500), Vector2(0, 380), false],
	[Vector2(0, 300), Vector2(1080, 380), false],         # village
	[Vector2(1080, 262), Vector2(1180, 380), false],      # rubble steps
	[Vector2(1180, 224), Vector2(1300, 380), false],
	[Vector2(1300, 300), Vector2(1420, 380), false],
	[Vector2(1420, 352), Vector2(1510, 420), false],      # washed-out ditch
	[Vector2(1510, 300), Vector2(2400, 380), false],      # wolf meadow
	[Vector2(2400, 256), Vector2(2480, 380), false],      # up to the cliff
	[Vector2(2480, 210), Vector2(2560, 380), false],
	[Vector2(2560, 164), Vector2(2700, 380), false],
	[Vector2(3240, 290), Vector2(4520, 380), false],      # bandit road, after the chasm
	[Vector2(4250, 238), Vector2(4350, 250), true],       # archer's ledge
	[Vector2(4520, 250), Vector2(4620, 380), false],
	[Vector2(4620, 290), Vector2(5400, 380), false],      # camp
	[Vector2(5400, -500), Vector2(5460, 380), false],
]
## Where the hero comes back: start, wolves, cliff, bandit road, camp
const SPAWNS := [Vector2(300, 270), Vector2(1545, 270), Vector2(2610, 134), Vector2(3290, 260), Vector2(4570, 220)]
const HOUSES := [120.0, 520.0, 800.0]

@export var level_id: String = "prologue"

var player: Player
var hud: CanvasLayer
var spawn_index := 0
var encounters: Array = []
var finished := false
var _houses: Array = []
var _woman: AnimatedSprite2D
var _folk: AnimatedSprite2D
var _guide: AnimatedSprite2D
var _cage: Sprite2D
var _hint_panel: PanelContainer
var _hint_label: Label
var _hint_done := Callable()
var _hint_queue: Array = []
var _blocked_once := false
var _camp_won := false
var _talking := false

func _ready() -> void:
	GameState.current_level_id = ""
	GameState.level_deaths = 0
	spawn_index = clampi(GameState.story_checkpoint, 0, SPAWNS.size() - 1)
	_build_world()
	player = PlayerScene.instantiate()
	player.position = SPAWNS[spawn_index]
	add_child(player)
	hud = HudScene.instantiate()
	add_child(hud)
	player.set_camera_limits(0, -260, int(LEVEL_END), int(BOTTOM))
	hud.setup_player(player)
	player.player_died.connect(_on_player_died)
	player.guard.blocked.connect(func(): _blocked_once = true)
	_build_hint_panel()
	_build_encounters()
	Lighting.apply(self)
	if spawn_index == 0:
		AudioManager.set_music_state("village")
		_opening.call_deferred()
	else:
		_burn_everything()
		AudioManager.set_music_state("exploration", "forest")
		if spawn_index == 2:
			_wing_hint()

# ------------------------------------------------------------------ world

func _build_world() -> void:
	var pb := ParallaxBackground.new()
	pb.name = "ParallaxBackground"
	add_child(pb)
	for i in 3:
		var pl := ParallaxLayer.new()
		pl.motion_scale = [Vector2.ZERO, Vector2(0.2, 0.12), Vector2(0.4, 0.22)][i]
		pb.add_child(pl)
	SpriteLoaderClass.apply_parallax_backgrounds(pb, "forest")
	var terrain := Node2D.new()
	terrain.name = "Terrain"
	add_child(terrain)
	for i in SOLIDS.size():
		var a: Vector2 = SOLIDS[i][0]
		var b: Vector2 = SOLIDS[i][1]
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
		cs.one_way_collision = SOLIDS[i][2]
		body.add_child(cs)
		terrain.add_child(body)
	TerrainArt.build(self, "forest", WORLD_BOTTOM, true)
	TerrainArt.skin_ledges(self, terrain, "forest")
	# village
	for i in HOUSES.size():
		var h := _prop("village_house", HOUSES[i] + 70.0, 300.0, i == 1)
		_houses.append(h)
	_woman = _person("woman", 390.0, 300.0)
	_woman.flip_h = true
	_folk = _person("villager", 640.0, 300.0)
	# road
	_prop("broken_cart", 1040.0, 300.0)
	_prop("broken_cart", 3480.0, 290.0, true)
	# camp
	for x in [4700.0, 4796.0, 5300.0]:
		_prop("palisade", x, 290.0).z_index = -4
	_prop("bandit_banner", 4650.0, 290.0)
	_prop("bandit_banner", 5150.0, 290.0)
	_prop("tent", 4900.0, 290.0)
	_prop("tent", 5060.0, 290.0, true)
	var fire := FireFX.make(20.0, 24.0)
	fire.position = Vector2(4985, 290)
	add_child(fire)
	_guide = _person("guide", 5240.0, 283.0, "sit")
	_guide.flip_h = true
	_cage = _prop("cage", 5240.0, 291.0)
	_cage.z_index = 2
	for i in range(1, SPAWNS.size()):
		var c = (load("res://scenes/objects/checkpoint.tscn") as PackedScene).instantiate()
		c.position = SPAWNS[i] + Vector2(-14, 6)
		c.is_active = i <= spawn_index
		add_child(c)
		var idx := i
		c.checkpoint_activated.connect(func(_p): _reach(idx))
	AmbientFX.add_to(self, "fireflies", 20)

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

func _person(id: String, x: float, ground: float, anim := "idle") -> AnimatedSprite2D:
	var a := AnimatedSprite2D.new()
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/" + id, Vector2i(48, 48), {
		"idle": {"frames": 4, "fps": 5.0}, "talk": {"frames": 4, "fps": 6.0}, "walk": {"frames": 8, "fps": 10.0},
		"sit": {"frames": 4, "fps": 4.0}, "kneel": {"frames": 4, "fps": 4.0}}) if id in ["guide", "woman"] else \
		SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/" + id, Vector2i(48, 48), {"idle": {"frames": 4, "fps": 5.0}, "talk": {"frames": 4, "fps": 6.0}})
	a.position = Vector2(x, ground - 23.0)
	a.z_index = -1
	add_child(a)
	a.play(anim)
	return a

func _burn_house(i: int, burst := true) -> void:
	var h: Sprite2D = _houses[i]
	if h.has_meta("burnt"):
		return
	h.set_meta("burnt", true)
	h.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/village_house_burnt.png")
	for spec in [[-34.0, 40.0, 54.0], [22.0, 50.0, 70.0]]:
		var f := FireFX.make(spec[1], spec[2], spec[0] > 0.0)
		f.position = Vector2(h.position.x + spec[0] * (-1.0 if h.flip_h else 1.0), 262.0 if spec[0] > 0.0 else 300.0)
		f.z_index = -2
		add_child(f)
	if burst:
		ParticleBurst.spawn_at(self, h.position, 34, Color(1.0, 0.55, 0.2), Color(1.0, 0.9, 0.5), 80.0, 260.0, 0.8, 4, 260.0)
		player.trigger_screen_shake(7.0, 0.35)
		AudioManager.play_sfx("bear_smash")

func _burn_everything() -> void:
	for i in _houses.size():
		_burn_house(i, false)
	_folk.visible = false
	_woman.play("kneel")
	_woman.position = Vector2(460, 277)
	_hot_sky()

func _hot_sky() -> void:
	var tint := get_node_or_null("NightTint") as CanvasModulate
	if tint:
		create_tween().tween_property(tint, "color", Color(1.0, 0.74, 0.68), 1.5)

# ------------------------------------------------------------------ opening

func _wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout

func _opening() -> void:
	PlayerInput.locked = true
	await _wait(1.2)
	_woman.play("talk")
	await DialogueBox.say(self, [["woman", "Townswoman", "What a quiet evening... Wait. Do you hear that?"]])
	PlayerInput.locked = true
	_woman.play("idle")
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(6.0, 0.8)
	await _wait(0.7)
	await _dragon_pass()
	AudioManager.set_music_state("exploration", "forest")
	await _wait(0.8)
	player.facing_direction = 1.0
	player.update_facing_visuals()
	await DialogueBox.say(self, [
		["hero", "Hero", "A dragon... The whole village is burning!"],
		["woman", "Townswoman", "Bandits came right after the fire. They took our old guide!"],
		["hero", "Hero", "Where did they go?"],
		["woman", "Townswoman", "Down the forest road. You have the gift, your body can change. Bring him back!"],
	])
	_hint("[Left] / [Right] to run, [Space] to jump. Follow the road to the right.", func(): return player.global_position.x > 1130.0)
	_hint("Jump up the rubble, step by step.", func(): return player.global_position.x > 1330.0)

func _dragon_pass() -> void:
	var d := AnimatedSprite2D.new()
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	d.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/objects", Vector2i(200, 200), {
		"dragon": {"frames": 8, "fps": 11.0}, "dragon_fire": {"frames": 8, "fps": 11.0}})
	d.z_index = 12
	add_child(d)
	d.play("dragon_fire")
	d.position = Vector2(-160, 60)
	player.focus_camera_on(Vector2(330, 200), 1.2)
	AudioManager.play_sfx("bird_dive")
	var jet := FireJet.new()
	add_child(jet)
	var t := 0.0
	var drop := 0.0
	while d.position.x < 1250.0:
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		t += delta
		d.position = Vector2(-160.0 + t * 330.0, 96.0 - sin(clampf(t / 4.2, 0.0, 1.0) * PI) * -26.0 - maxf(0.0, t - 3.0) * 50.0)
		var mouth := d.position + Vector2(72, -26)
		var burning := mouth.x > 10.0 and mouth.x < 900.0
		jet.position = mouth
		jet.target = Vector2(mouth.x + 60.0, 298.0)
		jet.power = move_toward(jet.power, 1.0 if burning else 0.0, delta * 5.0)
		drop -= delta
		if drop <= 0.0 and jet.power > 0.6:
			drop = 0.06
			ParticleBurst.spawn_at(self, jet.target, 4, Color(1.0, 0.5, 0.15), Color(1.0, 0.92, 0.5), 60.0, 200.0, 0.5, 3, 240.0, Vector2.UP, 150.0)
		for i in HOUSES.size():
			if mouth.x > HOUSES[i] + 40.0:
				_burn_house(i)
		if t > 0.9 and _folk.visible and _folk.position.x < 1100.0:
			_folk.position.x += 210.0 * delta
		player.focus_camera_on(Vector2(clampf(d.position.x, 300.0, 620.0), 200), 0.4)
		if fmod(t, 1.1) < delta:
			AudioManager.play_sfx("bird_fly")
	_folk.visible = false
	d.queue_free()
	jet.queue_free()
	AudioManager.play_sfx("yeti_roar")
	_woman.play("kneel")
	create_tween().tween_property(_woman, "position:x", 400.0, 0.3)
	_hot_sky()

# ------------------------------------------------------------------ hints

func _build_hint_panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cc.offset_top = 30
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cc)
	_hint_panel = PanelContainer.new()
	_hint_panel.add_theme_stylebox_override("panel", GamePopup.style(Color(0.06, 0.07, 0.1, 0.88), Color(0.95, 0.85, 0.55, 0.9), 1, 5))
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.visible = false
	cc.add_child(_hint_panel)
	_hint_label = GamePopup.label("", 9, Color(1.0, 0.96, 0.84))
	_hint_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_panel.add_child(_hint_label)

## Show a hint until done() is true; further hints wait for their turn
func _hint(text: String, done: Callable) -> void:
	_hint_queue.append([text, done])
	if not _hint_done.is_valid():
		_next_hint()

func _next_hint() -> void:
	_hint_done = Callable()
	_hint_panel.visible = false
	if _hint_queue.is_empty():
		return
	var h: Array = _hint_queue.pop_front()
	_hint_done = h[1]
	var t: String = Settings.format_keys(tr(h[0]))
	t = t.replace("[Left]", "[%s]" % Settings.binding_text("move_left")).replace("[Right]", "[%s]" % Settings.binding_text("move_right"))
	_hint_label.text = t
	_hint_panel.visible = true
	_hint_panel.modulate.a = 0.0
	create_tween().tween_property(_hint_panel, "modulate:a", 1.0, 0.25)

func _clear_hints() -> void:
	_hint_queue.clear()
	_next_hint()

# ------------------------------------------------------------------ fights

func _build_encounters() -> void:
	var wolves := Encounter.new().setup(1640.0, 2300.0, 300.0, [[["wolf", 1960.0]], [["wolf", 2240.0], ["wolf", 1700.0]]])
	wolves.wave_started.connect(func(i: int):
		if i == 0:
			_hint("Wolf! [J] strikes with claws. Press it again and again: the third hit is the strongest.", func(): return wolves._wave > 0)
		else:
			_hint("[L] is a heavy strike with both paws. Try [J] [J] [L]!", func(): return wolves.is_cleared))
	var road := Encounter.new().setup(3400.0, 3900.0, 290.0, [[["rogue", 3700.0]]])
	road.started.connect(func():
		_hint("A \"!\" over the enemy: he is about to strike. Hold [Block] to block, then hit back!", func(): return _blocked_once or road.is_cleared))
	var ledge := Encounter.new().setup(4020.0, 4480.0, 290.0, [[["archer", 4300.0, -52.0]], [["rogue", 4080.0]]])
	ledge.started.connect(func():
		_hint("Dash with [K] straight through the arrow.", func(): return ledge.is_cleared))
	var camp := Encounter.new().setup(4680.0, 5180.0, 290.0, [[["rogue", 4900.0], ["archer", 5120.0]], [["brute", 5130.0], ["rogue", 4740.0]]])
	camp.wave_started.connect(func(i: int):
		if i == 1:
			_hint("The big one ignores light hits. Wait for his swing, then use [L]!", func(): return camp.is_cleared))
	camp.cleared.connect(_on_camp_won)
	encounters = [wolves, road, ledge, camp]
	for e in encounters:
		# fights before the checkpoint we continue from are already won
		e.is_cleared = e.right < SPAWNS[spawn_index].x
		add_child(e)

func _reach(index: int) -> void:
	if index <= spawn_index:
		return
	spawn_index = index
	GameState.set_story_checkpoint(index)
	player.heal_full()
	if index == 2:
		_wing_hint()

func _wing_hint() -> void:
	_hint("Too far to jump! Leap off, press [Space] again in the air and hold it: wings open.", func(): return player.global_position.x > 3240.0)

func _on_player_died() -> void:
	_fall_back()

func _fall_back() -> void:
	GameState.level_deaths += 1
	get_tree().call_group("hud", "flash_death")
	_clear_hints()
	for e in encounters:
		e.reset()
	player.respawn_at(SPAWNS[spawn_index])
	if spawn_index == 2:
		_wing_hint()

func _physics_process(_delta: float) -> void:
	if player == null:
		return
	if player.global_position.y > DEATH_Y:
		_fall_back()
	if _hint_done.is_valid() and _hint_done.call():
		_next_hint()
	if _camp_won and not _talking and absf(player.global_position.x - _cage.position.x) < 56.0 and PlayerInput.is_action_just_pressed("interact"):
		_free_guide()

# ------------------------------------------------------------------ the guide

func _on_camp_won() -> void:
	_camp_won = true
	_hint("The camp is empty. [E]: open the cage.", func(): return _talking)

func _free_guide() -> void:
	_talking = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_cage.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/cage_open.png")
	_cage.z_index = -4
	AudioManager.play_sfx("gate_open")
	ParticleBurst.spawn_at(self, _cage.position, 14, Color(0.7, 0.5, 0.3), Color(1.0, 0.95, 0.7), 40.0, 120.0, 0.4, 3, 200.0)
	await _wait(0.5)
	_guide.play("walk")
	_guide.position.y = 267.0
	var side := 34.0 if player.global_position.x < 5180.0 else -34.0
	var goal := player.global_position.x + side
	var tw := create_tween()
	tw.tween_property(_guide, "position:x", goal, absf(goal - _guide.position.x) / 60.0 + 0.1)
	_guide.flip_h = goal < _guide.position.x
	await tw.finished
	_guide.flip_h = _guide.position.x > player.global_position.x
	player.facing_direction = signf(_guide.position.x - player.global_position.x)
	player.update_facing_visuals()
	_guide.play("talk")
	await DialogueBox.say(self, [
		["guide", "Guide", "Thank you, lad! I thought I would never leave that cage."],
		["hero", "Hero", "Why did they take you?"],
		["guide", "Guide", "The bandits did not come on their own. A wizard set them on us."],
		["hero", "Hero", "A wizard? What does he want?"],
		["guide", "Guide", "I don't know. But something is wrong with him. Will you help me find out?"],
		["hero", "Hero", "Then let's find him."],
	])
	_guide.play("idle")
	_end_chapter()

func _end_chapter() -> void:
	finished = true
	PlayerInput.locked = true
	GameState.story_stage = "chapter1_done"
	GameState.story_checkpoint = 0
	GameState.save_progress()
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
	for spec in [["End of chapter one", 20, Color(1.0, 0.86, 0.5)], ["To be continued", 10, Color(0.8, 0.82, 0.9)]]:
		var l := GamePopup.label(spec[0], spec[1], spec[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
	var b := GamePopup.button("Main Menu", func():
		SceneLoader.change_scene(GameState.TEST_SCENE if GameState.test_mode else GameState.MAIN_MENU_SCENE))
	b.custom_minimum_size = Vector2(90, 18)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(b)
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 1.0)
	tw.tween_property(vb, "modulate:a", 1.0, 0.6)
	tw.tween_callback(b.grab_focus)
