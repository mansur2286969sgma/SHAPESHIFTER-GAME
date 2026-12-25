class_name Chapter3Inner
extends StoryLevel

## Inside the hero's head. Three crowds of demons: fear, guilt, anger. They feed on rage: the
## angrier the hero (the Bear's red bar), the bigger, faster and tougher they are. Calm down
## and they shrink. At the end the beast itself opens its eyes.

## name, what it whispers, crowd, how many at once
const WAVES := [
	["FEAR", "The village burned. And you just stood there.", ["wolf", "wolf", "rogue", "wolf", "wolf", "rogue", "wolf", "wolf"], 3],
	["GUILT", "You wounded the one who tried to help you.", ["rogue", "archer", "rogue", "rogue", "archer", "brute", "rogue", "archer", "rogue"], 4],
	["ANGER", "Let me out. Together we will burn them all.", ["brute", "rogue", "wolf", "brute", "rogue", "wolf", "brute", "rogue", "brute"], 4],
]
const TOUGH := {"wolf": 0, "rogue": 2, "archer": 0, "brute": 8}
const LEFT := 60.0
const RIGHT := 1140.0

var wave := 0
var running := false
var _queue: Array = []
var _spawn_t := 0.0
var _whisper: Label
var _busy := false
var _warned := false
var _eyes: _Eyes
var _over := false

func _setup() -> void:
	level_id = "chapter3_inner"
	stage = "chapter3_inner"
	time = "dream"
	level_end = 1200.0
	solids = [
		[Vector2(-60, -500), Vector2(0, 380), false],
		[Vector2(0, 300), Vector2(1200, 380), false],
		[Vector2(250, 236), Vector2(360, 248), true],
		[Vector2(540, 196), Vector2(660, 208), true],
		[Vector2(840, 236), Vector2(950, 248), true],
		[Vector2(1200, -500), Vector2(1260, 380), false],
	]
	# the same place three times: the checkpoint is the crowd
	spawns = [Vector2(600, 270), Vector2(600, 270), Vector2(600, 270)]
	if GameState.story_stage == "chapter3_beast":
		stage = "chapter3_beast"
		_over = true

func _build_checkpoints() -> void: pass

func _decorate() -> void:
	# pieces of memory hang in the air
	for m in [["village_house_burnt", 150.0, 120.0, 0.12], ["cage_open", 420.0, 60.0, -0.2], ["standing_stone_1", 760.0, 70.0, 0.25], ["broken_cart", 1040.0, 110.0, -0.15], ["village_house_burnt", 620.0, -40.0, -0.1]]:
		var d := _Drift.new()
		d.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s.png" % m[0])
		d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		d.position = Vector2(m[1], m[2])
		d.home = d.position
		d.rotation = m[3]
		d.modulate = Color(0.62, 0.42, 0.68, 0.85)
		d.z_index = -8
		add_child(d)
	_eyes = _Eyes.new()
	_eyes.position = Vector2(600, 110)
	add_child(_eyes)

func _begin() -> void:
	AudioManager.set_music_state("exploration", "sky")
	player.beast.always = true
	wave = clampi(spawn_index, 0, WAVES.size() - 1)
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	_whisper = GamePopup.label("", 24, Color(1.0, 0.95, 0.88))
	_whisper.add_theme_color_override("font_outline_color", Color(0.16, 0.04, 0.2))
	_whisper.add_theme_constant_override("outline_size", 4)
	_whisper.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_whisper.offset_top = 84
	_whisper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_whisper.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_whisper.modulate.a = 0.0
	layer.add_child(_whisper)
	if _over:
		_eyes.open = 1.0
		_hint("The fight with the beast is in the next part.", func(): return false)
	else:
		_start.call_deferred()

