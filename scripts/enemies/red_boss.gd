class_name RedBoss
extends StoryBoss

## The red dragon. In his hall (air = false) he hangs over the floor: a breath that sweeps the floor,
## a low flight from wall to wall, a fall with all his weight (then he lies stunned), a rain of embers.
## In the sky (air = true) it's a duel of two dragons: fans and rings of embers, a straight beam, a ram.

enum S { WAIT, HOVER, WARN_BREATH, BREATH, WARN_SWOOP, SWOOP, WARN_SLAM, SLAM, STUCK, RAIN, FAN, WARN_BEAM, BEAM, WARN_RAM, RAM, RING }

const SIZE := Vector2(104, 62)
var state: S = S.WAIT
var air := false
var arena_top := 0.0
var _hit := false
var _last := -1
var _shots := 0
var _shot_t := 0.0
var _jet: FireJet
var _sweep := 0.0
var _side := 1.0

func _ready() -> void:
	boss_name = "Red Dragon"
	max_health = 190 if air else 130
	current_health = max_health
	setup_body("res://assets/sprites/objects", Vector2i(200, 200), {"dragon": {"frames": 8, "fps": 11.0, "loop": true}, "dragon_fire": {"frames": 8, "fps": 11.0, "loop": true}}, SIZE)
	sprite.position = Vector2.ZERO
	collision_mask = 0
	z_index = 3
	_jet = FireJet.new()
	get_parent().add_child.call_deferred(_jet)
	play("dragon")

func _exit_tree() -> void:
	if is_instance_valid(_jet):
		_jet.queue_free()

func begin() -> void:
	show_bar()
	_go(S.HOVER, 1.4)

func stop() -> void:
	state = S.WAIT
	velocity = Vector2.ZERO
	_jet.power = 0.0

func _go(s: S, t: float) -> void:
	state = s
	_t = t / _speed
	_hit = false
	var a := "dragon_fire" if s in [S.WARN_BREATH, S.BREATH, S.FAN, S.WARN_BEAM, S.BEAM, S.RING, S.RAIN] else "dragon"
	if sprite.animation != StringName(a):
		sprite.play(a)

func _angry() -> bool:
	return current_health < max_health * 0.5

func mouth() -> Vector2:
	return global_position + Vector2(facing * 72.0, -26.0)

func _physics_process(delta: float) -> void:
	if state == S.WAIT or is_dead:
		_update_look(delta)
		return
	_t -= delta
	var p := hero()
	if p == null:
		return
	var to := p.global_position - global_position
	sprite.modulate = Color.WHITE
	sprite.rotation = 0.0
	if state != S.BREATH and state != S.BEAM:
		_jet.power = move_toward(_jet.power, 0.0, delta * 5.0)
	if air:
		_sky(delta, p, to)
	else:
		_hall(delta, p, to)
	position += velocity * delta
	position.x = clampf(position.x, arena_left + 40.0, arena_right - 40.0)
	position.y = clampf(position.y, arena_top + 40.0, floor_y - 30.0)
	_update_look(delta)

func _to(want: Vector2, speed: float, delta: float) -> void:
	velocity = velocity.move_toward((want - global_position).limit_length(30.0) / 30.0 * speed, 1100.0 * delta)

func _glow() -> void:
	if int(_t * 16.0) % 2 == 0:
		sprite.modulate = Color(2.2, 1.4, 0.9)

# ------------------------------------------------------------------ in the hall

