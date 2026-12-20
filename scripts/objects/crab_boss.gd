class_name CrabBoss
extends CharacterBody2D

## Boss of the Coast: SHELLJAW, the King Crab.
## On the beach its shell is too hard: it scuttles at you and SNAPS its claws (watch the raised claw).
## Then it jumps into the TIDE POOL and fires bubbles. Dive in as the FISH and swim into it:
## it gets FLIPPED onto the beach, belly up. Now anything hurts it, and the Tiger's claws double.
## Enraged at half health: faster snaps, more bubbles, shorter beach time.

const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

signal health_changed(hp: int, max_hp: int)
signal defeated_boss()

@export var max_health: int = 24
@export var arena_left: float = 6720.0
@export var arena_right: float = 7720.0
@export var floor_y: float = 260.0
@export var pool_left: float = 7060.0
@export var pool_right: float = 7340.0
@export var pool_floor_y: float = 420.0
@export var contact_damage: int = 1
@export var snap_damage: int = 2
@export var flipped_time: float = 4.5
@export var hits_per_flip: int = 4
@export var walk_speed: float = 70.0
@export var body_size: Vector2 = Vector2(48, 26)

enum S { IDLE, WALK, SNAP_WIND, SNAP, LEAP, POOL, FLIP_AIR, FLIPPED, RIGHTING, DEAD }

var state: int = S.IDLE
var current_health: int = 24
var is_dead: bool = false
var _t: float = 0.0
var _land_t: float = 0.0
var _dir: float = -1.0
var _enraged: bool = false
var _hits: int = 0
var _anim_t: float = 0.0
var _hurt_flash: float = 0.0
var _vel := Vector2.ZERO
var _leap_target := Vector2.ZERO
var _bubble_t: float = 0.0
var _start_pos: Vector2

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	if GameState.hard_mode:
		max_health = int(max_health * 1.3)
		contact_damage += 1
		flipped_time *= 0.8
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
		_play("yeti_roar", 0.0, 1.3)
		_shake(4.0)
		_feedback(tr("CLACK CLACK!"), Color(1.0, 0.7, 0.5))
		_start_land()

func reset_fight() -> void:
	if is_dead:
		return
	global_position = _start_pos
	_vel = Vector2.ZERO
	current_health = max_health
	_enraged = false
	_hits = 0
	rotation = 0.0
	state = S.IDLE
	health_changed.emit(current_health, max_health)
	for n in get_tree().get_nodes_in_group("boss_projectiles"):
		n.queue_free()

func _player() -> Node2D:
	var ps = get_tree().get_nodes_in_group("player")
	return ps[0] if not ps.is_empty() and is_instance_valid(ps[0]) else null

func _set_state(s: int, t: float = 0.0) -> void:
	state = s
	_t = t

func _stand_y() -> float:
	return floor_y - body_size.y * 0.5

func _in_pool_x(x: float) -> bool:
	return x > pool_left - 4.0 and x < pool_right + 4.0

func _start_land() -> void:
	_land_t = 4.5 if _enraged else 6.5
	_set_state(S.WALK, 0.6)

