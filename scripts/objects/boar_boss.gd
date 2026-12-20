class_name BoarBoss
extends CharacterBody2D

## Boss of the Forest: THORNBACK, a huge boar. The first, "teaching" boss.
## Its thorny hide can't be hurt while it's on its feet. It scrapes the ground, then CHARGES.
## Jump over it, fly up as the Bird, or slip aside, so it RAMS the arena wall and gets dazed.
## While dazed anything hurts it (it shakes free after a few hits).
## Other attack: a HOP that throws thorns up in an arc. When enraged it charges twice in a row.

const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

signal health_changed(hp: int, max_hp: int)
signal defeated_boss()

@export var max_health: int = 14
@export var arena_left: float = 5530.0
@export var arena_right: float = 6280.0
@export var gravity: float = 1300.0
@export var charge_speed: float = 250.0
@export var contact_damage: int = 1
@export var daze_time: float = 3.0
@export var hits_per_daze: int = 4
@export var body_size: Vector2 = Vector2(46, 30)

enum S { IDLE, CHOOSE, SCRAPE, CHARGE, DAZED, HOP, RECOVER, DEAD }

var state: int = S.IDLE
var current_health: int = 14
var is_dead: bool = false
var _t: float = 0.0
var _dir: float = -1.0
var _enraged: bool = false
var _charges_left: int = 0
var _cycle: int = 0
var _hits: int = 0
var _anim_t: float = 0.0
var _hurt_flash: float = 0.0
var _dust_t: float = 0.0
var _start_pos: Vector2

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	if GameState.hard_mode:
		max_health = int(max_health * 1.3)
		contact_damage += 1
		daze_time *= 0.8
	# New Game+: tougher every cycle
	max_health = int(round(max_health * GameState.boss_hp_mult()))
	contact_damage += GameState.boss_dmg_bonus()
	current_health = max_health
	_start_pos = global_position
	z_index = 2
	if collision_shape:
		collision_shape.shape = collision_shape.shape.duplicate()
		(collision_shape.shape as RectangleShape2D).size = body_size
	var rect = get_node_or_null("ColorRect")
	if rect:
		rect.visible = false

func activate() -> void:
	if state == S.IDLE and not is_dead:
		_play("yeti_roar", 0.0, 1.5)
		_shake(4.0)
		_feedback(tr("SNORT!"), Color(1.0, 0.8, 0.5))
		_set_state(S.CHOOSE, 0.8)

func reset_fight() -> void:
	if is_dead:
		return
	global_position = _start_pos
	velocity = Vector2.ZERO
	current_health = max_health
	_enraged = false
	_cycle = 0
	_hits = 0
	state = S.IDLE
	health_changed.emit(current_health, max_health)
	for n in get_tree().get_nodes_in_group("boss_projectiles"):
		n.queue_free()

func _set_state(s: int, t: float = 0.0) -> void:
	state = s
	_t = t

func _player() -> Node2D:
	var ps = get_tree().get_nodes_in_group("player")
	return ps[0] if not ps.is_empty() and is_instance_valid(ps[0]) else null