func _hall(delta: float, p: Player, to: Vector2) -> void:
	match state:
		S.HOVER:
			facing = signf(to.x) if to.x != 0.0 else facing
			_to(Vector2(p.global_position.x - facing * 170.0, floor_y - 150.0 + sin(Time.get_ticks_msec() * 0.003) * 10.0), 210.0, delta)
			if _t <= 0.0:
				_choose(4)
		S.WARN_BREATH:
			_to(Vector2(arena_left + 60.0 if _side < 0.0 else arena_right - 60.0, floor_y - 140.0), 380.0, delta)
			facing = -_side
			if _t < 0.7:
				_glow()
			if _t <= 0.0:
				_sweep = 0.0
				_go(S.BREATH, 2.1)
				AudioManager.play_sfx("fox_dash")
		S.BREATH:
			velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
			_sweep += delta / 2.0 * _speed
			var x := global_position.x + facing * lerpf(90.0, absf((arena_right if facing > 0.0 else arena_left) - global_position.x), _sweep)
			_jet.position = mouth()
			_jet.target = Vector2(x, floor_y)
			_jet.power = move_toward(_jet.power, 1.0, delta * 6.0)
			if Engine.get_physics_frames() % 4 == 0:
				ParticleBurst.spawn_at(get_parent(), Vector2(x, floor_y), 4, Color(1.0, 0.5, 0.15), Color(1.0, 0.92, 0.5), 50.0, 170.0, 0.5, 3, 240.0, Vector2.UP, 150.0)
			if _jet.power > 0.7 and absf(p.global_position.x - x) < 30.0 and p.global_position.y > floor_y - 74.0 and not p.is_dashing:
				p.take_enemy_hit(1, Vector2(x - facing * 20.0, floor_y), boss_name, null)
			if _t <= 0.0:
				_go(S.HOVER, 1.0)
		S.WARN_SWOOP:
			_to(Vector2(arena_left + 50.0 if _side < 0.0 else arena_right - 50.0, floor_y - 42.0), 460.0, delta)
			facing = -_side
			if _t < 0.6:
				_glow()
			if _t <= 0.0:
				_go(S.SWOOP, 2.2)
				AudioManager.play_sfx("bird_dive")
		S.SWOOP:
			velocity = Vector2(facing * (620.0 if _angry() else 520.0), 0)
			if not _hit:
				_hit = hit_box(Vector2(facing * 10.0, 6), Vector2(120, 40), 1)
			if (facing > 0.0 and position.x > arena_right - 60.0) or (facing < 0.0 and position.x < arena_left + 60.0) or _t <= 0.0:
				_go(S.HOVER, 0.9)
		S.WARN_SLAM:
			_to(Vector2(p.global_position.x, floor_y - 230.0), 420.0, delta)
			if _t < 0.45:
				_glow()
				velocity.x *= 0.7
			if _t <= 0.0:
				_go(S.SLAM, 2.0)
		S.SLAM:
			velocity = Vector2(0, minf(velocity.y + 3200.0 * delta, 900.0)) if velocity.y > 0.0 else Vector2(0, 200)
			if position.y >= floor_y - 32.0:
				hit_box(Vector2(0, 0), Vector2(150, 70), 2)
				AudioManager.play_sfx("wall_break")
				AudioManager.play_sfx("bear_smash")
				p.trigger_screen_shake(11.0, 0.5)
				ShockRing.spawn(get_parent(), Vector2(position.x, floor_y), Color(1.0, 0.7, 0.4), 150.0, 0.45, 4.0)
				ParticleBurst.spawn_at(get_parent(), Vector2(position.x, floor_y), 40, Color("ffd84a"), Color("ff9a3c"), 80.0, 280.0, 0.9, 4, 400.0, Vector2.UP, 110.0)
				velocity = Vector2.ZERO
				if p.is_on_floor() and absf(p.global_position.x - position.x) < 130.0:
					p.take_enemy_hit(1, global_position, boss_name, null)
				_go(S.STUCK, 2.6 if not _angry() else 2.1)
		S.STUCK:
			velocity = Vector2.ZERO
			sprite.rotation = sin(_t * 9.0) * 0.03
			sprite.speed_scale = 0.35
			if _t <= 0.0:
				sprite.speed_scale = 1.0
				AudioManager.play_sfx("yeti_roar")
				_go(S.HOVER, 0.9)
		S.RAIN:
			_to(Vector2((arena_left + arena_right) * 0.5, floor_y - 220.0), 320.0, delta)
			_shot_t -= delta
			if _shot_t <= 0.0:
				_shot_t = 0.16
				var x := p.global_position.x + randf_range(-60, 60) if randf() < 0.4 else randf_range(arena_left + 20.0, arena_right - 20.0)
				_ember(Vector2(x, floor_y - 330.0), Vector2(randf_range(-20, 20), 230.0))
			if _t <= 0.0:
				_go(S.HOVER, 0.9)

func _choose(n: int) -> void:
	var k := randi() % n
	if k == _last:
		k = (k + 1) % n
	_last = k
	_side = -1.0 if hero().global_position.x > (arena_left + arena_right) * 0.5 else 1.0
	if air:
		match k:
			0:
				_shots = 4 if _angry() else 3
				_shot_t = 0.5
				_go(S.FAN, 6.0)
			1: _go(S.WARN_BEAM, 1.1)
			2: _go(S.WARN_RAM, 0.85)
			3:
				_shots = 3 if _angry() else 2
				_shot_t = 0.6
				_go(S.RING, 6.0)
		return
	match k:
		0: _go(S.WARN_BREATH, 1.4)
		1: _go(S.WARN_SWOOP, 1.3)
		2: _go(S.WARN_SLAM, 1.25)
		3: _go(S.RAIN, 3.0)

func _ember(at: Vector2, v: Vector2) -> void:
	var e := Ember.new()
	e.position = at
	e.speed = v
	e.floor_y = floor_y
	get_parent().add_child(e)

# ------------------------------------------------------------------ in the sky

