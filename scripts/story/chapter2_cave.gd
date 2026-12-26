class_name Chapter2Cave
extends StoryLevel

## The hero wakes up in a dark cave without strength and goes toward the light.
## To the left the dark is complete: something is hidden there for those who see like a cat.

var _filter: RageFilter
var _flashes := [620.0, 1080.0]
var _black: ColorRect
var _leaving := false
var _dark: Darkness

func _setup() -> void:
	level_id = "chapter2_cave"
	stage = "chapter2_cave"
	biome = "caves"
	background = "caves"
	level_end = 1840.0
	camera_top = -60
	solids = [
		[Vector2(-560, -300), Vector2(-500, 380), false],
		[Vector2(-500, 300), Vector2(0, 380), false],        # the hidden part
		[Vector2(-260, 258), Vector2(-180, 380), false],
		[Vector2(-500, -300), Vector2(1240, 90), false],     # ceiling
		[Vector2(1240, -300), Vector2(1560, 40), false],
		[Vector2(0, 300), Vector2(420, 380), false],
		[Vector2(420, 272), Vector2(560, 380), false],
		[Vector2(560, 300), Vector2(820, 380), false],
		[Vector2(820, 270), Vector2(900, 380), false],
		[Vector2(900, 240), Vector2(1020, 380), false],
		[Vector2(1020, 300), Vector2(1300, 380), false],
		[Vector2(1300, 268), Vector2(1400, 380), false],
		[Vector2(1400, 236), Vector2(1900, 380), false],
	]
	spawns = [Vector2(150, 270)]

func _decorate() -> void:
	for spec in [[90.0, 300.0], [480.0, 272.0], [700.0, 300.0], [960.0, 240.0], [1180.0, 300.0]]:
		var c := _Crystal.new()
		c.position = Vector2(spec[0], spec[1])
		add_child(c)
	add_child(WeaponChest.make("cave_dark", "greatsword", Vector2(-420, 300)))
	var s := SmokeFX.new()
	s.position = Vector2(1780, 240)
	s.height = 230.0
	add_child(s)

func _begin() -> void:
	AudioManager.set_music_state("exploration", "caves")
	_filter = RageFilter.new()
	add_child(_filter)
	player.camera.limit_left = -500
	_dark = Darkness.new()
	_dark.player = player
	_dark.lamps = [[Vector2(1760, 150), 330.0]]
	for c in get_children():
		if c is _Crystal:
			_dark.lamps.append([c.position + Vector2(0, -10), 46.0])
	add_child(_dark)
	var deep := DeepDark.new()
	deep.size = Vector2(500, 260)
	deep.position = Vector2(-240, 210)
	deep.back = 1.0
	deep.darkness = _dark
	add_child(deep)
	if GameState.has_ability("cat_eyes"):
		return   # he came back on purpose
	player.weak = true
	player.hp_frac = 0.2
	player._sync_hp()
	if Settings.lighting:
		var g := Node2D.new()
		g.position = Vector2(1740, 150)
		add_child(g)
		Lighting.add_light(g, Color(1.0, 0.85, 0.65), 1.3, 2.4)
	_wake.call_deferred()

func _wake() -> void:
	PlayerInput.locked = true
	player.story_anim = "kneel"
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_black)
	await _wait(1.0)
	create_tween().tween_property(_black, "color:a", 0.0, 2.2)
	await _wait(2.0)
	await DialogueBox.say(self, [
		["hero", "Hero", "Where am I?.. My head is splitting."],
		["hero", "Hero", "I touched his mark. And then... red. Only red."],
	])
	player.story_anim = ""
	_hint("You have no strength to fight. Just walk: [Left] / [Right].", func(): return player.global_position.x > 520.0, true)

func _tick(_delta: float) -> void:
	if not player.weak:
		return
	if not _flashes.is_empty() and player.global_position.x > _flashes[0]:
		_flashes.pop_front()
		_flash()
	if not _leaving and player.global_position.x > 1640.0:
		_leaving = true
		_leave()

## A piece of memory
func _flash() -> void:
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(5.0, 0.5)
	_filter.strength = 1.0
	_filter.fade_to(0.0, 1.3)
	var ghosts: Array = []
	for spec in [["guide", 90.0], ["wizard_free", 140.0]]:
		var a := _person(spec[0], player.global_position.x + spec[1], player.global_position.y + 24.0)
		a.modulate = Color(0.1, 0.0, 0.03)
		ghosts.append(a)
	var text := "What have I done?.." if _flashes.is_empty() else "There were people there..."
	player._show_feedback(tr(text), Color(1.0, 0.8, 0.75))
	await _wait(0.9)
	for a in ghosts:
		create_tween().tween_property(a, "modulate:a", 0.0, 0.4)

func _leave() -> void:
	PlayerInput.locked = true
	await DialogueBox.say(self, [["hero", "Hero", "Smoke? That means people!"]])
	go_to_stage("chapter2_ruins")

class _Crystal extends Node2D:
	var _t := randf() * 6.0
	func _ready() -> void:
		z_index = -1
		if Settings.lighting:
			Lighting.add_light(self, Color(0.45, 0.8, 1.0), 0.7, 0.6, Vector2(0, -10))
	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
	func _draw() -> void:
		var k := 0.85 + 0.15 * sin(_t * 2.0)
		for s in [[-7.0, 13.0, 4.0], [0.0, 22.0, 5.0], [7.0, 11.0, 3.0]]:
			var pts := PackedVector2Array([Vector2(s[0] - s[2], 1), Vector2(s[0] - s[2] * 0.7, -s[1] * 0.7), Vector2(s[0] + 1.0, -s[1]), Vector2(s[0] + s[2], -s[1] * 0.6), Vector2(s[0] + s[2], 1)])
			draw_colored_polygon(pts, Color(0.32 * k, 0.62 * k, 0.9 * k))
			draw_line(Vector2(s[0], -s[1] * 0.85), Vector2(s[0], 0), Color(0.75, 0.95, 1.0), 1.0)