func _physics_process(delta: float) -> void:
	_anim_t += delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	if is_dead:
		queue_redraw()
		return
	var p := _player()
	if not is_on_floor():
		velocity.y += gravity * delta
	_t -= delta
	match state:
		S.IDLE:
			velocity.x = 0.0
		S.CHOOSE:
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			if p:
				_dir = signf(p.global_position.x - global_position.x)
				if _dir == 0.0:
					_dir = 1.0
			if _t <= 0.0:
				_cycle += 1
				if _cycle % 3 == 0:
					velocity = Vector2(_dir * 60.0, -430.0)
					_set_state(S.HOP)
				else:
					_charges_left = 2 if _enraged else 1
					_start_scrape()
		S.SCRAPE:
			velocity.x = 0.0
			_dust_t -= delta
			if _dust_t <= 0.0:
				_dust_t = 0.15
				_dust(global_position + Vector2(-_dir * 18.0, body_size.y * 0.5), 3, -_dir)
			if _t <= 0.0:
				_set_state(S.CHARGE, 4.0)
				_play("bear_push", 0.05, 0.8)
		S.CHARGE:
			var spd := charge_speed * (1.3 if _enraged else 1.0)
			velocity.x = move_toward(velocity.x, _dir * spd, 900.0 * delta)
			_dust_t -= delta
			if _dust_t <= 0.0:
				_dust_t = 0.08
				_dust(global_position + Vector2(-_dir * 20.0, body_size.y * 0.5), 2, -_dir)
			var hit_wall := (_dir < 0.0 and global_position.x <= arena_left + body_size.x * 0.5 + 2.0) or (_dir > 0.0 and global_position.x >= arena_right - body_size.x * 0.5 - 2.0) or is_on_wall()
			if hit_wall:
				_crash()
			elif _t <= 0.0:
				_set_state(S.CHOOSE, 0.6)
		S.DAZED:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _t <= 0.0:
				_get_up()
		S.HOP:
			if is_on_floor() and velocity.y >= 0.0 and _t < -0.1:
				_land_thorns()
				_set_state(S.CHOOSE, 0.9 if not _enraged else 0.6)
		S.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _t <= 0.0:
				_set_state(S.CHOOSE, 0.4)
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left + body_size.x * 0.5, arena_right - body_size.x * 0.5)
	if p and state != S.DAZED:
		_check_contact(p)
	queue_redraw()

func _start_scrape() -> void:
	var p := _player()
	if p:
		_dir = signf(p.global_position.x - global_position.x)
		if _dir == 0.0:
			_dir = 1.0
	_set_state(S.SCRAPE, 0.45 if _enraged else 0.7)
	_play("yeti_roar", 0.0, 1.8)

func _crash() -> void:
	velocity = Vector2(-_dir * 120.0, -200.0)
	_shake(6.0)
	_play("bear_smash", 0.0)
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position + Vector2(_dir * body_size.x * 0.5, 0), 16, Color(0.55, 0.42, 0.3), Color(0.85, 0.95, 0.6), 60.0, 200.0, 0.5, 3, 300.0)
	_drop_leaves()
	_charges_left -= 1
	if _charges_left > 0:
		# enraged: shakes it off once and charges straight back
		_dir = -_dir
		_set_state(S.SCRAPE, 0.5)
		_feedback(tr("Again!"), Color(1.0, 0.5, 0.4))
		return
	_hits = 0
	_set_state(S.DAZED, daze_time * (0.8 if _enraged else 1.0))
	_feedback(tr("BONK! It's dazed - attack!"), Color(1.0, 0.95, 0.4))

func _get_up() -> void:
	_play("yeti_roar", 0.0, 1.6)
	# shake free: knock the hero back a bit
	var p := _player()
	if p and absf(p.global_position.x - global_position.x) < 50.0 and "velocity" in p:
		p.velocity = Vector2(signf(p.global_position.x - global_position.x + 0.01) * 240.0, -220.0)
	_set_state(S.RECOVER, 0.5)

func _land_thorns() -> void:
	_shake(4.0)
	_play("bear_smash", 0.1, 1.3)
	if get_parent() == null:
		return
	var n := 5 if _enraged else 3
	for i in n:
		var r := BurrowerRock.new()
		r.global_position = global_position + Vector2(0, -body_size.y * 0.5)
		var spread := lerpf(-1.0, 1.0, float(i) / float(n - 1))
		r.velocity = Vector2(spread * 200.0, -380.0 + absf(spread) * 40.0)
		r.damage = 1
		r.set_meta("thorn", true)
		get_parent().add_child(r)
	_dust(global_position + Vector2(0, body_size.y * 0.5), 8, 0.0)

## Crashing into the wall shakes leaves (pretty, harmless)
func _drop_leaves() -> void:
	if get_parent() == null:
		return
	for k in 2:
		ParticleBurstClass.spawn_at(get_parent(), Vector2(global_position.x + _dir * 20.0 + randf_range(-30, 30), global_position.y - 140.0), 8, Color(0.4, 0.7, 0.3), Color(0.8, 0.7, 0.3), 10.0, 60.0, 1.2, 2, 90.0, Vector2.DOWN, 120.0)

