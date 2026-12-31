class_name StoneGiant
extends StoryBoss

## The giant: it stands behind the arena up to its chest and fights with two fists. A fist can be
## broken. Then the giant bows, the mask opens, and for a few seconds the heart can be hit.
## Three parts; when one is over, the mask shuts at once.

signal part_changed(part: int)

enum S { RISE, IDLE, SLAM, SWEEP, CLAP, BEAM, RAIN, BOW, OPEN, SHUT, DEAD }

const HP := 110
const FIST_HP := 18
const TIP := Color("b45cff")

var part := 1
var state: S = S.RISE
var body: Sprite2D
var head: Sprite2D
var fists: Array = []
var _last: S = S.IDLE
var _arms: Array = []
var _light: Node2D
var _n := 0
var _beam := 0.0                    # x of the beam on the ground
var _beam_dir := 1.0
var _beam_on := false
var _shut_at := 0
var _head_to := Vector2.ZERO
var _time := 0.0
var _master: AnimatedSprite2D

func _ready() -> void:
	boss_name = "Stone Giant"
	max_health = HP
	current_health = HP
	var d: Dictionary = GameState.difficulty_for(self)
	max_health = ceili(max_health * float(d.get("hp", 1.0)))
	current_health = max_health
	_speed = float(d.get("speed", 1.0))
	collision_layer = 0
	collision_mask = 0
	add_to_group("boss")
	enemy_size = Vector2(84, 116)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = enemy_size
	cs.shape = r
	add_child(cs)
	sprite = AnimatedSprite2D.new()      # StoryBoss wants one, the giant is drawn in pieces
	add_child(sprite)
	body = _piece("body", 1, -8)
	for side in 2:
		var chain: Array = []
		for k in 3:
			var a := _piece("arm", 3, -7)
			a.frame = k
			chain.append(a)
		_arms.append(chain)
	head = _piece("head", 4, -6)
	_master = AnimatedSprite2D.new()
	StoryLevel.set_person(_master, "necromancer")
	_master.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_master.z_index = -7
	get_parent().add_child.call_deferred(_master)
	_master.play("cast")
	for side in 2:
		var f := Fist.new()
		f.boss = self
		f.side = -1.0 if side == 0 else 1.0
		f.position = Vector2(position.x + f.side * 330.0, floor_y + 320.0)
		get_parent().add_child.call_deferred(f)
		fists.append(f)
	_light = Node2D.new()
	_light.z_index = 4
	_light.draw.connect(_draw_light)
	get_parent().add_child.call_deferred(_light)
	body.position = Vector2(position.x, floor_y + 330.0)
	head.position = body.position + Vector2(0, -110)