func _physics_process(delta: float) -> void:
	_anim_t += delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	if is_dead:
		queue_redraw()
		return
	var p := _player()
	_t -= delta
	match state:
		S.IDLE:
			pass
		S.WALK:
			_land_t -= delta
			if p:
				_dir = signf(p.global_position.x - global_position.x)
				if _dir == 0.0:
					_dir = 1.0
			var spd := walk_speed * (1.4 if _enraged else 1.0)
			var nx := global_position.x + _dir * spd * delta
			# never walk into the pool on foot
			if not _in_pool_x(nx + _dir * body_size.x * 0.5):
				global_position.x = nx
			global_position.x = clampf(global_position.x, arena_left + body_size.x * 0.5, arena_right - body_size.x * 0.5)
			global_position.y = _stand_y()
			if _land_t <= 0.0:
				_leap_into_pool()
			elif p and _t <= 0.0 and absf(p.global_position.x - global_position.x) < 70.0 and absf(p.global_position.y - global_position.y) < 50.0:
				_set_state(S.SNAP_WIND, 0.32 if _enraged else 0.5)
				_play("ui_click", 0.0, 0.5)
		S.SNAP_WIND:
			if _t <= 0.0:
				_set_state(S.SNAP, 0.18)
				_play("tiger_cut", 0.05, 0.7)
				_do_snap(p)
		S.SNAP:
			if _t <= 0.0:
				_set_state(S.WALK, 0.5 if _enraged else 0.8)
		S.LEAP, S.FLIP_AIR:
			_vel.y += 1200.0 * delta
			global_position += _vel * delta
			if state == S.FLIP_AIR:
				rotation = move_toward(rotation, PI, 9.0 * delta)
			if _vel.y > 0.0 and global_position.y >= _leap_target.y:
				global_position.y = _leap_target.y
				if state == S.LEAP:
					if _in_pool_x(global_position.x):
						_splash()
						_set_state(S.POOL, 11.0 if not _enraged else 9.0)
						_bubble_t = 0.8
					else:
						_shake(2.0)
						_start_land()
				else:
					rotation = PI
					_shake(4.0)
					_play("bear_smash", 0.05, 1.3)
					_hits = 0
					_set_state(S.FLIPPED, flipped_time * (0.85 if _enraged else 1.0))
					_feedback(tr("FLIPPED! Hit its soft belly!"), Color(1.0, 0.95, 0.4))
		S.POOL:
			global_position.y = pool_floor_y - body_size.y * 0.5 + sin(_anim_t * 2.0) * 2.0
			if p:
				var tx := clampf(p.global_position.x, pool_left + 30.0, pool_right - 30.0)
				global_position.x = move_toward(global_position.x, tx, 40.0 * delta)
			_bubble_t -= delta
			if _bubble_t <= 0.0:
				_bubble_t = 1.0 if _enraged else 1.5
				_fire_bubbles(p)
			# the Fish swims into it -> flipped out onto the beach
			if p and "current_form" in p and p.current_form and p.current_form.form_id == "fish" and p.in_deep_water:
				var d: Vector2 = (p.global_position - global_position).abs()
				if d.x < body_size.x * 0.5 + 14.0 and d.y < body_size.y * 0.5 + 10.0:
					_flip_out(p)
			if state == S.POOL and _t <= 0.0:
				_leap_to_beach(false)
		S.FLIPPED:
			if _t <= 0.0:
				_right_itself()
		S.RIGHTING:
			rotation = move_toward(rotation, 0.0, 8.0 * delta)
			if _t <= 0.0:
				rotation = 0.0
				_start_land()
	if p and state in [S.WALK, S.SNAP_WIND, S.SNAP, S.LEAP]:
		_check_contact(p)
	queue_redraw()

func _do_snap(p: Node2D) -> void:
	if p == null or not p.has_method("take_enemy_hit"):
		return
	var reach := global_position + Vector2(_dir * (body_size.x * 0.5 + 18.0), -4.0)
	var ph: Vector2 = p.current_form.collider_size * 0.5 if ("current_form" in p and p.current_form) else Vector2(8, 12)
	var d: Vector2 = (p.global_position - reach).abs()
	if d.x < ph.x + 20.0 and d.y < ph.y + 16.0:
		p.take_enemy_hit(snap_damage, global_position, "Shelljaw", null)

func _leap_into_pool() -> void:
	_leap_target = Vector2((pool_left + pool_right) * 0.5, pool_floor_y - body_size.y * 0.5)
	_launch_to(_leap_target)
	_set_state(S.LEAP)
	_play("frog_hop", 0.0, 0.6)

func _leap_to_beach(flipped: bool) -> void:
	var p := _player()
	# land on the beach side away from the hero (or the bigger side)
	var left_mid := (arena_left + pool_left) * 0.5
	var right_mid := (pool_right + arena_right) * 0.5
	var x := right_mid
	if p:
		x = left_mid if p.global_position.x > (pool_left + pool_right) * 0.5 else right_mid
		if flipped:
			# flipped crabs land on the hero's side, close to the pool, so the opening is reachable
			x = pool_left - 70.0 if p.global_position.x < (pool_left + pool_right) * 0.5 else pool_right + 70.0
	_leap_target = Vector2(x, _stand_y())
	_launch_to(_leap_target)
	_set_state(S.FLIP_AIR if flipped else S.LEAP)
	_splash()

func _launch_to(target: Vector2) -> void:
	var flight := 0.75
	var dx := target.x - global_position.x
	var dy := target.y - global_position.y
	_vel = Vector2(dx / flight, (dy - 0.5 * 1200.0 * flight * flight) / flight)

