class_name RageSequence
extends Node2D

## The bear's power takes the hero.
##   1. FREE: the player smashes black shades as a huge bear. It feels great.
##   2. RESTRAIN: the shades get faces. The rage climbs by itself; every press of Block pushes it
##      back, but it climbs faster and faster and the presses get weaker, so it always wins.
##      Without resisting the bear lunges at people, and after three lunges it is over too.
##   3. The last blow lands on the wizard who tried to help, and everything goes dark.

signal finished()

const KILLS := 14
const FREE_TIME := 70.0
const RESTRAIN_TIME := 45.0   # safety net only
## Resisting for at least this long counts as a real fight: then the rage takes over at once
const FOUGHT_TIME := 7.0
const FOUGHT_PRESSES := 12

var level: StoryLevel
var player: Player
var left := 0.0
var right := 800.0
var floor_y := 300.0
## name -> AnimatedSprite2D of the people nearby
var people: Dictionary = {}
var phase := 0
var kills := 0
var rage := 40.0
var lunges := 0
var presses := 0
var resisted := 0.0       # how long the player really held out

var _t := 0.0
var _spawn_t := 0.0
var _filter: RageFilter
var _ui: Control
var _whisper: Label
var _lunge: AnimatedSprite2D = null
var _busy := false
var _pop := 0.0

func start(from_pos: Vector2) -> void:
	player = level.player
	PlayerInput.locked = true
	_filter = RageFilter.new()
	add_child(_filter)
	_build_ui()
	# the mark's power runs over to the hero
	AudioManager.play_sfx("transform_first")
	for i in 26:
		await get_tree().create_timer(0.05, false).timeout
		var u := i / 25.0
		var at := from_pos.lerp(player.global_position + Vector2(0, -12), u) + Vector2(0, -sin(u * PI) * 26.0)
		ParticleBurst.spawn_at(level, at, 4, Color(0.5, 0.95, 1.0).lerp(Color(1.0, 0.3, 0.25), u), Color.WHITE, 10.0, 50.0, 0.5, 3, -20.0)
	player.trigger_screen_shake(8.0, 0.8)
	AudioManager.play_sfx("yeti_roar")
	_filter.fade_to(1.0, 0.7)
	for id in people:
		people[id].visible = false
	for f in player.available_forms.values():
		f.unlocked = false   # no way back
	player.story_safe = true
	player.global_position.y -= 2.0
	player.apply_form(RageBearForm.new(), false)
	player.story_anim = "roar"
	ParticleBurst.spawn_at(level, player.global_position, 30, Color(0.4, 0.15, 0.2), Color(1.0, 0.3, 0.2), 60.0, 220.0, 0.7, 4, 100.0)
	_say("RAGE", 1.6, 24)
	await get_tree().create_timer(1.2, false).timeout
	player.story_anim = ""
	PlayerInput.locked = false
	AudioManager.set_boss_music(true)
	level._hint("Shadows are everywhere! Smash them: [J], [L].", func(): return phase != 1)
	phase = 1
	_t = 0.0

func _physics_process(delta: float) -> void:
	_t += delta
	match phase:
		1:
			_free(delta)
		2:
			_restrain(delta)

# ------------------------------------------------------------------ 1. free

func _free(delta: float) -> void:
	_spawn_t -= delta
	var alive := _shades()
	if _spawn_t <= 0.0 and alive.size() < 5 and kills + alive.size() < KILLS + 2:
		_spawn_t = 0.55
		var f := Foe.create(["rogue", "wolf", "rogue", "brute"][randi() % 4])
		f.shade = true
		f.max_attackers = 3
		var side := -1.0 if randf() < 0.5 else 1.0
		var x := clampf(player.global_position.x + side * randf_range(170.0, 250.0), left + 30.0, right - 30.0)
		if absf(x - player.global_position.x) < 90.0:
			x = clampf(player.global_position.x - side * 200.0, left + 30.0, right - 30.0)
		f.position = Vector2(x, floor_y - Foe.KINDS[f.kind]["size"].y * 0.5 - 1.0)
		f.defeated.connect(func(_e): _killed())
		level.add_child(f)
		ParticleBurst.spawn_at(level, f.position, 9, Color(0.1, 0.02, 0.06), Color(0.5, 0.05, 0.1), 20.0, 80.0, 0.5, 4, -60.0)
	if kills >= KILLS or _t > FREE_TIME:
		_faces()

