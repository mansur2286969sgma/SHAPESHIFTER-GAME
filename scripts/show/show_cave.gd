class_name ShowCave
extends ChaseLevel

## Part three: the golem, and the ground that isn't there.

const FLOOR := 300.0
const LEFT := 1180.0
const RIGHT := 1860.0
const TRAP := 2820.0
const TRAP_W := 330.0

var boss: GolemBoss
var act := 0                        # 0 the run, 1 the fight, 2 the way out, 3 the trap
var _busy := false
var _bars: Array = []
var _slab: Slab

func _setup() -> void:
	level_id = "show_cave"
	stage = "show_cave"
	biome = "caves"
	background = "caves"
	level_end = 3400.0
	camera_top = -60
	camera_bottom = 400
	world_bottom = 700.0
	death_y = 1500.0
	solids = [[Vector2(-60, -400), Vector2(0, 700), false], [Vector2(3400, -400), Vector2(3460, 700), false], [Vector2(0, -400), Vector2(3400, -40), false]]
	spawns = [Vector2(120, 270), Vector2(1080, 270)]
	ground(520)
	block(170, 60, 44)
	gap(200)
	ground(2100)
	pits.clear()
	pits.append([520.0, 720.0, 430.0])
	solids.append([Vector2(TRAP + TRAP_W, FLOOR), Vector2(3400, 700), false])

func _decorate() -> void:
	super._decorate()
	CampProps.wall(self, "mine_wall", Rect2(0, -60, 3400, 460))
	for x in [300.0, 900.0, 1240.0, 1520.0, 1800.0, 2300.0]:
		var c := _prop("vial_1", x, FLOOR)       # cold lights that somebody has left here
		c.z_index = -4
		if Settings.lighting:
			Lighting.add_light(c, Color(0.62, 0.5, 0.95), 0.38, 1.0)
	for x in [LEFT + 130.0, RIGHT - 210.0]:
		_shelf(x + 42.0, FLOOR - 84.0)
	_slab = Slab.new()
	_slab.position = Vector2(TRAP, FLOOR)
	_slab.width = TRAP_W
	add_child(_slab)

## A flat stone on a stump of rock
func _shelf(x: float, y: float) -> void:
	var b := CampProps._body(Vector2(84, 12), true)
	b.position = Vector2(x, y + 6.0)
	b.z_index = -2
	var s := Sprite2D.new()
	s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/shelf_cave_84.png")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position.y = 15.0
	b.add_child(s)
	add_child(b)
	var st := Sprite2D.new()
	st.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/pillar_cave.png")
	st.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	st.position = Vector2(x, FLOOR - 41.0)
	st.z_index = -4
	add_child(st)

func _begin() -> void:
	super._begin()
	AudioManager.set_music_state("exploration", "caves")
	_put_boss()
	if spawn_index == 0:
		dark.on = true
		dark.place(player.global_position.x - 420.0)

func _put_boss() -> void:
	if boss and is_instance_valid(boss):
		boss.queue_free()
	boss = GolemBoss.new()
	boss.arena_left = LEFT
	boss.arena_right = RIGHT
	boss.floor_y = FLOOR
	boss.position = Vector2(1640.0, FLOOR - 59.0)
	boss.facing = -1.0
	add_child(boss)
	boss.beaten.connect(_beaten)
	boss.part_changed.connect(_part)

func _after_fall() -> void:
	super._after_fall()
	for g in get_tree().get_nodes_in_group("golem_rocks"):
		g.queue_free()
	if act == 1:
		boss.hud_call("hide_boss_bar", [])
		_open()
		_put_boss()
		act = 0
		AudioManager.set_boss_music(false)
	if spawn_index == 0:
		dark.on = true

func _tick(delta: float) -> void:
	super._tick(delta)
	var x := player.global_position.x
	if x > 800.0 and dark.on:
		dark.on = false
		create_tween().tween_property(dark, "edge", dark.edge - 900.0, 2.5)
		if once("quiet"):
			line("Quiet. Too quiet.")
	if _busy:
		return
	if act == 0 and x > 1420.0 and player.is_on_floor():
		_wake()
	elif act == 2 and x > TRAP + 130.0 and player.is_on_floor():
		_trap()