func _sky(delta: float, p: Player, to: Vector2) -> void:
	match state:
		S.HOVER:
			facing = signf(to.x) if to.x != 0.0 else facing
			_to(p.global_position + Vector2(-facing * 270.0, sin(Time.get_ticks_msec() * 0.0021) * 70.0), 270.0, delta)
			if _t <= 0.0:
				_choose(4)
		S.FAN, S.RING:
			facing = signf(to.x) if to.x != 0.0 else facing
			_to(p.global_position + Vector2(-facing * 290.0, 0), 150.0, delta)
			_shot_t -= delta
			if _shot_t < 0.25:
				_glow()
			if _shot_t <= 0.0:
				_shot_t = 0.75 if state == S.FAN else 1.05
				_shots -= 1
				AudioManager.play_sfx("fox_dash", 0.1)
				if state == S.FAN:
					for i in 5:
						_ember(mouth(), (p.global_position - mouth()).normalized().rotated((i - 2) * 0.2) * 300.0)
				else:
					var turn := randf() * TAU
					for i in 14:
						_ember(global_position, Vector2.from_angle(turn + i * TAU / 14.0) * 210.0)
			if _shots <= 0:
				_go(S.HOVER, 1.0)
		S.WARN_BEAM:
			facing = signf(to.x) if absf(to.x) > 40.0 else facing
			_to(Vector2(p.global_position.x - facing * 300.0, p.global_position.y + 26.0), 330.0 if _t > 0.45 else 0.0, delta)
			_glow()
			if _t <= 0.0:
				_go(S.BEAM, 1.0)
				AudioManager.play_sfx("yeti_roar")
		S.BEAM:
			velocity = velocity.move_toward(Vector2.ZERO, 1500.0 * delta)
			_jet.position = mouth()
			_jet.target = mouth() + Vector2(facing * 620.0, 0)
			_jet.power = move_toward(_jet.power, 1.0, delta * 7.0)
			var ahead := (p.global_position.x - mouth().x) * facing
			if _jet.power > 0.6 and ahead > -10.0 and ahead < 620.0 and absf(p.global_position.y - mouth().y) < 44.0 and not p.is_dashing:
				p.take_enemy_hit(1, mouth(), boss_name, null)
			if _t <= 0.0:
				_go(S.HOVER, 1.0)
		S.WARN_RAM:
			facing = signf(to.x) if to.x != 0.0 else facing
			velocity = velocity.move_toward(Vector2(-facing * 70.0, 0), 900.0 * delta)
			_glow()
			if _t <= 0.0:
				velocity = to.normalized() * (720.0 if _angry() else 620.0)
				_go(S.RAM, 0.95)
				AudioManager.play_sfx("bird_dive")
		S.RAM:
			if not _hit:
				_hit = hit_box(Vector2(facing * 14.0, 0), Vector2(120, 60), 1)
			if _t <= 0.0:
				_go(S.HOVER, 1.3)

func take_damage(amount: int, source: String) -> void:
	# lying on the floor he can be hurt more
	super.take_damage(ceili(amount * 1.5) if state == S.STUCK else amount, source)


## A burning piece: flies straight, dies on the floor
class Ember extends Node2D:
	var speed := Vector2.ZERO
	var floor_y := 9999.0
	var _life := 3.4
	var _t := randf() * 5.0

	func _ready() -> void:
		z_index = 6
		add_to_group("boss_projectiles")
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m

	func _physics_process(delta: float) -> void:
		_t += delta
		_life -= delta
		position += speed * delta
		queue_redraw()
		var p := get_tree().get_first_node_in_group("player") as Player
		if p and p.current_form and not p.is_dashing:
			var half: Vector2 = p.current_form.collider_size * 0.4 + Vector2(5, 5)
			var d := (p.global_position - global_position).abs()
			if d.x < half.x and d.y < half.y:
				p.take_enemy_hit(1, global_position - speed.normalized() * 20.0, "Ember")
				_life = 0.0
		if _life <= 0.0 or position.y > floor_y:
			ParticleBurst.spawn_at(get_parent(), position, 6, Color("ff9a3c"), Color("ffe08a"), 30.0, 100.0, 0.35, 3, 200.0)
			queue_free()

	func _draw() -> void:
		var back := -speed.normalized()
		for i in 5:
			var s := 12.0 - i * 2.0
			draw_rect(Rect2((back * i * 6.0 + Vector2(0, sin(_t * 18.0 + i) * i * 0.7)).snapped(Vector2(2, 2)) - Vector2(s, s) * 0.5, Vector2(s, s)), [Color("fff2b0"), Color("ffd05a"), Color("ff9a3c"), Color("e8542c"), Color("8a2a24")][i])