func _killed() -> void:
	kills += 1
	if kills == 7:
		_say("Stop!..", 1.4, 10)
	elif kills == 11:
		_say("Lad, it's us!", 1.6, 10)
		_filter.strength = 0.35   # for a blink the world looks right
		_filter.fade_to(1.0, 0.5)

func _shades() -> Array:
	return get_tree().get_nodes_in_group("foes").filter(func(f): return f.shade and not f.is_dead)

# ------------------------------------------------------------------ 2. restrain

func _faces() -> void:
	phase = 0
	PlayerInput.locked = true
	for f in _shades():
		ParticleBurst.spawn_at(level, f.global_position, 10, Color(0.1, 0.02, 0.06), Color(0.5, 0.05, 0.1), 20.0, 80.0, 0.6, 4, -60.0)
		f.queue_free()
	var px := clampf(player.global_position.x, left + 230.0, right - 230.0)
	var spots := {"guide": 150.0, "wizard": 215.0, "bear_man": -170.0}
	for id in people:
		var a: AnimatedSprite2D = people[id]
		a.position.x = px + spots[id]
		a.flip_h = spots[id] > 0.0
		a.modulate = Color(0.09, 0.02, 0.06)
		a.visible = true
	_say("These are not shadows...", 2.0, 12)
	await get_tree().create_timer(1.2, false).timeout
	for id in people:
		create_tween().tween_property(people[id], "modulate", Color(1.0, 0.8, 0.8), 0.7)
	_filter.fade_to(0.75, 0.6)
	await get_tree().create_timer(1.0, false).timeout
	level._hint("They are people! Press [Block] again and again to hold yourself back!", func(): return phase != 2)
	player.current_stamina = player.max_stamina
	rage = 45.0
	_ui.visible = true
	phase = 2
	_t = 0.0

## How much one press still helps: 1 at the start, fading to 0.4
func will() -> float:
	return maxf(0.4, 1.0 - _t / 32.0)

func _restrain(delta: float) -> void:
	player.velocity.x = move_toward(player.velocity.x, 0.0, 2000.0 * delta)
	_pop = maxf(0.0, _pop - delta * 6.0)
	_ui.queue_redraw()
	if _busy:
		return
	# the stamina bar shows the strength that is left
	player.current_stamina = player.max_stamina * (will() - 0.4) / 0.6
	player.stamina_changed.emit(player.current_stamina, player.max_stamina)
	rage += (24.0 + 3.0 * _t + 8.0 * lunges) * delta
	if Input.is_action_just_pressed("block"):
		presses += 1
		resisted = _t
		rage = maxf(0.0, rage - 8.5 * will())
		_pop = 1.0
		player.trigger_screen_shake(2.0, 0.08)
		AudioManager.play_sfx_pitch("step_heavy", randf_range(0.8, 1.0), -8.0)
	_filter.strength = lerpf(0.5, 1.0, clampf(rage / 100.0, 0.0, 1.0))
	player.story_anim = "roar" if rage > 72.0 else "idle"
	if lunges >= 3 or _t > RESTRAIN_TIME:
		_last_blow()
	elif rage >= 100.0:
		if resisted >= FOUGHT_TIME and presses >= FOUGHT_PRESSES:
			_say("I can't...", 1.2, 14)
			_last_blow()   # he fought, and it was still stronger
		else:
			_lunge_at(_nearest(), false)

func _nearest() -> AnimatedSprite2D:
	var best: AnimatedSprite2D = null
	for id in people:
		var a: AnimatedSprite2D = people[id]
		if best == null or absf(a.position.x - player.global_position.x) < absf(best.position.x - player.global_position.x):
			best = a
	return best

## The bear goes for someone by itself. They jump back in the last moment (except the last time).
func _lunge_at(who: AnimatedSprite2D, for_real: bool) -> void:
	_busy = true
	player.story_anim = ""
	AudioManager.play_sfx("yeti_roar")
	var dir := signf(who.position.x - player.global_position.x)
	player.facing_direction = dir
	player.update_facing_visuals()
	var n := 0
	while absf(who.position.x - player.global_position.x) > 58.0 and n < 90:
		await get_tree().physics_frame
		player.velocity.x = dir * 330.0
		n += 1
	if for_real:
		return
	player.attack_cooldown_timer = 0.0
	player.current_form.attack(player)
	var to := clampf(who.position.x + dir * 90.0, left + 40.0, right - 40.0)
	if absf(to - who.position.x) < 40.0:
		to = clampf(player.global_position.x - dir * 150.0, left + 40.0, right - 40.0)
	create_tween().tween_property(who, "position:x", to, 0.3).set_ease(Tween.EASE_OUT)
	player.trigger_screen_shake(7.0, 0.3)
	_say(["Stop!..", "No! Not them!", "I can't..."][mini(lunges, 2)], 1.1, 12)
	lunges += 1
	rage = 30.0
	await get_tree().create_timer(0.7, false).timeout
	_busy = false