func _piece(id: String, frames: int, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/enemies/giant/%s.png" % id)
	s.hframes = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = z
	get_parent().add_child.call_deferred(s)
	return s

func clear() -> void:
	for n in [body, head, _light, _master] + fists + _arms[0] + _arms[1]:
		if is_instance_valid(n):
			n.queue_free()

func rise() -> void:
	state = S.RISE
	_t = 3.0
	AudioManager.play_sfx("yeti_roar")
	hero().trigger_screen_shake(8.0, 2.4)

func _go(s: S, t: float) -> void:
	if s not in [S.IDLE, S.BOW, S.OPEN, S.SHUT]:
		_last = s
	state = s
	_t = t / (1.0 + (part - 1) * 0.12) if s == S.IDLE else t
	_n = 0

func _physics_process(delta: float) -> void:
	_time += delta
	var p := hero()
	if p == null:
		return
	_flash = maxf(0.0, _flash - delta)
	_t -= delta * (_speed if state == S.IDLE else 1.0)
	_follow(p, delta)
	match state:
		S.RISE:
			if Engine.get_physics_frames() % 5 == 0:
				ParticleBurst.spawn_at(get_parent(), Vector2(body.position.x + randf_range(-240, 240), floor_y), 5, Color("9c98ab"), Color("6a6678"), 30.0, 170.0, 0.8, 4, 260.0)
			if _t <= 0.0:
				show_bar()
				AudioManager.play_sfx("yeti_roar")
				p.trigger_screen_shake(9.0, 0.6)
				_go(S.IDLE, 1.0)
		S.IDLE:
			if _t <= 0.0:
				_choose(p)
		S.SLAM: _slam(p)
		S.SWEEP: _sweep()
		S.CLAP: _clap()
		S.BEAM: _laser(p, delta)
		S.RAIN: _rain(p)
		S.BOW:
			if _t <= 0.0:
				head.frame = 2
				collision_layer = 8
				add_to_group("enemies")
				_go(S.OPEN, 6.5)
				AudioManager.play_sfx("ice_break")
				ShockRing.spawn(get_parent(), head.position, TIP, 110.0, 0.5, 4.0)
		S.OPEN:
			if _t <= 0.0 or current_health <= _shut_at:
				_shut(p)
		S.SHUT:
			if _t <= 0.0:
				_go(S.IDLE, 0.5)
	position = head.position + Vector2(0, 14)
	_draw_arms()
	_light.queue_redraw()

## Body and head sway and turn after the hero
func _follow(p: Player, delta: float) -> void:
	if state == S.DEAD:
		return
	var mid := (arena_left + arena_right) * 0.5
	var x := clampf(p.global_position.x, mid - 170.0, mid + 170.0)
	var up := floor_y - 125.0 + sin(_time * 1.3) * 3.0
	if state == S.RISE:
		up = lerpf(floor_y - 125.0, floor_y + 330.0, clampf(_t / 2.6, 0.0, 1.0))
	body.position = Vector2(lerpf(body.position.x, lerpf(mid, x, 0.6), delta * 1.2), up)
	var shake := Vector2(randf_range(-2, 2), 0) if state in [S.RISE, S.BOW] or _flash > 0.0 else Vector2.ZERO
	if state in [S.BOW, S.OPEN]:
		_head_to = Vector2(clampf(_head_to.x, arena_left + 90.0, arena_right - 90.0), floor_y - 82.0)
	else:
		_head_to = body.position + Vector2(clampf((p.global_position.x - body.position.x) * 0.12, -26.0, 26.0), -106.0 + sin(_time * 1.3 + 0.7) * 3.0)
	head.position = head.position.lerp(_head_to, minf(1.0, delta * (4.5 if state in [S.BOW, S.OPEN] else 5.0))) + shake
	head.z_index = -2 if state in [S.BOW, S.OPEN] else -6
	if state == S.OPEN:
		head.frame = 3 if _flash > 0.0 else 2
	_master.position = body.position + Vector2(176, -126)
	_master.flip_h = p.global_position.x < _master.position.x

func _draw_arms() -> void:
	for side in 2:
		var f: Fist = fists[side]
		var from := body.position + Vector2(f.side * 190.0, -30.0)
		var to := f.position + Vector2(0, -58)
		var bend := (from + to) * 0.5 + Vector2(f.side * 60.0, 26.0)
		for k in 3:
			var q := (k + 0.7) / 3.4
			var s: Sprite2D = _arms[side][k]
			s.position = from.lerp(bend, q).lerp(bend.lerp(to, q), q)
			s.rotation = sin(_time + k) * 0.1
			if state == S.DEAD:
				continue
			s.z_index = -1 if k == 2 and f.position.y > floor_y - 170.0 and state != S.RISE else -7

func _choose(p: Player) -> void:
	var list: Array = [S.SLAM, S.SLAM, S.SWEEP]
	if part >= 2:
		list.append_array([S.CLAP, S.BEAM])
	if part >= 3:
		list.append(S.RAIN)
	list = list.filter(func(s): return s != _last or s == S.SLAM and part == 1)
	var s: S = list[randi() % list.size()]
	_go(s, 0.0)
	match s:
		S.SLAM:
			var near := _near(p.global_position.x)
			near.slam(0.0)
			if part >= 2:
				_other(near).slam(0.75)
		S.SWEEP:
			(fists[randi() % 2] as Fist).sweep()
		S.CLAP:
			for f in fists:
				f.clap(clampf(p.global_position.x, arena_left + 150.0, arena_right - 150.0))
		S.BEAM:
			_beam_dir = 1.0 if p.global_position.x > (arena_left + arena_right) * 0.5 else -1.0
			_beam = arena_left + 10.0 if _beam_dir > 0.0 else arena_right - 10.0
			_t = 0.95
			_beam_on = false
			AudioManager.play_sfx("shadow_shift")
		S.RAIN:
			_t = 0.5
			AudioManager.play_sfx("yeti_roar")
			p.trigger_screen_shake(8.0, 0.7)

func _near(x: float) -> Fist:
	return fists[0] if x < (arena_left + arena_right) * 0.5 else fists[1]

func _other(f: Fist) -> Fist:
	return fists[1] if f == fists[0] else fists[0]

func _rest() -> bool:
	return fists.all(func(f): return f.idle())

func _slam(_p: Player) -> void:
	if _rest():
		_go(S.IDLE, 1.1)

func _sweep() -> void:
	if _rest():
		_go(S.IDLE, 0.9)

func _clap() -> void:
	if _rest():
		_go(S.IDLE, 1.0)

func _laser(p: Player, delta: float) -> void:
	if not _beam_on:
		if _t <= 0.0:
			_beam_on = true
			AudioManager.play_sfx("worm_clang", 0.1)
			p.trigger_screen_shake(4.0, 1.6)
		return
	_beam += _beam_dir * (300.0 + 40.0 * part) * delta
	if Engine.get_physics_frames() % 3 == 0:
		ParticleBurst.spawn_at(get_parent(), Vector2(_beam, floor_y), 5, TIP, Color("f6e2ff"), 40.0, 170.0, 0.5, 3, 200.0, Vector2.UP, 80.0)
	var foot: float = p.global_position.y + p.current_form.collider_size.y * 0.5
	if absf(p.global_position.x - _beam) < 17.0 and foot > floor_y - 26.0 and not p.is_dashing:
		p.take_enemy_hit(1, Vector2(_beam, floor_y), "Stone Giant", null)
	if _beam < arena_left or _beam > arena_right:
		_beam_on = false
		_go(S.IDLE, 0.8)

func _rain(p: Player) -> void:
	if _t > 0.0:
		return
	if _n >= 9:
		_go(S.IDLE, 1.5)
		return
	_n += 1
	_t = 0.16
	var c := Crystal.new()
	c.floor_y = floor_y
	c.position = Vector2(p.global_position.x if _n % 3 == 0 else randf_range(arena_left + 30.0, arena_right - 30.0), floor_y)
	get_parent().add_child(c)

# ------------------------------------------------------------------ the heart

func fist_broken(f: Fist) -> void:
	if state in [S.BOW, S.OPEN, S.DEAD]:
		return
	_beam_on = false
	_other(f).go_home()
	_head_to = Vector2(f.position.x + (138.0 if f.position.x < (arena_left + arena_right) * 0.5 else -138.0), 0.0)
	_shut_at = int(max_health * (3 - part) / 3.0)
	head.frame = 1
	AudioManager.play_sfx("yeti_roar")
	hero().trigger_screen_shake(9.0, 0.5)
	_go(S.BOW, 0.9)

func _shut(p: Player) -> void:
	collision_layer = 0
	remove_from_group("enemies")
	head.frame = 0
	for f in fists:
		f.mend()
	if current_health <= _shut_at and part < 3:
		part += 1
		p.heal_fraction(0.3)
		part_changed.emit(part)
	AudioManager.play_sfx("yeti_roar")
	p.trigger_screen_shake(11.0, 0.6)
	ShockRing.spawn(get_parent(), head.position, TIP, 260.0, 0.6, 6.0)
	if absf(p.global_position.x - head.position.x) < 190.0:
		p.launch(Vector2(signf(p.global_position.x - head.position.x + 0.1) * 330.0, -260.0))
	_go(S.SHUT, 1.0)

func take_damage(amount: int, source: String) -> void:
	if state != S.OPEN or is_dead:
		return
	amount = mini(amount, current_health - _shut_at)
	super.take_damage(amount, source)
	if is_dead:
		state = S.DEAD
		remove_from_group("enemies")

## Everything comes down: called by the level
func fall_apart() -> void:
	var p := hero()
	for n in [head] + _arms[0] + _arms[1] + fists:       # down behind the ground
		n.z_index = -8 if n != head else -7
	for i in 14:
		var at := body.position + Vector2(randf_range(-200, 200), randf_range(-140, 90))
		AudioManager.play_sfx("wall_break")
		ParticleBurst.spawn_at(get_parent(), at, 30, Color("767284"), TIP, 60.0, 280.0, 1.1, 5, 420.0)
		p.trigger_screen_shake(8.0, 0.25)
		head.position.x += 5.0 if i % 2 else -5.0
		for f in fists:
			f.position.y += i * 1.6
		await get_tree().create_timer(0.14).timeout
	ShockRing.spawn(get_parent(), head.position, Color("f6e2ff"), 420.0, 1.0, 8.0)
	AudioManager.play_sfx("bear_smash")
	head.frame = 1
	var tw := create_tween().set_parallel(true)
	for n in [body, _master] + _arms[0] + _arms[1] + fists:
		tw.tween_property(n, "position:y", floor_y + 420.0, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(head, "position:y", floor_y + 420.0, 1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	p.trigger_screen_shake(14.0, 0.9)
	AudioManager.play_sfx("wall_break")

func _draw_light() -> void:
	if state == S.BEAM:
		var k := 1.0 if _beam_on else clampf(1.0 - _t / 0.95, 0.0, 1.0)
		for sd in [-1.0, 1.0]:
			var eye := head.position + Vector2(sd * 25.0, -14.0)
			_light.draw_circle(eye, 5.0 + 5.0 * k, Color(TIP, 0.5 * k))
			_light.draw_circle(eye, 2.0 + 3.0 * k, Color("f6e2ff"))
			if _beam_on:
				var to := Vector2(_beam, floor_y)
				_light.draw_line(eye, to, Color(TIP, 0.45), 12.0)
				_light.draw_line(eye, to, TIP, 6.0)
				_light.draw_line(eye, to, Color("f6e2ff"), 2.0)
		if not _beam_on:
			for x in range(int(arena_left), int(arena_right), 16):
				_light.draw_rect(Rect2(x, floor_y - 3.0, 8, 2), Color(TIP, 0.25 + 0.5 * k))
			var at := _beam + _beam_dir * 14.0
			_light.draw_colored_polygon(PackedVector2Array([Vector2(at, floor_y - 30.0), Vector2(at + _beam_dir * 18.0, floor_y - 20.0), Vector2(at, floor_y - 10.0)]), Color(TIP, k))


## One fist of the giant
class Fist extends StaticBody2D:
	enum F { REST, HOVER, LOCK, FALL, STUCK, SIDE, SWEEP, CLAP_OUT, CLAP_IN, BROKEN }

	var boss: StoneGiant
	var side := 1.0
	var enemy_size := Vector2(112, 88)
	var is_dead := false
	var hp := StoneGiant.FIST_HP
	var _f: F = F.REST
	var _t := 0.0
	var _delay := 0.0
	var _to := Vector2.ZERO
	var _s: Sprite2D
	var _flash := 0.0
	var _hit := false
	var _v := 0.0

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 0
		z_index = 2
		add_to_group("enemies")
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = enemy_size
		cs.shape = r
		cs.position.y = -4.0
		add_child(cs)
		_s = Sprite2D.new()
		_s.texture = StoryLevel.SpriteLoaderClass.load_texture_safe("res://assets/sprites/enemies/giant/fist.png")
		_s.hframes = 3
		_s.flip_h = side < 0.0
		_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_s)

	func idle() -> bool:
		return _f == F.REST and _delay <= 0.0

	func _turn(f: F, t: float) -> void:
		_f = f
		_t = t
		_hit = false

	func slam(delay: float) -> void:
		_delay = delay
		_turn(F.HOVER, 0.9)

	func sweep() -> void:
		_turn(F.SIDE, 0.95)
		_to = Vector2(boss.arena_left - 20.0 if side < 0.0 else boss.arena_right + 20.0, boss.floor_y - 42.0)

	func clap(x: float) -> void:
		_turn(F.CLAP_OUT, 1.05)
		_to = Vector2(x + side * 300.0, boss.floor_y - 46.0)
		_v = x

	func go_home() -> void:
		_delay = 0.0
		if _f != F.BROKEN:
			_turn(F.REST, 0.0)

	func mend() -> void:
		if _f == F.BROKEN:
			ParticleBurst.spawn_at(get_parent(), position, 24, Color("9c98ab"), StoneGiant.TIP, 40.0, 160.0, 0.7, 4, 0.0)
		hp = StoneGiant.FIST_HP
		is_dead = false
		collision_layer = 8
		_turn(F.REST, 0.0)

	func take_damage(amount: int, _source: String) -> void:
		if is_dead or boss.state in [StoneGiant.S.RISE, StoneGiant.S.BOW, StoneGiant.S.OPEN, StoneGiant.S.DEAD]:
			return
		if _f == F.STUCK:
			amount = ceili(amount * 1.5)
		hp -= amount
		_flash = 0.08
		AudioManager.play_sfx("boss_hit", 0.1)
		ParticleBurst.spawn_at(get_parent(), position + Vector2(0, 10), 7, Color("9c98ab"), StoneGiant.TIP, 40.0, 150.0, 0.4, 3, 300.0)
		if hp <= 0:
			is_dead = true
			collision_layer = 0
			_turn(F.BROKEN, 0.0)
			AudioManager.play_sfx("wall_break")
			ParticleBurst.spawn_at(get_parent(), position, 50, Color("767284"), StoneGiant.TIP, 60.0, 280.0, 1.0, 5, 420.0)
			boss.hero().trigger_hitstop(0.1)
			boss.fist_broken(self)

	func _hits(size: Vector2, dmg: int) -> void:
		var p := boss.hero()
		if _hit or p == null or p.current_form == null:
			return
		var d := (p.global_position - position).abs()
		var half: Vector2 = p.current_form.collider_size * 0.5 + size * 0.5
		if d.x < half.x and d.y < half.y:
			_hit = true
			p.take_enemy_hit(dmg, position, "Stone Giant", null)
			if p.guard.just_parried():       # even this can be parried
				take_damage(9, "Parry")
				if not is_dead:
					_turn(F.STUCK, 2.2)

	func _physics_process(delta: float) -> void:
		if boss.state == StoneGiant.S.DEAD:
			return
		# in front of the hero only while it moves; behind the ground while the giant rises
		z_index = -7 if boss.state == StoneGiant.S.RISE else (-1 if _f in [F.STUCK, F.BROKEN, F.REST] else 2)
		_flash = maxf(0.0, _flash - delta)
		_s.modulate = Color(2.6, 2.6, 2.8) if _flash > 0.0 else Color.WHITE
		_s.frame = 2 if _f == F.BROKEN else (1 if hp <= StoneGiant.FIST_HP / 2 else 0)
		_s.position = Vector2.ZERO
		if _delay > 0.0:
			_delay -= delta
			_home(delta)
			return
		_t -= delta * boss._speed
		var fl := boss.floor_y
		var p := boss.hero()
		match _f:
			F.REST:
				_home(delta)
			F.HOVER:
				position = position.lerp(Vector2(clampf(p.global_position.x, boss.arena_left + 40.0, boss.arena_right - 40.0), fl - 222.0), minf(1.0, delta * 7.0))
				if _t <= 0.0:
					_turn(F.LOCK, 0.34)
					AudioManager.play_sfx("bear_push")
			F.LOCK:
				_s.position = Vector2(randf_range(-3, 3), -8.0 * (1.0 - _t / 0.34))
				if _t <= 0.0:
					_turn(F.FALL, 0.0)
					_v = 300.0
			F.FALL:
				_v += 4200.0 * delta
				position.y = minf(fl - 48.0, position.y + _v * delta)
				_hits(Vector2(104, 90), 1 if boss.part < 3 else 2)
				if position.y >= fl - 48.0:
					_land(true)
					_turn(F.STUCK, 1.5 if boss.part < 3 else 1.15)
			F.STUCK:
				if _t <= 0.0:
					_turn(F.REST, 0.0)
			F.SIDE:
				position = position.lerp(_to, minf(1.0, delta * 5.0))
				_s.position.x = randf_range(-2, 2)
				if _t <= 0.0:
					_turn(F.SWEEP, 0.0)
					AudioManager.play_sfx("bear_push")
			F.SWEEP:
				position.x -= side * (430.0 + 50.0 * boss.part) * delta
				_hits(Vector2(96, 60), 1)
				if Engine.get_physics_frames() % 4 == 0:
					ParticleBurst.spawn_at(get_parent(), Vector2(position.x + side * 44.0, fl), 4, Color("9c98ab"), Color("6a6678"), 30.0, 120.0, 0.4, 3, 200.0)
				if position.x < boss.arena_left + 40.0 and side > 0.0 or position.x > boss.arena_right - 40.0 and side < 0.0:
					_land(false)
					_turn(F.STUCK, 1.3)
			F.CLAP_OUT:
				position = position.lerp(_to, minf(1.0, delta * 5.0))
				_s.position.x = randf_range(-2, 2)
				if _t <= 0.0:
					_turn(F.CLAP_IN, 0.0)
			F.CLAP_IN:
				position.x -= side * 560.0 * delta
				_hits(Vector2(96, 64), 1)
				if (position.x - _v) * side <= 58.0:
					position.x = _v + side * 58.0
					if side > 0.0:
						_land(true)
					_turn(F.STUCK, 1.5)
			F.BROKEN:
				position.y = minf(fl - 40.0, position.y + 500.0 * delta)
				_s.rotation = lerp_angle(_s.rotation, side * 0.22, delta * 6.0)
		if _f != F.BROKEN:
			_s.rotation = lerp_angle(_s.rotation, -side * PI * 0.5 * (0.35 if _f in [F.SIDE, F.SWEEP, F.CLAP_OUT, F.CLAP_IN] else 0.0), delta * 9.0)
		queue_redraw()

	func _home(delta: float) -> void:
		var h := boss.body.position + Vector2(side * 262.0, 46.0 + sin(boss._time * 1.7 + side) * 7.0)
		if boss.state != StoneGiant.S.RISE:
			h.y = minf(h.y, boss.floor_y - 66.0)
		h.x = clampf(h.x, boss.arena_left - 10.0, boss.arena_right + 10.0)
		position = position.lerp(h, minf(1.0, delta * 3.4))

	func _land(waves: bool) -> void:
		AudioManager.play_sfx("bear_smash")
		AudioManager.play_sfx("wall_break")
		boss.hero().trigger_screen_shake(10.0, 0.4)
		var at := Vector2(position.x, boss.floor_y)
		ParticleBurst.spawn_at(get_parent(), at, 34, Color("9c98ab"), StoneGiant.TIP, 60.0, 250.0, 0.8, 4, 400.0, Vector2.UP, 125.0)
		if waves and boss.part >= 2:
			for s: float in [-1.0, 1.0]:
				var w := GolemBoss.Wave.new()
				w.dir = s
				w.position = at + Vector2(s * 56.0, 0)
				w.stop_at = boss.arena_left if s < 0.0 else boss.arena_right
				get_parent().add_child(w)

	func _draw() -> void:
		var k := 0.0
		if _f == F.HOVER and _delay <= 0.0:
			k = 0.35
		elif _f in [F.LOCK, F.FALL]:
			k = 1.0
		if k > 0.0:             # its shadow on the ground
			var y := boss.floor_y - position.y
			draw_rect(Rect2(-56.0, y - 4.0, 112.0, 4), Color(0.08, 0.04, 0.14, 0.35 + 0.3 * k))
			draw_rect(Rect2(-56.0, y - 2.0, 112.0, 2), Color(StoneGiant.TIP, 0.25 + 0.5 * k))


## A crystal that falls from the roof
class Crystal extends Node2D:
	var floor_y := 300.0
	var _t := 0.75
	var _y := -420.0
	var _v := 200.0
	var _s: Sprite2D

	func _ready() -> void:
		z_index = 3
		_s = Sprite2D.new()
		_s.texture = StoryLevel.SpriteLoaderClass.load_texture_safe("res://assets/sprites/enemies/giant/crystal.png")
		_s.hframes = 2
		_s.frame = randi() % 2
		_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_s.position.y = _y
		add_child(_s)

	func _physics_process(delta: float) -> void:
		_t -= delta
		queue_redraw()
		if _t > 0.0:
			return
		_v += 1800.0 * delta
		_y += _v * delta
		_s.position.y = _y
		var p := get_tree().get_first_node_in_group("player") as Player
		if p and absf(p.global_position.x - position.x) < 22.0 and absf(p.global_position.y - (position.y + _y)) < 44.0:
			p.take_enemy_hit(1, position + Vector2(0, _y), "Crystal", null)
			_burst()
		elif _y > -26.0:
			_burst()

	func _burst() -> void:
		AudioManager.play_sfx("ice_break", 0.1)
		ParticleBurst.spawn_at(get_parent(), position + Vector2(0, minf(_y, -10.0)), 16, Color("b45cff"), Color("f6e2ff"), 50.0, 190.0, 0.5, 3, 300.0)
		queue_free()

	func _draw() -> void:
		var k := 1.0 - clampf(_t / 0.75, 0.0, 1.0)
		draw_rect(Rect2(-13.0, -3, 26, 3), Color(0.71, 0.36, 1.0, 0.25 + 0.55 * k))
