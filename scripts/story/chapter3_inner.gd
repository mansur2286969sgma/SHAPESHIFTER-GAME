class_name Chapter3Inner
extends StoryLevel

## Inside the hero's head. Three crowds of demons: fear, guilt, anger. They feed on rage: the
## angrier the hero (the Bear's red bar), the bigger, faster and tougher they are. Calm down
## and they shrink. Then the beast itself comes. It can't be killed: at the end the hero has to
## put his hands down, stand before it and hold on until it lies down.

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
var _boss: BeastBoss
var _fight := false          # the stage of the beast
var _shard_t := 3.0
var _reached := 1            # a fall does not start the whole fight over
var _seen_beast := false
## the last trial: 0 none, 1 come closer, 2 it roars, 3 done
var trust := 0
var calm := 0                # how many roars he has stood
var presses := 0
var _roar_t := 0.0
var _look: AnimatedSprite2D
var _ui: Control
var _pop := 0.0
const ROARS := 3
const NEED := 6
const ROAR_TIME := 2.4

func _setup() -> void:
	level_id = "chapter3_inner"
	stage = "chapter3_inner"
	time = "dream"
	level_end = 1200.0
	solids = [
		[Vector2(-60, -500), Vector2(0, 380), false],
		[Vector2(0, 300), Vector2(1200, 380), false],
		[Vector2(250, 236), Vector2(360, 248), true],
		[Vector2(540, 236), Vector2(660, 248), true],
		[Vector2(840, 236), Vector2(950, 248), true],
		[Vector2(1200, -500), Vector2(1260, 380), false],
	]
	# the same place three times: the checkpoint is the crowd
	spawns = [Vector2(600, 270), Vector2(600, 270), Vector2(600, 270)]
	if GameState.story_stage == "chapter3_beast" or (GameState.test_mode and GameState.test_stage == "chapter3_beast"):
		stage = "chapter3_beast"
		_fight = true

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
	_whisper.offset_top = 112
	_whisper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_whisper.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_whisper.modulate.a = 0.0
	layer.add_child(_whisper)
	if _fight:
		_beast_comes.call_deferred()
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
	if _fight:
		_beast_tick(delta)
		return
	if not running or _busy:
		return
	var alive := _shades()
	var a := anger()
	for f in alive:
		f.anger = move_toward(f.anger, a, delta * 1.5)
	if a > 0.5 and not _warned:
		_warned = true
		_hint("They feed on your rage! Become a man, calm down, and they will shrink.", func(): return anger() < 0.05 or not running, true)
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
	_fight = true
	stage = "chapter3_beast"
	spawn_index = 0
	GameState.set_story_stage(stage)
	_beast_comes()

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
	if _fight:
		_beast_reset()
		return
	running = false
	AudioManager.set_boss_music(false)
	for f in get_tree().get_nodes_in_group("foes"):
		f.queue_free()
	player.beast.reset()
	if not _busy:
		_busy = true
		await _wait(0.8)
		_busy = false
		_begin_wave()

# ------------------------------------------------------------------ the beast

func _beast_comes() -> void:
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	if _eyes.open < 1.0 and not _seen_beast:
		_eyes.open = 1.0
		await _wait(0.8)
	player.heal_full()
	player.beast.reset()
	create_tween().tween_property(_eyes, "open", 0.0, 0.8)
	_boss = BeastBoss.new()
	_boss.phase = _reached
	_boss.arena_left = 0.0
	_boss.arena_right = 1200.0
	var side := 1.0 if player.global_position.x < 600.0 else -1.0
	_boss.position = Vector2(clampf(player.global_position.x + side * 300.0, 100.0, 1100.0), -60.0)
	_boss.facing = -side
	add_child(_boss)
	_boss.worn_out.connect(_worn_out)
	_boss.phase_changed.connect(_phase)
	AudioManager.set_boss_music(true)
	await _wait(1.0)
	player.trigger_screen_shake(12.0, 0.5)
	AudioManager.play_sfx("yeti_roar")
	await _wait(0.6)
	PlayerInput.locked = false
	_boss.show_bar()
	_busy = false
	_seen_beast = true
	_hint("When it scrapes the ground, get up on a ledge. When it leaps, jump over the waves.", func(): return _boss == null or not is_instance_valid(_boss) or _boss.phase > 1)

func _phase(n: int) -> void:
	_reached = n
	player.heal_fraction(0.4)
	_say(tr("You are afraid of me!" if n == 2 else "WHY WON'T YOU FALL?!"), 1.6, 12 if n == 2 else 24)
	_shard_t = 0.8
	if n == 2:
		_hint("The sky is falling: step out of the light.", func(): return not is_instance_valid(_boss) or _boss.phase > 2 or trust > 0)