# ------------------------------------------------------------------ 3. the last blow

func _last_blow() -> void:
	phase = 3
	_busy = true
	_ui.visible = false
	player.current_stamina = 0.0
	player.stamina_changed.emit(0.0, player.max_stamina)
	var w: AnimatedSprite2D = people["wizard"]
	var side := 1.0 if player.global_position.x < (left + right) * 0.5 else -1.0
	w.position.x = player.global_position.x + side * 170.0
	w.flip_h = side > 0.0
	for id in ["guide", "bear_man"]:   # only he dares to come close
		people[id].position.x = clampf(player.global_position.x - side * (190.0 if id == "guide" else 235.0), left + 20.0, right - 20.0)
		people[id].flip_h = side < 0.0
	if w.sprite_frames.has_animation("talk"):
		w.play("talk")
	_say("Fight it, boy! I know how it feels!", 2.0, 11)
	await get_tree().create_timer(1.9, false).timeout
	await _lunge_at(w, true)
	player.attack_cooldown_timer = 0.0
	player.current_form.attack(player)
	Engine.time_scale = 0.25
	AudioManager.play_sfx("bear_smash")
	player.trigger_screen_shake(12.0, 0.5)
	w.modulate = Color(1.6, 0.5, 0.5)
	if w.sprite_frames.has_animation("kneel"):
		w.play("kneel")
	create_tween().tween_property(w, "position:x", w.position.x + player.facing_direction * 60.0, 0.12)
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color(0.5, 0.0, 0.02, 0.0)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_interval(0.35)
	tw.tween_property(black, "color", Color(0.4, 0.0, 0.02, 1.0), 0.12)
	tw.tween_property(black, "color", Color(0.0, 0.0, 0.0, 1.0), 0.9)
	await tw.finished
	Engine.time_scale = 1.0
	AudioManager.set_boss_music(false)
	await get_tree().create_timer(1.2, false).timeout
	finished.emit()

# ------------------------------------------------------------------ screen

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	_whisper = GamePopup.label("", 12, Color(1.0, 0.9, 0.85))
	_whisper.add_theme_color_override("font_outline_color", Color(0.25, 0.0, 0.02))
	_whisper.add_theme_constant_override("outline_size", 5)
	_whisper.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_whisper.offset_top = 74
	_whisper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_whisper.modulate.a = 0.0
	layer.add_child(_whisper)
	_ui = Control.new()
	_ui.position = Vector2(150, 222)
	_ui.visible = false
	_ui.draw.connect(func():
		_ui.draw_rect(Rect2(-2, -2, 184, 12), Color(0.05, 0.0, 0.02, 0.9))
		_ui.draw_rect(Rect2(0, 0, 180.0 * clampf(rage / 100.0, 0.0, 1.0), 8), Color(1.0, 0.25, 0.15) if rage > 70.0 else Color(0.85, 0.35, 0.25))
		# the key to press, jumping on every hit
		var k := 13.0 + 5.0 * _pop
		var c := Vector2(90, 24)
		_ui.draw_rect(Rect2(c - Vector2(k, k * 0.62), Vector2(k, k * 0.62) * 2.0), Color(0.12, 0.05, 0.07).lerp(Color(1.0, 0.85, 0.5), _pop * 0.6))
		_ui.draw_rect(Rect2(c - Vector2(k, k * 0.62), Vector2(k, k * 0.62) * 2.0), Color(1.0, 0.8, 0.5), false, 1.0)
		_ui.draw_string(ThemeDB.fallback_font, c + Vector2(-20, 4), Settings.binding_text("block"), HORIZONTAL_ALIGNMENT_CENTER, 40, 10, Color(1.0, 0.95, 0.85)))
	layer.add_child(_ui)
	var l := GamePopup.label("RAGE", 8, Color(1.0, 0.7, 0.6))
	l.position = Vector2(0, -14)
	_ui.add_child(l)

func _say(text: String, time: float, size: int) -> void:
	_whisper.text = text
	_whisper.add_theme_font_size_override("font_size", size)
	_whisper.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_whisper, "modulate:a", 1.0, 0.12)
	tw.tween_interval(time)
	tw.tween_property(_whisper, "modulate:a", 0.0, 0.3)