func _flip_out(p: Node2D) -> void:
	_feedback(tr("WHOOSH!"), Color(0.6, 1.0, 1.0))
	_play("fish_swim_burst", 0.0, 0.8)
	_leap_to_beach(true)
	if "velocity" in p:
		p.velocity = Vector2(-signf(global_position.x - p.global_position.x + 0.01) * 120.0, 60.0)

func _right_itself() -> void:
	_play("yeti_roar", 0.0, 1.4)
	_shake(3.0)
	var p := _player()
	if p and absf(p.global_position.x - global_position.x) < 50.0 and "velocity" in p:
		p.velocity = Vector2(signf(p.global_position.x - global_position.x + 0.01) * 240.0, -220.0)
	_set_state(S.RIGHTING, 0.4)

func _fire_bubbles(p: Node2D) -> void:
	if get_parent() == null:
		return
	var n := 3 if _enraged else 2
	for i in n:
		var b := BurrowerRock.new()
		b.set_meta("bubble", true)
		b.global_position = global_position + Vector2(0, -body_size.y * 0.5)
		var tx: float = (p.global_position.x if p else global_position.x) + randf_range(-60.0, 60.0)
		var t := 0.9 + i * 0.15
		var dx := tx - b.global_position.x
		var dy := floor_y - 10.0 - b.global_position.y
		b.velocity = Vector2(dx / t, (dy - 0.5 * BurrowerRock.GRAVITY * t * t) / t)
		b.damage = 1
		get_parent().add_child(b)
	_play("water_splash", 0.1, 1.4)

func _splash() -> void:
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), Vector2(global_position.x, floor_y), 16, Color(0.5, 0.8, 1.0), Color.WHITE, 60.0, 220.0, 0.6, 2, 400.0, Vector2.UP, 70.0)
	_play("water_splash", 0.05)

func _check_contact(p: Node2D) -> void:
	if not p.has_method("take_enemy_hit") or not ("current_form" in p) or p.current_form == null:
		return
	var ph: Vector2 = p.current_form.collider_size * 0.5
	var eh: Vector2 = body_size * 0.5
	var d: Vector2 = (p.global_position - global_position).abs()
	if d.x < ph.x + eh.x - 4.0 and d.y < ph.y + eh.y - 4.0:
		p.take_enemy_hit(contact_damage, global_position, "Shelljaw", self)

func take_damage(amount: int, source: String) -> void:
	if is_dead or state == S.IDLE:
		return
	if state != S.FLIPPED:
		_play("ui_click", 0.0, 0.6)
		if state == S.POOL:
			_feedback(tr("Swim into it as the Fish!"), Color(0.6, 0.95, 1.0))
		else:
			_feedback(tr("CLINK! The shell is too hard."), Color(0.9, 0.85, 1.0))
		return
	if source.containsn("tiger"):
		amount *= 2
		_feedback(tr("Tiger claws x2!"), Color(1.0, 0.75, 0.3))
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
		_right_itself()
		return
	_hits += 1
	if _hits >= hits_per_flip:
		_right_itself()

