class_name BurrowerBoss
extends CharacterBody2D

## Boss of the Crystal Caves: the GREAT BURROWER, a giant cave worm.
## It swims through the rock and BURSTS out under the hero. Its hide is too hard to hurt.
## The trick: stand on one of the glowing STONE SLABS. When it bursts up under a slab it
## smashes its head on the stone and gets STUCK -> now everything hurts it (the Mole's bite double).
## Other attacks: SPIT a volley of rocks from the arena edge; when enraged, every dive shakes
## stalactites loose from the ceiling.

const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")
const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

signal health_changed(hp: int, max_hp: int)
signal defeated_boss()

@export var max_health: int = 24
@export var arena_left: float = 5280.0
@export var arena_right: float = 6080.0
## y of the arena floor surface
@export var floor_y: float = 200.0
@export var ceiling_y: float = -100.0
## x centres of the stone slabs that stun the worm
@export var slabs: PackedFloat32Array = PackedFloat32Array([5480.0, 5880.0])
@export var slab_width: float = 64.0
@export var contact_damage: int = 2
@export var stuck_time: float = 3.4
@export var hits_per_stuck: int = 5
@export var chase_speed: float = 160.0

enum S { IDLE, UNDER, WARN, BREACH, STUCK, SPIT_RISE, SPIT, SPIT_SINK, DEAD }

const GRAV := 1150.0
const HEAD_R := 18.0
const SEGMENTS := 26
const SEG_GAP := 4
## spacing between body segments along the path the head took (pixels)
const SEG_SPACING := 10.0
const TRAIL_MAX := 200

var state: int = S.IDLE
var current_health: int = 24
var is_dead: bool = false
var _t: float = 0.0
var _enraged: bool = false
var _cycle: int = 0
var _hits: int = 0
var _spits_left: int = 0
var _trail: Array[Vector2] = []   # past head positions (newest first) -> body segments
var _segs: Array[Vector2] = []    # body segment centres, evenly spaced along the trail
var _target_x: float = 0.0
var _slab_cd: PackedFloat32Array = PackedFloat32Array()
var _dust_t: float = 0.0
var _anim_t: float = 0.0
var _hurt_flash: float = 0.0
var _facing: float = -1.0
var _start_pos: Vector2
var _light: PointLight2D = null
var _tex_head: Texture2D = null
var _tex_head_stuck: Texture2D = null
var _tex_seg: Texture2D = null

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	if GameState.hard_mode:
		max_health = int(max_health * 1.3)
		contact_damage += 1
		stuck_time *= 0.8
	# New Game+: tougher every cycle
	max_health = int(round(max_health * GameState.boss_hp_mult()))
	contact_damage += GameState.boss_dmg_bonus()
	current_health = max_health
	_start_pos = global_position
	_slab_cd.resize(slabs.size())
	z_index = 2
	if collision_shape:
		collision_shape.shape = collision_shape.shape.duplicate()
	var rect = get_node_or_null("ColorRect")
	if rect:
		rect.visible = false
	_pose_surfaced(_start_pos.x)

## Head peeking out of the floor at x (used for the intro and the spit attack)
func _pose_surfaced(x: float) -> void:
	global_position = Vector2(x, floor_y - 30.0)
	_trail.clear()
	for i in 60:
		_trail.append(Vector2(x, floor_y - 30.0 + i * 3.0))

func activate() -> void:
	if state == S.IDLE and not is_dead:
		_play("yeti_roar", 0.0, 0.7)
		_shake(6.0)
		_feedback(tr("SKREEEE!"), Color(1.0, 0.8, 0.5))
		_dive()

func reset_fight() -> void:
	if is_dead:
		return
	current_health = max_health
	_enraged = false
	_cycle = 0
	_hits = 0
	state = S.IDLE
	velocity = Vector2.ZERO
	_pose_surfaced(_start_pos.x)
	_set_hittable(false)
	health_changed.emit(current_health, max_health)
	_clear_projectiles()

func _clear_projectiles() -> void:
	for n in get_tree().get_nodes_in_group("boss_projectiles"):
		n.queue_free()

func _player() -> Node2D:
	var ps = get_tree().get_nodes_in_group("player")
	return ps[0] if not ps.is_empty() and is_instance_valid(ps[0]) else null

func _set_hittable(on: bool) -> void:
	if collision_shape:
		collision_shape.set_deferred("disabled", not on)

func _pace() -> float:
	return 0.7 if _enraged else 1.0