func _bar(x: float) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = 2
	b.collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(36, 420)
	cs.shape = r
	b.add_child(cs)
	b.position = Vector2(x, FLOOR - 200.0)
	for i in 24:
		var s := Sprite2D.new()
		s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/golem_rock.png")
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = Vector2([-15.0, 14.0, 0.0][i % 3], 190.0 - i * 13.0)
		s.flip_h = i % 3 == 0
		b.add_child(s)
	add_child(b)
	_bars.append(b)
	ParticleBurst.spawn_at(self, Vector2(x, FLOOR - 40.0), 40, Color("6a6678"), Color("9c98ab"), 60.0, 240.0, 0.9, 4, 300.0)

func _open() -> void:
	for b in _bars:
		if is_instance_valid(b):
			ParticleBurst.spawn_at(self, Vector2(b.position.x, FLOOR - 60.0), 40, Color("6a6678"), Color("9c98ab"), 60.0, 240.0, 0.9, 4, 300.0)
			b.queue_free()
	_bars.clear()

func _wake() -> void:
	_busy = true
	act = 1
	if spawn_index < 1:
		_reach(1)
	PlayerInput.locked = true
	player.velocity.x = 0.0
	AudioManager.play_sfx("wall_break")
	player.trigger_screen_shake(9.0, 0.8)
	_bar(LEFT - 20.0)
	_bar(RIGHT + 20.0)
	boss.wake()
	if once("golem"):
		line("Stones don't breathe... do they?")
		await _wait(1.7)
	else:
		await _wait(0.5)
	AudioManager.set_boss_music(true)
	PlayerInput.locked = false
	_busy = false
	_hint("When its fists are stuck, the light is open: strike!", func(): return boss == null or not is_instance_valid(boss) or boss.current_health < boss.max_health)

func _part(n: int) -> void:
	if n == 2:
		line("It's curling up. Over it! Let it hit the wall.", HER, 3.0)
	elif n == 3:
		line("The light is in its head now. From above!", HER, 3.0)

func _beaten(_b: StoryBoss) -> void:
	act = 2
	_busy = true
	_clear_hints()
	for g in get_tree().get_nodes_in_group("golem_rocks"):
		g.queue_free()
	AudioManager.set_boss_music(false)
	player.trigger_screen_shake(12.0, 0.8)
	player.heal_full()
	await boss.fall_apart()
	boss = null
	_open()
	_busy = false
	await _wait(0.6)
	line("Out. I see the light!")

## She stops to catch her breath
func _trap() -> void:
	_busy = true
	act = 3
	death_y = INF
	finished = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	if player.current_form.form_id != "human":
		player.free_switching = true
		player.request_transformation_by_id("human")
	await _wait(0.5)
	player.story_anim = "kneel"
	line("Got away...", HER, 1.6)
	await _wait(2.5)
	line("There's nobody behind.", HER, 1.6)
	await _wait(2.4)
	AudioManager.play_sfx("ice_break")
	_slab.crack = 1
	player.trigger_screen_shake(3.0, 0.3)
	await _wait(0.9)
	line("I wasn't chasing you.", VOICE, 1.7)
	_slab.crack = 2
	AudioManager.play_sfx("ice_break")
	player.trigger_screen_shake(5.0, 0.4)
	player.story_anim = ""
	await _wait(2.5)
	line("I was leading you.", VOICE, 2.2)
	await _wait(1.3)
	AudioManager.play_sfx("wall_break")
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(14.0, 0.8)
	_slab.fall()
	player.focus_camera_on(Vector2(TRAP + 160.0, 210.0), 30.0)
	await _wait(1.3)
	AudioManager.play_sfx("shadow_shift")
	_the_end()