func _check_contact(p: Node2D) -> void:
	if not p.has_method("take_enemy_hit") or not ("current_form" in p) or p.current_form == null:
		return
	var ph: Vector2 = p.current_form.collider_size * 0.5
	var eh: Vector2 = body_size * 0.5
	var d: Vector2 = (p.global_position - global_position).abs()
	if d.x < ph.x + eh.x - 4.0 and d.y < ph.y + eh.y - 4.0:
		var dmg := contact_damage + (1 if state == S.CHARGE else 0)
		p.take_enemy_hit(dmg, global_position, "Thornback", self)

func take_damage(amount: int, source: String) -> void:
	if is_dead or state == S.IDLE:
		return
	if state != S.DAZED:
		_play("ui_click", 0.0, 0.6)
		_feedback(tr("Ouch, thorns! Make it crash into a wall."), Color(0.85, 1.0, 0.7))
		return
	current_health = maxi(0, current_health - amount)
	health_changed.emit(current_health, max_health)
	_play("boss_hit", 0.05)
	_hurt_flash = 0.15
	_feedback("-%d" % amount, Color(1.0, 0.85, 0.3))
	if current_health <= 0:
		_die()
		return
	if not _enraged and current_health <= max_health / 2:
		_enraged = true
		_feedback(tr("ENRAGED!"), Color(1.0, 0.4, 0.3))
		_get_up()
		return
	_hits += 1
	if _hits >= hits_per_daze:
		_get_up()