func _start() -> void:
	_busy = true
	PlayerInput.locked = true
	if wave == 0:
		player.story_anim = "kneel"
		await _wait(1.4)
		player.story_anim = ""
		await DialogueBox.say(self, [
			["hero", "Hero", "Where is everyone? And why is the sky..."],
			["trainer", "Old Warrior", "I'm here. That is, my voice is. They'll come one after another. Look at them."],
		])
	else:
		await _wait(0.6)
	PlayerInput.locked = false
	_busy = false
	await _begin_wave()

func _begin_wave() -> void:
	var w: Array = WAVES[wave]
	_queue = w[2].duplicate()
	_spawn_t = 2.2
	running = true
	AudioManager.set_boss_music(true)
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(4.0, 0.4)
	_say(tr(w[0]), 1.1)
	await _wait(1.6)
	if running:
		_say(tr(w[1]), 2.4, 12)
	if wave == 0:
		_hint("Shadows of fear are fast but weak. A man can beat them too.", func(): return wave > 0 or _queue.size() < 4)

func _shades() -> Array:
	return get_tree().get_nodes_in_group("foes").filter(func(f): return f.shade and not f.is_dead)

## 0 calm .. 1 furious
func anger() -> float:
	return clampf((player.beast.rage - 25.0) / 45.0, 0.0, 1.0) if not player.beast.wild else 1.0

func _tick(delta: float) -> void:
	if not running or _busy:
		return
	var alive := _shades()
	var a := anger()
	for f in alive:
		f.anger = move_toward(f.anger, a, delta * 1.5)
	if a > 0.5 and not _warned:
		_warned = true
		_hint("They feed on your rage! Become a man, calm down, and they will shrink.", func(): return anger() < 0.05 or not running)
	_spawn_t -= delta
	if not _queue.is_empty() and _spawn_t <= 0.0 and alive.size() < WAVES[wave][3]:
		_spawn_t = 0.8
		_spawn(_queue.pop_front())
	elif _queue.is_empty() and alive.is_empty():
		_wave_done()

func _spawn(kind: String) -> void:
	var f := Foe.create(kind)
	f.shade = true
	f.extra_hp = TOUGH[kind]
	var side := -1.0 if randf() < 0.5 else 1.0
	var x := player.global_position.x + side * randf_range(150.0, 260.0)
	if x < LEFT or x > RIGHT:
		x = player.global_position.x - side * 200.0
	f.position = Vector2(clampf(x, LEFT, RIGHT), 300.0 - Foe.KINDS[kind]["size"].y * 0.5 - 1.0)
	add_child(f)
	ParticleBurst.spawn_at(self, f.position, 12, Color(0.1, 0.04, 0.16), Color(0.5, 0.15, 0.4), 20.0, 90.0, 0.55, 4, -60.0)

func _wave_done() -> void:
	running = false
	_busy = true
	AudioManager.set_boss_music(false)
	AudioManager.play_sfx("star")
	_clear_hints()
	player.heal_fraction(0.5)
	await _wait(1.0)
	if player.current_hp <= 0:
		_busy = false
		return
	var said: Array = [
		[["trainer", "Old Warrior", "Fear is a wolf. Turn your back and it bites. Look at it, and it's just a wolf."]],
		[["hero", "Hero", "I did wound him. That won't change."], ["trainer", "Old Warrior", "It won't. But he sits by your fire and eats soup. Think about it."]],
		[["hero", "Hero", "It's quiet... Is that all of them?"], ["trainer", "Old Warrior", "Those were the pups, boy. Behind you."]],
	][wave]
	await DialogueBox.say(self, said)
	if wave < WAVES.size() - 1:
		wave += 1
		spawn_index = wave
		GameState.set_story_checkpoint(wave, stage)
		_busy = false
		_begin_wave()
	else:
		_beast_wakes()