func _the_end() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color(0.015, 0.01, 0.03, 0.0)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	await create_tween().tween_property(black, "color:a", 1.0, 0.5).finished
	await _wait(0.9)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	vb.modulate.a = 0.0
	layer.add_child(vb)
	var words := [["SHAPESHIFTER", 24, Color("ffd873")], ["To be continued", 12, Color("c8a8ff")]]
	if ChaseEdition.on():
		words.append(["Want the full game? Tell me in the comments!", 9, Color("ffe6b0")])
	for spec in words:
		var l := GamePopup.label(spec[0], spec[1], spec[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
	var first: Button = null
	for spec in [["Once more", func():
			GameState.start_show("show_forest")
			SceneLoader.change_scene(GameState.story_scene("show_forest"))], ["Main Menu", func(): SceneLoader.change_scene(GameState.MAIN_MENU_SCENE)]]:
		var go: Callable = spec[1]
		var b := GamePopup.button(spec[0], func():
			PlayerInput.locked = false
			go.call())
		b.custom_minimum_size = Vector2(130, 18)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(b)
		if first == null:
			first = b
	await create_tween().tween_property(vb, "modulate:a", 1.0, 0.8).finished
	first.grab_focus()


## The floor of the trap: looks like the ground beside it, holds until it is told not to
class Slab extends StaticBody2D:
	var width := 300.0
	var crack := 0
	var _gone := false
	var _t := 0.0
	var _cs: CollisionShape2D

	func _ready() -> void:
		collision_layer = 2
		collision_mask = 0
		z_index = 1
		_cs = CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(width, 40)
		_cs.shape = r
		_cs.position = Vector2(width * 0.5, 20)
		add_child(_cs)

	func fall() -> void:
		_gone = true
		_cs.set_deferred("disabled", true)
		ParticleBurst.spawn_at(get_parent(), position + Vector2(width * 0.5, 10), 70, Color("4a4658"), Color("9c98ab"), 60.0, 300.0, 1.2, 5, 300.0)

	func _process(delta: float) -> void:
		if _gone:
			_t += delta
		queue_redraw()

	func _draw() -> void:
		var pal: Dictionary = TerrainArt.palette("caves")
		var n := 11
		var w := width / n
		if crack == 0:
			_like_ground(pal)
			return
		draw_rect(Rect2(0, 0, width, 420), Color("07050c"))
		for i in n:
			var o := Vector2.ZERO
			if _gone:
				var t := maxf(0.0, _t - absf(i - n * 0.5) * 0.03)
				o = Vector2(sin(i * 3.1) * 20.0 * t, 620.0 * t * t)
			elif crack > 0:
				o.y = float((i * 7) % 3) * crack
			var x := i * w + o.x
			draw_rect(Rect2(x, o.y, w, 40), pal["fill_mid"])
			draw_rect(Rect2(x, o.y + 26, w, 14), pal["fill_lo"])
			draw_rect(Rect2(x, o.y, w, 7), pal["cap_mid"])
			draw_rect(Rect2(x, o.y, w, 2), pal["cap_hi"])
			if crack > 0 or _gone:
				draw_line(Vector2(x, o.y), Vector2(x + 3, o.y + 38), Color("120c18"), 2.0)
				if crack > 1:
					draw_line(Vector2(x + 1, o.y + 8), Vector2(x + 3, o.y + 34), Color("b45cff"), 1.0)

	## Before the first crack it can't be told from the ground beside it
	func _like_ground(pal: Dictionary) -> void:
		var y := 0.0
		while y < 420.0:
			var c: Color = Color("443848").lerp(pal["fill_lo"], smoothstep(14.0, 62.0, y)) if y > 8.0 else Color("382d40")
			draw_rect(Rect2(-1, y, width + 2, 4), c)
			y += 4.0
		draw_rect(Rect2(-1, 0, width + 2, 2), pal["cap_hi"])
		draw_rect(Rect2(-1, 2, width + 2, 2), pal["cap_lo"])
		for i in int(width / 5.0):
			var h := float((i * 37) % 5)
			draw_rect(Rect2(i * 5.0, -h, 1, h), pal["cap_mid"] if i % 3 else pal["cap_hi"])
			if (i * 13) % 4 == 0:
				draw_rect(Rect2(i * 5.0, 4, 3, 2), pal["cap_lo"])
		for i in 8:
			var q := Vector2(18.0 + i * 41.0 + (i * 29) % 17, 24.0 + (i * 47) % 62)
			draw_rect(Rect2(q, Vector2(10, 5)), pal["rock_lo"])
			draw_rect(Rect2(q + Vector2(1, 0), Vector2(8, 2)), pal["rock_hi"].lerp(pal["rock_lo"], 0.5))