func _beast_tick(delta: float) -> void:
	_pop = maxf(0.0, _pop - delta * 6.0)
	if not is_instance_valid(_boss) or _busy:
		return
	if trust > 0:
		_trust_tick(delta)
		return
	_boss.anger = move_toward(_boss.anger, anger(), delta * 1.5)
	for f in _shades():
		f.anger = _boss.anger
	if _boss.phase >= 2:
		_shard_t -= delta
		if _shard_t <= 0.0:
			_shard_t = 4.6 if _boss.phase == 2 else 4.2
			for i in (3 if _boss.phase == 2 else 4):
				var s := SkyShard.new()
				# the first one looks for the hero, the others fall around
				var x := player.global_position.x + (0.0 if i == 0 else randf_range(-260.0, 260.0))
				s.position = Vector2(clampf(x, 24.0, 1176.0), 300.0)
				add_child(s)
				if i > 0:
					s._t = -0.18 * i
		if _boss.phase == 2 and _boss._s == BeastBoss.S.ROAR and _shades().size() < 2:
			_spawn("wolf")

## It has no strength left, and neither side can win this with blows
func _worn_out() -> void:
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	player.story_safe = true
	_clear_hints()
	for f in _shades():
		ParticleBurst.spawn_at(self, f.global_position, 10, Color(0.1, 0.04, 0.16), Color(0.5, 0.15, 0.4), 20.0, 80.0, 0.5, 4, -60.0)
		f.queue_free()
	AudioManager.set_boss_music(false)
	if player.current_form.form_id != "human":
		player.apply_form(player.available_forms["human"], true)
	player.beast.reset()
	# it backs away: the last steps are the hero's to make
	await _wait(0.6)
	var side := 1.0 if player.global_position.x < 600.0 else -1.0
	if absf(_boss.global_position.x - player.global_position.x) < 230.0:
		create_tween().tween_property(_boss, "global_position:x", clampf(player.global_position.x + side * 260.0, 90.0, 1110.0), 0.9)
	await _wait(1.1)
	_boss.play("hurt")
	await DialogueBox.say(self, [
		["beast", "???", "Hit me! You've always hit me. Finish it!"],
		["trainer", "Old Warrior", "Enough, boy. Put your hands down. You can't win against yourself."],
		["hero", "Hero", "..."],
	])
	_build_look()
	trust = 1
	_busy = false
	player.weapons.put_away()
	_hint("Don't strike. Come up to it.", func(): return trust != 1, true)

func _build_look() -> void:
	# the same bear without the darkness shows through
	_look = AnimatedSprite2D.new()
	_look.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/beast_calm", Vector2i(202, 187), {
		"idle": {"frames": 4, "fps": 5.0, "loop": true}, "roar": {"frames": 4, "fps": 10.0, "loop": true}, "lie": {"frames": 4, "fps": 3.0, "loop": true}})
	_look.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_look.position = _boss.sprite.position
	_look.modulate.a = 0.0
	_boss.add_child(_look)
	_pose("idle")
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	_ui = Control.new()
	_ui.position = Vector2(240, 214)
	_ui.visible = false
	_ui.draw.connect(func():
		var w := NEED * 11.0
		_ui.draw_texture_rect(UIStyle.tex("button_on"), Rect2(-15, -12 - roundf(_pop * 3.0), 30, 20), false)
		UIStyle.draw_text(_ui, Vector2(-15, 2 - roundf(_pop * 3.0)), Settings.binding_text("block"), 12, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 30.0)
		for i in NEED:
			_ui.draw_rect(Rect2(-w * 0.5 + i * 11.0, 13, 10, 5), UIStyle.DARK)
			_ui.draw_rect(Rect2(-w * 0.5 + i * 11.0 + 1.0, 14, 8, 3), Color("7df0ff") if i < presses else Color("4a2f21"))
		_ui.draw_rect(Rect2(-w * 0.5, 20, w - 1.0, 3), UIStyle.DARK)
		_ui.draw_rect(Rect2(-w * 0.5 + 1.0, 21, roundf((w - 3.0) * clampf(_roar_t / ROAR_TIME, 0.0, 1.0)), 1), Color("d0453f")))
	layer.add_child(_ui)

func _pose(anim: String) -> void:
	_boss.play(anim)
	if _look.sprite_frames.has_animation(anim):
		_look.play(anim)
		_look.frame = 0