func _die() -> void:
	is_dead = true
	state = S.DEAD
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	for n in get_tree().get_nodes_in_group("boss_projectiles"):
		n.queue_free()
	_play("yeti_roar", 0.0, 1.2)
	_shake(6.0)
	if get_parent():
		for k in 3:
			ParticleBurstClass.spawn_at(get_parent(), global_position + Vector2(randf_range(-20, 20), randf_range(-15, 10)), 16, Color(0.55, 0.4, 0.3), Color(0.8, 1.0, 0.6), 60.0, 200.0, 0.8, 3, 200.0)
	defeated_boss.emit()
	Engine.time_scale = 0.3
	Settings.rumble(0.7, 0.9, 0.5)
	get_tree().create_timer(0.9, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	GameState.unlock_achievement("boar")
	var tw = create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(self, "modulate:a", 0.0, 1.0)
	tw.tween_callback(queue_free)

# ---------------------------------------------------------------- drawing (procedural pixel boar)

func _draw() -> void:
	var f := _dir if _dir != 0.0 else 1.0
	var hide := Color(0.42, 0.3, 0.24)
	var dark := Color(0.28, 0.19, 0.15)
	var belly := Color(0.6, 0.47, 0.36)
	if _enraged:
		hide = Color(0.52, 0.28, 0.22)
	if _hurt_flash > 0.0:
		hide = Color(1.6, 1.3, 1.2)
	var bob := 0.0
	var leg_a := 0.0
	match state:
		S.CHARGE:
			leg_a = sin(_anim_t * 26.0) * 5.0
			bob = absf(sin(_anim_t * 26.0)) * -2.0
		S.SCRAPE:
			leg_a = sin(_anim_t * 18.0) * 3.0
		S.CHOOSE, S.RECOVER:
			bob = sin(_anim_t * 3.0) * 1.0
	var tilt := 0.0
	if state == S.DAZED:
		tilt = 0.12 * sin(_anim_t * 4.0)
	draw_set_transform(Vector2(0, bob), tilt, Vector2(f, 1.0))
	var hw := body_size.x * 0.5
	var hh := body_size.y * 0.5
	# legs
	for lx in [-hw + 8.0, -hw + 16.0, hw - 16.0, hw - 8.0]:
		var off: float = leg_a if int(lx) % 2 == 0 else -leg_a
		draw_rect(Rect2(lx - 3.0 + off * 0.4, hh - 8.0, 6.0, 10.0), dark)
	# body
	draw_rect(Rect2(-hw, -hh + 4.0, body_size.x, body_size.y - 10.0), hide)
	draw_circle(Vector2(-hw + 6.0, -hh + 12.0), 9.0, hide)
	draw_rect(Rect2(-hw + 4.0, hh - 12.0, body_size.x - 10.0, 5.0), belly)
	# thorny back
	for i in 7:
		var x := -hw + 4.0 + i * 6.0
		var h := 7.0 + (i % 2) * 3.0
		var pts := PackedVector2Array([Vector2(x - 3, -hh + 5), Vector2(x + 3, -hh + 5), Vector2(x + 1, -hh + 5 - h)])
		draw_colored_polygon(pts, Color(0.35, 0.55, 0.25) if not _enraged else Color(0.7, 0.35, 0.2))
	# head + snout
	draw_rect(Rect2(hw - 10.0, -hh + 6.0, 16.0, 16.0), hide)
	draw_rect(Rect2(hw + 4.0, -hh + 13.0, 7.0, 8.0), Color(0.75, 0.55, 0.5))
	draw_rect(Rect2(hw + 8.0, -hh + 15.0, 2.0, 2.0), dark)
	# ear
	draw_colored_polygon(PackedVector2Array([Vector2(hw - 8, -hh + 6), Vector2(hw - 2, -hh + 6), Vector2(hw - 6, -hh - 1)]), dark)
	# tusks
	draw_line(Vector2(hw + 3.0, -hh + 19.0), Vector2(hw + 9.0, -hh + 12.0), Color(0.95, 0.92, 0.8), 2.0)
	# eye
	var eye := Color(1.0, 0.3, 0.2) if (_enraged or state == S.CHARGE or state == S.SCRAPE) else Color(0.1, 0.08, 0.06)
	if state == S.DAZED:
		draw_line(Vector2(hw - 5.0, -hh + 9.0), Vector2(hw - 1.0, -hh + 13.0), eye, 1.0)
		draw_line(Vector2(hw - 5.0, -hh + 13.0), Vector2(hw - 1.0, -hh + 9.0), eye, 1.0)
	else:
		draw_rect(Rect2(hw - 4.0, -hh + 10.0, 3.0, 3.0), eye)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# dazed stars
	if state == S.DAZED:
		for j in 3:
			var a := _anim_t * 4.0 + j * TAU / 3.0
			draw_circle(Vector2(cos(a) * 16.0, -hh - 10.0 + sin(a) * 4.0), 2.0, Color(1.0, 0.95, 0.5))
	# warning "!" while scraping
	if state == S.SCRAPE and fmod(_anim_t, 0.3) < 0.18:
		draw_rect(Rect2(-1.5, -hh - 20.0, 3.0, 8.0), Color(1.0, 0.4, 0.3))
		draw_rect(Rect2(-1.5, -hh - 10.0, 3.0, 3.0), Color(1.0, 0.4, 0.3))

# ---------------------------------------------------------------- helpers

func _dust(pos: Vector2, count: int, side: float) -> void:
	if get_parent():
		var dir := Vector2(side, -1.0).normalized() if side != 0.0 else Vector2.UP
		ParticleBurstClass.spawn_at(get_parent(), pos, count, Color(0.55, 0.45, 0.35), Color(0.75, 0.68, 0.55), 30.0, 110.0, 0.4, 2, 300.0, dir, 70.0)

func _shake(amount: float) -> void:
	var p := _player()
	if p and p.has_method("trigger_screen_shake"):
		p.trigger_screen_shake(amount, 0.25)

func _play(sfx: String, variance: float = 0.0, pitch: float = 1.0) -> void:
	var am = get_node_or_null("/root/AudioManager")
	if am == null:
		return
	if pitch != 1.0 and am.has_method("play_sfx_pitch"):
		am.play_sfx_pitch(sfx, pitch, 0.0)
	elif am.has_method("play_sfx"):
		am.play_sfx(sfx, variance)

func _feedback(text: String, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	l.add_theme_constant_override("outline_size", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(220, 12)
	l.top_level = true
	l.global_position = global_position + Vector2(-110, -body_size.y - 18.0)
	l.z_index = 20
	add_child(l)
	var tw = l.create_tween()
	tw.tween_property(l, "global_position:y", l.global_position.y - 16.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.tween_callback(l.queue_free)