func _die() -> void:
	is_dead = true
	state = S.DEAD
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	for n in get_tree().get_nodes_in_group("boss_projectiles"):
		n.queue_free()
	_play("yeti_roar", 0.0, 1.1)
	_shake(6.0)
	if get_parent():
		for k in 3:
			ParticleBurstClass.spawn_at(get_parent(), global_position + Vector2(randf_range(-20, 20), randf_range(-12, 8)), 16, Color(0.9, 0.35, 0.25), Color(1.0, 0.85, 0.6), 60.0, 200.0, 0.8, 3, 200.0)
	defeated_boss.emit()
	Engine.time_scale = 0.3
	Settings.rumble(0.7, 0.9, 0.5)
	get_tree().create_timer(0.9, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	GameState.unlock_achievement("crab")
	var tw = create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(self, "modulate:a", 0.0, 1.0)
	tw.tween_callback(queue_free)

# ---------------------------------------------------------------- drawing (procedural pixel crab)

func _draw() -> void:
	var shell := Color(0.82, 0.3, 0.22)
	var dark := Color(0.55, 0.16, 0.12)
	var belly := Color(0.95, 0.82, 0.62)
	if _enraged:
		shell = Color(0.9, 0.22, 0.28)
	if _hurt_flash > 0.0:
		shell = Color(1.7, 1.3, 1.2)
	var hw := body_size.x * 0.5
	var hh := body_size.y * 0.5
	var walk := sin(_anim_t * 16.0) * 2.0 if state == S.WALK else 0.0
	if state == S.FLIPPED:
		walk = sin(_anim_t * 22.0) * 3.0
	# legs (3 per side)
	for sgn: float in [-1.0, 1.0]:
		for i in 3:
			var bx := sgn * (hw - 6.0 - i * 6.0)
			var k := walk if (i % 2 == 0) else -walk
			var knee := Vector2(bx + sgn * 6.0, hh - 2.0 + k)
			draw_line(Vector2(bx, hh - 6.0), knee, dark, 2.0)
			draw_line(knee, knee + Vector2(sgn * 3.0, 6.0), dark, 2.0)
	# shell
	draw_rect(Rect2(-hw + 4.0, -hh + 4.0, body_size.x - 8.0, body_size.y - 8.0), shell)
	draw_rect(Rect2(-hw, -hh + 8.0, body_size.x, body_size.y - 14.0), shell)
	draw_rect(Rect2(-hw + 6.0, -hh + 4.0, body_size.x - 12.0, 3.0), shell.lightened(0.25))
	for i in 4:
		draw_rect(Rect2(-hw + 8.0 + i * 9.0, -hh + 9.0, 3.0, 3.0), dark)
	draw_rect(Rect2(-hw + 6.0, hh - 8.0, body_size.x - 12.0, 3.0), belly if state == S.FLIPPED else dark)
	# eyes on stalks
	for sgn: float in [-1.0, 1.0]:
		var e := Vector2(sgn * 7.0, -hh - 4.0)
		draw_line(Vector2(sgn * 6.0, -hh + 4.0), e, dark, 2.0)
		var ec := Color(0.05, 0.05, 0.05)
		draw_circle(e, 2.5, Color(1, 1, 0.9))
		if state == S.FLIPPED:
			draw_line(e - Vector2(2, 2), e + Vector2(2, 2), ec, 1.0)
		else:
			draw_circle(e + Vector2(_dir, 0), 1.2, ec if not _enraged else Color(0.9, 0.1, 0.1))
	# claws: the front one is raised while winding up a snap
	for sgn: float in [-1.0, 1.0]:
		var front := sgn == _dir
		var base := Vector2(sgn * (hw + 2.0), -2.0)
		var lift := 0.0
		var open := 0.25
		if front and state == S.SNAP_WIND:
			lift = -10.0
			open = 0.7
		elif front and state == S.SNAP:
			base += Vector2(sgn * 10.0, 0.0)
			open = 0.0
		var c := base + Vector2(sgn * 8.0, lift)
		draw_line(Vector2(sgn * (hw - 4.0), 0.0), c, shell, 3.0)
		draw_circle(c, 6.0, shell)
		var tip_a := c + Vector2(sgn * 8.0, -4.0 - open * 6.0)
		var tip_b := c + Vector2(sgn * 8.0, 3.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), tip_a, c + Vector2(sgn * 4.0, 0)]), shell.lightened(0.1))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, 2), tip_b, c + Vector2(sgn * 4.0, 0)]), shell.darkened(0.1))
	# warning "!" before a snap
	if state == S.SNAP_WIND:
		draw_rect(Rect2(_dir * 14.0 - 1.5, -hh - 22.0, 3.0, 8.0), Color(1.0, 0.4, 0.3))
		draw_rect(Rect2(_dir * 14.0 - 1.5, -hh - 12.0, 3.0, 3.0), Color(1.0, 0.4, 0.3))
	if state == S.FLIPPED:
		for j in 3:
			var a := _anim_t * 4.0 + j * TAU / 3.0
			# drawn in local space; the crab is upside down, so stars go "below" = above on screen
			draw_circle(Vector2(cos(a) * 16.0, hh + 10.0 + sin(a) * 4.0), 2.0, Color(1.0, 0.95, 0.5))

# ---------------------------------------------------------------- helpers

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
	l.global_position = global_position + Vector2(-110, -body_size.y - 22.0)
	l.z_index = 20
	add_child(l)
	var tw = l.create_tween()
	tw.tween_property(l, "global_position:y", l.global_position.y - 16.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.tween_callback(l.queue_free)