# ---------------------------------------------------------------- state machine

func _dive() -> void:
	_set_hittable(false)
	state = S.UNDER
	_t = 2.4 * _pace()
	global_position.y = floor_y + 40.0
	_cycle += 1

func _physics_process(delta: float) -> void:
	_anim_t += delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	for i in _slab_cd.size():
		_slab_cd[i] = maxf(0.0, _slab_cd[i] - delta)
	if is_dead:
		queue_redraw()
		return
	var p := _player()
	_t -= delta
	match state:
		S.IDLE:
			global_position.y = floor_y - 30.0 + sin(_anim_t * 2.0) * 3.0
		S.UNDER:
			# A dust trail races along under the floor towards the hero
			var tx: float = p.global_position.x if p else global_position.x
			tx = clampf(tx, arena_left + 30.0, arena_right - 30.0)
			var spd: float = chase_speed * (1.35 if _enraged else 1.0)
			global_position.x = move_toward(global_position.x, tx, spd * delta)
			_dust_t -= delta
			if _dust_t <= 0.0:
				_dust_t = 0.12
				_dust(global_position.x, 3)
			var arrived := absf(global_position.x - tx) < 6.0 and _t < 2.4 * _pace() - 0.5
			if _t <= 0.0 or arrived:
				if _cycle % 3 == 0:
					_start_spit()
				else:
					state = S.WARN
					_t = 0.75 * _pace()
					_target_x = global_position.x
					_play("worm_rumble", 0.05)
					_shake(2.0)
		S.WARN:
			_dust_t -= delta
			if _dust_t <= 0.0:
				_dust_t = 0.06
				_dust(_target_x + randf_range(-14, 14), 2)
			if _t <= 0.0:
				_breach()
		S.BREACH:
			velocity.y += GRAV * delta
			global_position += velocity * delta
			if global_position.x < arena_left + 20.0 or global_position.x > arena_right - 20.0:
				velocity.x = -velocity.x
				global_position.x = clampf(global_position.x, arena_left + 20.0, arena_right - 20.0)
			if velocity.y > 0.0 and global_position.y > floor_y + 20.0:
				_dust(global_position.x, 10)
				_play("worm_burst", 0.1, 0.8)
				_shake(3.0)
				if _enraged:
					_drop_stalactites(3)
				_dive()
		S.STUCK:
			global_position.y = floor_y - 26.0 + sin(_anim_t * 18.0) * 1.0
			if _t <= 0.0:
				_free_from_slab()
		S.SPIT_RISE:
			global_position.y = move_toward(global_position.y, floor_y - 46.0, 220.0 * delta)
			if _t <= 0.0:
				state = S.SPIT
				_spits_left = 4 if _enraged else 3
				_t = 0.3
		S.SPIT:
			if p:
				_facing = signf(p.global_position.x - global_position.x)
			if _t <= 0.0:
				if _spits_left > 0:
					_spits_left -= 1
					_spit_rock(p)
					_t = 0.45 if _enraged else 0.6
				else:
					state = S.SPIT_SINK
					_t = 0.5
		S.SPIT_SINK:
			global_position.y = move_toward(global_position.y, floor_y + 40.0, 200.0 * delta)
			if _t <= 0.0:
				_dive()
	# body follows the head
	_trail.push_front(global_position)
	if _trail.size() > TRAIL_MAX:
		_trail.resize(TRAIL_MAX)
	_segs = _compute_segments()
	if _light:
		_light.visible = global_position.y < floor_y + 4.0
	if p and state in [S.BREACH, S.SPIT, S.SPIT_RISE]:
		_check_contact(p)
	queue_redraw()

## Walk back along the head's path and drop a segment every SEG_SPACING pixels,
## so the body stays one connected worm however fast it moves.
func _compute_segments() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if _trail.is_empty():
		return out
	var need := SEG_SPACING
	var prev: Vector2 = _trail[0]
	for i in range(1, _trail.size()):
		var cur: Vector2 = _trail[i]
		var d := prev.distance_to(cur)
		while d >= need and out.size() < SEGMENTS:
			prev = prev.move_toward(cur, need)
			out.append(prev)
			d -= need
			need = SEG_SPACING
		need -= d
		prev = cur
		if out.size() >= SEGMENTS:
			break
	# not enough path yet (just surfaced): trail straight down into the ground
	while out.size() < SEGMENTS:
		var last: Vector2 = out.back() if not out.is_empty() else _trail[0]
		out.append(last + Vector2(0, SEG_SPACING))
	return out