func _beast_wakes() -> void:
	PlayerInput.locked = true
	player.velocity.x = 0.0
	if player.current_form.form_id != "human":
		player.apply_form(player.available_forms["human"], true)
	player.beast.reset()
	GameState.train_bear(maxf(0.1, 0.5 - GameState.bear_control), 0.65)
	for i in 3:
		AudioManager.play_sfx("stomp")
		player.trigger_screen_shake(5.0 + i * 3.0, 0.35)
		await _wait(0.75)
	_eyes.position.x = clampf(player.global_position.x, 240.0, 960.0)
	create_tween().tween_property(_eyes, "open", 1.0, 1.2)
	AudioManager.play_sfx("yeti_roar")
	await _wait(1.6)
	await DialogueBox.say(self, [
		["beast", "???", "Finally. You've stopped hiding."],
		["hero", "Hero", "You are... the bear?"],
		["beast", "???", "I am everything you lock up. And I am tired of the cage."],
		["hero", "Hero", "Then come out."],
	])
	end_chapter("chapter3_beast", "Chapter three, part four")

func _say(text: String, time: float, size := 24) -> void:
	_whisper.text = text
	_whisper.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_whisper.add_theme_font_override("font", UIStyle.big)
	_whisper.add_theme_font_size_override("font_size", size)
	_whisper.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_whisper, "modulate:a", 1.0, 0.15)
	tw.tween_interval(time)
	tw.tween_property(_whisper, "modulate:a", 0.0, 0.35)

func _after_fall() -> void:
	running = false
	AudioManager.set_boss_music(false)
	for f in get_tree().get_nodes_in_group("foes"):
		f.queue_free()
	player.beast.reset()
	if not _over and not _busy:
		_busy = true
		await _wait(0.8)
		_busy = false
		_begin_wave()

class _Drift extends Sprite2D:
	var home := Vector2.ZERO
	var _t := randf() * 9.0
	func _process(delta: float) -> void:
		_t += delta
		position = (home + Vector2(sin(_t * 0.3) * 8.0, sin(_t * 0.7) * 6.0)).round()

## The beast behind the trees: a dark head as big as a house with burning eyes
class _Eyes extends Node2D:
	var open := 0.0
	var _t := 0.0
	func _ready() -> void:
		z_index = -9
	func _process(delta: float) -> void:
		_t += delta
		visible = open > 0.0
		queue_redraw()
	func _draw() -> void:
		var dark := Color(0.13, 0.05, 0.2, 0.9 * open)
		var y := -90.0
		while y < 190.0:              # head and shoulders in rows of 4 px
			var w := 0.0
			if y < -50.0:
				w = 0.0
			elif y < 60.0:
				w = sqrt(maxf(0.0, 1.0 - pow((y - 20.0) / 72.0, 2.0))) * 96.0
			else:
				w = 80.0 + (y - 60.0) * 1.5
			w = roundf(w / 4.0) * 4.0
			if w > 0.0:
				draw_rect(Rect2(-w, y, w * 2.0, 4), dark)
			if y < -12.0:             # ears
				var e := roundf(sqrt(maxf(0.0, 1.0 - pow((y + 40.0) / 28.0, 2.0))) * 26.0 / 4.0) * 4.0
				if e > 0.0 and y < -44.0 or e > 0.0 and w < 70.0:
					draw_rect(Rect2(-70.0 - e, y, e * 2.0, 4), dark)
					draw_rect(Rect2(70.0 - e, y, e * 2.0, 4), dark)
			y += 4.0
		var blink := 0.15 if fmod(_t, 4.2) > 4.05 else 1.0
		for side in [-1.0, 1.0]:
			for i in 7:
				var h: float = [4, 8, 12, 12, 12, 8, 4][i] * open * blink
				var at := Vector2(side * (20.0 + i * 4.0) - (4.0 if side < 0.0 else 0.0), 14.0 - i * 2.0 - h * 0.5)
				draw_rect(Rect2(at.round(), Vector2(4, maxf(1.0, roundf(h)))), Color(1.0, 0.35, 0.2, open))
			draw_rect(Rect2(side * 32.0 - 2.0, 4.0, 4, 8.0 * open * blink), Color(1.0, 0.9, 0.5, open))