func _trust_tick(delta: float) -> void:
	_look.flip_h = _boss.facing < 0.0
	_look.modulate.a = move_toward(_look.modulate.a, calm / float(ROARS), delta * 0.8)
	_ui.queue_redraw()
	var d := absf(player.global_position.x - _boss.global_position.x)
	if trust == 1:
		# a blow now: it backs off and trusts him less
		if player._anim_attack_timer > 0.0 and d < 170.0 and _roar_t <= 0.0:
			_roar_t = 1.2
			calm = maxi(0, calm - 1)
			AudioManager.play_sfx("yeti_roar")
			player.trigger_screen_shake(6.0, 0.3)
			player.velocity = Vector2(signf(player.global_position.x - _boss.global_position.x) * 420.0, -180.0)
			player._show_feedback(tr("Don't strike!"), Color(1.0, 0.7, 0.6))
		_roar_t = maxf(0.0, _roar_t - delta)
		if d < 128.0 and player.is_on_floor() and _roar_t <= 0.0 and player.current_form.form_id == "human":
			trust = 2
			presses = 0
			_roar_t = ROAR_TIME
			_pose("roar")
			_ui.visible = true
			PlayerInput.locked = true
			player.velocity.x = 0.0
			player.facing_direction = signf(_boss.global_position.x - player.global_position.x)
			player.update_facing_visuals()
			AudioManager.play_sfx("yeti_roar")
			_say(tr(["Hit me!", "Run! Everyone runs!", "Why... are you still here?"][calm]), 1.7, 12)
			_hint("Stand. Press [Block] again and again!", func(): return trust != 2, true)
	elif trust == 2:
		_roar_t -= delta
		player.trigger_screen_shake(2.0 + 2.0 * _roar_t / ROAR_TIME, 0.1)
		if not get_tree().paused and Input.is_action_just_pressed("block"):
			presses += 1
			_pop = 1.0
			AudioManager.play_sfx_pitch("step_heavy", 0.8 + presses * 0.06, -4.0)
		if presses >= NEED:
			calm += 1
			_ui.visible = false
			AudioManager.play_sfx("star")
			ShockRing.spawn(self, player.global_position, Color(0.5, 0.95, 1.0), 70.0, 0.5, 3.0)
			if calm >= ROARS:
				trust = 3
				_lies_down()
			else:
				trust = 1
				PlayerInput.locked = false
				_pose("idle")
				_roar_t = 1.0
				# it takes a step back, he has to come closer again
				var away := signf(_boss.global_position.x - player.global_position.x)
				if _boss.global_position.x + away * 130.0 < 90.0 or _boss.global_position.x + away * 130.0 > 1110.0:
					away = 0.0
				create_tween().tween_property(_boss, "global_position:x", _boss.global_position.x + away * 110.0, 0.6)
		elif _roar_t <= 0.0:
			_ui.visible = false
			trust = 1
			_roar_t = 0.8
			PlayerInput.locked = false
			_pose("idle")
			player.velocity = Vector2(signf(player.global_position.x - _boss.global_position.x) * 460.0, -200.0)
			player._show_feedback(tr("Not yet. Again."), Color(1.0, 0.85, 0.5))

func _lies_down() -> void:
	_busy = true
	PlayerInput.locked = true
	_clear_hints()
	await _wait(0.7)
	_pose("lie")
	AudioManager.play_sfx("step_heavy")
	create_tween().tween_property(_look, "modulate:a", 1.0, 1.4)
	await _wait(1.5)
	_boss.sprite.visible = false
	await DialogueBox.say(self, [
		["beast", "Bear", "You're not afraid?"],
		["hero", "Hero", "I am. But you're mine. And I'm yours."],
	])
	PlayerInput.locked = true
	# he walks up and puts his hand on it
	var side := signf(player.global_position.x - _boss.global_position.x)
	var spot := _boss.global_position.x + side * 92.0
	PlayerInput.locked = false
	PlayerInput.puppet = true
	var n := 0
	while absf(player.global_position.x - spot) > 5.0 and n < 160:
		PlayerInput.puppet_axis = signf(spot - player.global_position.x) * 0.55
		n += 1
		await get_tree().physics_frame
	PlayerInput.puppet_axis = 0.0
	PlayerInput.puppet = false
	PlayerInput.locked = true
	player.velocity.x = 0.0
	player.facing_direction = -side
	player.update_facing_visuals()
	await _wait(0.3)
	player.story_anim = "pickup"
	await _wait(0.7)
	# the bear becomes light and comes home
	AudioManager.play_sfx("transform_first")
	var body := create_tween()
	body.tween_property(_look, "modulate", Color(2.0, 2.4, 2.6, 0.0), 2.2)
	for i in 40:
		var from := _boss.global_position + Vector2(randf_range(-70, 70), randf_range(-20, 44))
		var to := player.global_position + Vector2(0, -12)
		ParticleBurst.spawn_at(self, from.lerp(to, i / 39.0), 4, Color(0.5, 0.95, 1.0), Color(1.0, 0.95, 0.7), 10.0, 60.0, 0.6, 3, -30.0)
		await _wait(0.05)
	player.story_anim = ""
	GameState.train_bear(1.0, 0.8)
	ShockRing.spawn(self, player.global_position, Color(0.6, 0.95, 1.0), 130.0, 0.8, 4.0)
	await _wait(0.8)
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	var veil := ColorRect.new()
	veil.color = Color(1.0, 0.95, 0.86, 0.0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(veil)
	await create_tween().tween_property(veil, "color:a", 1.0, 1.6).finished
	go_to_stage("chapter3_end")

func _beast_reset() -> void:
	hud.hide_boss_bar()
	AudioManager.set_boss_music(false)
	for s in get_children():
		if s is SkyShard or s is BeastWave or s is Foe:
			s.queue_free()
	if is_instance_valid(_boss):
		_boss.queue_free()
	_boss = null
	_busy = true
	await _wait(0.7)
	_beast_comes()

func _exit_tree() -> void:
	PlayerInput.puppet = false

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