func _breach() -> void:
	var slab := _slab_at(_target_x)
	global_position = Vector2(_target_x, floor_y + 10.0)
	_play("worm_burst", 0.05)
	_shake(5.0)
	_dust(_target_x, 14)
	if slab != -1:
		# Bursts up right into the stone: CLANG, stuck!
		_slab_cd[slab] = 5.0
		state = S.STUCK
		_t = stuck_time * (0.85 if _enraged else 1.0)
		_hits = 0
		global_position = Vector2(slabs[slab], floor_y - 26.0)
		# body goes straight down into the ground under the stuck head
		_trail.clear()
		for k in 60:
			_trail.append(global_position + Vector2(0, k * 3.0))
		_segs = _compute_segments()
		_set_hittable(true)
		_play("worm_clang", 0.0)
		_feedback(tr("CLANG! It's stuck - attack!"), Color(1.0, 0.9, 0.4))
		if get_parent():
			ParticleBurstClass.spawn_at(get_parent(), Vector2(slabs[slab], floor_y), 14, Color(0.75, 0.7, 0.85), Color(1, 1, 0.8), 60.0, 200.0, 0.5, 3, 300.0)
		# push the hero off the slab a little so it isn't standing in the worm
		var p := _player()
		if p and absf(p.global_position.x - slabs[slab]) < 30.0 and "velocity" in p:
			p.velocity = Vector2(signf(p.global_position.x - slabs[slab] + 0.01) * 260.0, -280.0)
		return
	state = S.BREACH
	var p2 := _player()
	_facing = signf(p2.global_position.x - _target_x) if p2 else _facing
	if _facing == 0.0:
		_facing = 1.0
	velocity = Vector2(_facing * (150.0 if _enraged else 110.0), -620.0)

func _slab_at(x: float) -> int:
	for i in slabs.size():
		if absf(x - slabs[i]) < slab_width * 0.5 + 6.0 and _slab_cd[i] <= 0.0:
			return i
	return -1

func _free_from_slab() -> void:
	_set_hittable(false)
	_play("worm_burst", 0.05, 1.2)
	_dust(global_position.x, 10)
	_dive()

func _start_spit() -> void:
	var p := _player()
	# surface at the edge far from the hero
	var px: float = p.global_position.x if p else (arena_left + arena_right) * 0.5
	var x := arena_left + 50.0 if px > (arena_left + arena_right) * 0.5 else arena_right - 50.0
	_pose_surfaced(x)
	global_position.y = floor_y + 30.0
	state = S.SPIT_RISE
	_t = 0.5
	_dust(x, 10)
	_play("worm_burst", 0.05, 1.1)

func _spit_rock(p: Node2D) -> void:
	if p == null or get_parent() == null:
		return
	var r := BurrowerRock.new()
	var from := global_position + Vector2(_facing * 12.0, -6.0)
	r.global_position = from
	var dx: float = p.global_position.x - from.x + randf_range(-30.0, 30.0)
	var t := clampf(absf(dx) / 280.0, 0.5, 1.3)
	var vy: float = (p.global_position.y - from.y - 0.5 * BurrowerRock.GRAVITY * t * t) / t
	r.velocity = Vector2(dx / t, vy)
	r.damage = 1
	get_parent().add_child(r)
	_play("seed_spit", 0.1, 0.6)

func _drop_stalactites(n: int) -> void:
	if get_parent() == null:
		return
	var p := _player()
	for i in n:
		var x: float
		if i == 0 and p:
			x = p.global_position.x
		else:
			x = randf_range(arena_left + 30.0, arena_right - 30.0)
		var s := BurrowerStalactite.new()
		s.global_position = Vector2(x, ceiling_y + 8.0)
		s.floor_y = floor_y
		s.delay = 0.7 + i * 0.25
		get_parent().add_child(s)

func _check_contact(p: Node2D) -> void:
	if not p.has_method("take_enemy_hit") or not ("current_form" in p) or p.current_form == null:
		return
	var ph: Vector2 = p.current_form.collider_size * 0.5
	var pts: Array[Vector2] = [global_position]
	pts.append_array(_segs)
	for i in pts.size():
		var c: Vector2 = pts[i]
		if c.y > floor_y + 6.0:
			continue
		var r := HEAD_R if i == 0 else _seg_radius(i)
		var d: Vector2 = (p.global_position - c).abs()
		if d.x < ph.x + r - 3.0 and d.y < ph.y + r - 3.0:
			p.take_enemy_hit(contact_damage, c, "Great Burrower", self)
			return

func take_damage(amount: int, source: String) -> void:
	if is_dead or state == S.IDLE:
		return
	if state != S.STUCK:
		_play("ui_click", 0.0, 0.5)
		_feedback(tr("Too tough! Lure it under a stone slab."), Color(0.85, 0.8, 1.0))
		return
	if source.containsn("mole"):
		amount *= 2
		_feedback(tr("Mole claws x2!"), Color(1.0, 0.7, 0.3))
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
		_shake(5.0)
		_drop_stalactites(4)
		_free_from_slab()
		return
	_hits += 1
	if _hits >= hits_per_stuck:
		_free_from_slab()

func _die() -> void:
	is_dead = true
	state = S.DEAD
	_set_hittable(false)
	_clear_projectiles()
	_play("yeti_roar", 0.0, 0.6)
	_shake(8.0)
	if get_parent():
		for k in 4:
			ParticleBurstClass.spawn_at(get_parent(), global_position + Vector2(randf_range(-20, 20), randf_range(-20, 10)), 18, Color(0.75, 0.5, 0.65), Color(1.0, 0.85, 0.5), 60.0, 200.0, 0.8, 3, 200.0)
	defeated_boss.emit()
	Engine.time_scale = 0.3
	Settings.rumble(0.8, 1.0, 0.6)
	get_tree().create_timer(0.9, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	GameState.unlock_achievement("burrower")
	var tw = create_tween()
	tw.tween_property(self, "global_position:y", floor_y + 60.0, 1.4).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 1.4)
	tw.tween_callback(queue_free)

# ---------------------------------------------------------------- drawing

func _seg_radius(i: int) -> float:
	return lerpf(HEAD_R - 3.0, 8.0, float(i) / float(SEGMENTS))

func _draw() -> void:
	# stone slabs (drawn here so the level needs no extra nodes)
	for i in slabs.size():
		var sx := to_local(Vector2(slabs[i] - slab_width * 0.5, floor_y - 3.0))
		var ready_glow := 0.5 + 0.5 * sin(_anim_t * 3.0) if _slab_cd[i] <= 0.0 else 0.0
		draw_rect(Rect2(sx, Vector2(slab_width, 6)), Color(0.42, 0.4, 0.5))
		draw_rect(Rect2(sx, Vector2(slab_width, 2)), Color(0.7, 0.68, 0.82))
		draw_rect(Rect2(sx + Vector2(0, -2), Vector2(slab_width, 2)), Color(1.0, 0.85, 0.45, 0.25 + 0.35 * ready_glow))
		if _slab_cd[i] > 0.0:
			var c := sx + Vector2(slab_width * 0.5, 2)
			draw_line(c + Vector2(-10, 0), c + Vector2(-2, 3), Color(0.15, 0.12, 0.2), 1.0)
			draw_line(c + Vector2(-2, 3), c + Vector2(8, 0), Color(0.15, 0.12, 0.2), 1.0)
	if state == S.WARN:
		# cracks + glow where it's about to burst out
		var w := to_local(Vector2(_target_x, floor_y))
		var k := 1.0 - clampf(_t / (0.75 * _pace()), 0.0, 1.0)
		draw_rect(Rect2(w + Vector2(-18, -2), Vector2(36, 3)), Color(1.0, 0.55, 0.2, 0.35 + 0.5 * k))
		for j in 4:
			var a := float(j) * 0.9 + 0.3
			draw_line(w, w + Vector2(cos(a) * 16.0 * (0.5 + k), -absf(sin(a)) * 5.0), Color(0.1, 0.07, 0.1), 1.0)
	if is_dead and modulate.a <= 0.01:
		return
	var body_col := Color(0.55, 0.36, 0.45)
	var ring_col := Color(0.4, 0.24, 0.33)
	var belly := Color(0.82, 0.62, 0.55)
	if _enraged:
		body_col = Color(0.65, 0.3, 0.35)
	if _hurt_flash > 0.0:
		body_col = Color(1.6, 1.3, 1.2)
	# body: back to front
	for s in range(_segs.size(), 0, -1):
		var c: Vector2 = _segs[s - 1]
		if c.y > floor_y - 2.0:
			continue
		var r := _seg_radius(s)
		var lp := to_local(c)
		if _tex_seg:
			var sz := Vector2.ONE * r * 2.0 * 24.0 / 21.0
			draw_texture_rect(_tex_seg, Rect2(lp - sz * 0.5, sz), false, _tint())
			continue
		draw_circle(lp, r, body_col)
		draw_circle(lp + Vector2(0, r * 0.35), r * 0.55, belly.darkened(0.15))
		draw_arc(lp, r, 0.0, TAU, 12, ring_col, 1.0)
	if global_position.y > floor_y + 6.0:
		return
	# head
	var h := Vector2.ZERO
	var dir := Vector2.UP
	if _trail.size() > 3:
		var dv: Vector2 = _trail[0] - _trail[3]
		if dv.length() > 1.0:
			dir = dv.normalized()
	if state in [S.STUCK, S.SPIT, S.SPIT_RISE, S.IDLE]:
		dir = Vector2(_facing * 0.35, -1.0).normalized()
	var side := Vector2(-dir.y, dir.x)
	var htex := _tex_head_stuck if state == S.STUCK else _tex_head
	if htex:
		# 2-frame sheet (mandibles closed / open), drawn rotated along the travel direction
		var fr := 1 if fmod(_anim_t, 0.5 if state == S.SPIT else 0.8) < (0.25 if state == S.SPIT else 0.4) else 0
		var hs := HEAD_R * 2.0 * 40.0 / 30.0
		draw_set_transform(h, dir.angle() + PI * 0.5, Vector2.ONE)
		draw_texture_rect_region(htex, Rect2(Vector2(-hs, -hs) * 0.5 + Vector2(0, -2), Vector2(hs, hs)), Rect2(fr * 40, 0, 40, 40), _tint())
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if state == S.STUCK:
			for j in 3:
				var a2 := _anim_t * 4.0 + j * TAU / 3.0
				draw_circle(h + Vector2(cos(a2) * 16.0, -HEAD_R - 8.0 + sin(a2) * 4.0), 2.0, Color(1.0, 0.95, 0.5))
		return
	draw_circle(h, HEAD_R, body_col)
	draw_arc(h, HEAD_R, 0.0, TAU, 14, ring_col, 1.0)
	# armored brow plates
	for j in 3:
		var a := -0.9 + j * 0.9
		var pp := h + dir.rotated(a) * (HEAD_R - 3.0)
		draw_circle(pp, 4.0, Color(0.5, 0.48, 0.6))
	# mandibles
	var open := 0.3 + 0.3 * sin(_anim_t * (14.0 if state == S.SPIT else 6.0))
	for sgn: float in [-1.0, 1.0]:
		var base: Vector2 = h + dir * (HEAD_R - 2.0) + side * sgn * 6.0
		var tip: Vector2 = base + dir * 9.0 + side * sgn * (3.0 + 5.0 * open)
		draw_line(base, tip, Color(0.92, 0.85, 0.7), 3.0)
	# eyes
	var eye_col := Color(1.0, 0.35, 0.25) if _enraged else Color(1.0, 0.85, 0.3)
	if state == S.STUCK:
		eye_col = Color(0.7, 0.7, 0.8)
	for sgn: float in [-1.0, 1.0]:
		var e: Vector2 = h + dir * 4.0 + side * sgn * 7.0
		draw_circle(e, 2.5, eye_col)
		if state == S.STUCK:
			draw_line(e - Vector2(2, 2), e + Vector2(2, 2), Color(0.1, 0.1, 0.1), 1.0)
	# dazed stars
	if state == S.STUCK:
		for j in 3:
			var a := _anim_t * 4.0 + j * TAU / 3.0
			draw_circle(h + Vector2(cos(a) * 16.0, -HEAD_R - 8.0 + sin(a) * 4.0), 2.0, Color(1.0, 0.95, 0.5))

func _tint() -> Color:
	if _hurt_flash > 0.0:
		return Color(2.0, 1.6, 1.5)
	if _enraged:
		return Color(1.25, 0.8, 0.8)
	return Color.WHITE

# ---------------------------------------------------------------- helpers

func _dust(x: float, count: int) -> void:
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), Vector2(x, floor_y - 1.0), count, Color(0.45, 0.38, 0.42), Color(0.7, 0.62, 0.55), 30.0, 130.0, 0.45, 2, 320.0, Vector2.UP, 70.0)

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
	l.global_position = global_position + Vector2(-110, -HEAD_R - 26.0)
	l.z_index = 20
	add_child(l)
	var tw = l.create_tween()
	tw.tween_property(l, "global_position:y", l.global_position.y - 16.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.tween_callback(l.queue_free)
