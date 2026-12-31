class_name Swimming
extends RefCounted

## Swimming for the story hero and his animals. A level gives the pools (world rectangles, the top
## is the surface). Left / right swim, down dives, up or jump rises; jump at the surface leaps out.
## There is air for BREATH seconds under water, then it starts to hurt.

const BREATH := 14.0
const FLOAT_DEPTH := 8.0          # the middle of the body under the surface while floating
const RISE := 48.0                # he comes up slowly by himself

var pools: Array = []             # Rect2
var active := false
var air := BREATH
var under := false
var _p: Player
var _leap := 0.0
var _burst := 0.0
var _burst_cd := 0.0
var _bubble := 0.0
var _gauge: Node2D

func _init(player: Player) -> void:
	_p = player

func pool_at(pos: Vector2) -> Rect2:
	for r in pools:
		if pos.x > r.position.x and pos.x < r.end.x and pos.y > r.position.y - 2.0 and pos.y < r.end.y + 40.0:
			return r
	return Rect2()

## True = the water moves the hero this frame
func step(delta: float) -> bool:
	_leap = maxf(0.0, _leap - delta)
	_burst_cd = maxf(0.0, _burst_cd - delta)
	if pools.is_empty() or _p.is_transform_intro:
		return false
	var pool := pool_at(_p.global_position)
	if pool.size.x <= 0.0 or (_leap > 0.0 and _p.velocity.y < 0.0) or _bird_flies():
		_leave()
		return false
	if not active:
		_enter()
	var top := pool.position.y + FLOAT_DEPTH
	var x := PlayerInput.get_axis("move_left", "move_right")
	var y := PlayerInput.get_axis("move_up", "move_down")
	if PlayerInput.is_action_pressed("jump"):
		y = -1.0
	var at_top := _p.global_position.y <= top + 5.0
	if at_top and (PlayerInput.is_action_just_pressed("jump") or _p.current_form.form_id == "fish" and PlayerInput.is_action_just_pressed("move_up")):
		_jump_out()
		return false
	var fish: bool = _p.current_form.form_id == "fish"
	var speed: float = _p.current_form.swim_speed if fish else _p.current_form.move_speed * 0.62
	if fish and at_top and _p.velocity.y < -230.0 and y < 0.0:      # out of the water in an arc
		_jump_out(_p.velocity.y * 1.55)
		return false
	if PlayerInput.is_action_just_pressed("dash") and _burst_cd <= 0.0:
		_burst = 0.22
		_burst_cd = 0.8
		_p._play_sfx("fish_swim_burst")
		_bitten.clear()
	_burst = maxf(0.0, _burst - delta)
	if _burst > 0.0:
		speed *= 2.1 if not fish else 1.8
		if fish:
			_ram()
		if x == 0.0 and y == 0.0:
			x = _p.facing_direction
	if x != 0.0:
		_p.facing_direction = signf(x)
		_p.update_facing_visuals()
	var want := Vector2(x, y)
	if want.length() > 1.0:
		want = want.normalized()
	want *= speed
	if y == 0.0 and fish:
		want.y = 0.0
	elif y == 0.0:
		want.y = -RISE if _p.global_position.y > top + 1.0 else sin(Time.get_ticks_msec() * 0.004) * 5.0
	_p.velocity = _p.velocity.move_toward(want, (2600.0 if _burst > 0.0 else (1500.0 if fish else 620.0)) * delta)
	if _p.global_position.y < top and _p.velocity.y < 6.0:
		_p.velocity.y = (top - _p.global_position.y) * 8.0
	_p.move_and_slide()
	_breathe(delta, _p.global_position.y > top + 14.0, fish)
	_p._swim_anim = "swim" if absf(_p.velocity.x) > 30.0 or absf(_p.velocity.y) > 60.0 else ("tread" if not fish else "idle")
	_p._update_animation(delta)
	if PlayerInput.is_action_just_pressed("interact"):
		_p.handle_interact()
	return true

func _bird_flies() -> bool:
	return _p.current_form.form_id in ["bird", "dragon"] and _p.velocity.y < 0.0

func _enter() -> void:
	active = true
	_p._end_grapple(false)
	_p._slamming = false
	if _p.is_dashing:
		_p._end_dash(true)
	_p.velocity.y = minf(_p.velocity.y * 0.45, 210.0)
	_splash()

func _leave() -> void:
	if not active:
		return
	active = false
	under = false
	air = BREATH
	_p._swim_anim = ""
	_p._was_on_floor = false
	if _gauge:
		_gauge.queue_redraw()
	_splash()

var _bitten: Array = []

## The strike of the fish that arrives in the water
func ram() -> void:
	_burst = 0.26
	_burst_cd = 0.4
	_bitten.clear()
	_p._play_sfx("fish_swim_burst")

## The fish in its burst goes through enemies
func _ram() -> void:
	for e in _p.get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and not e in _bitten and e.has_method("take_damage") and absf(e.global_position.x - _p.global_position.x) < 34.0 and absf(e.global_position.y - _p.global_position.y) < 30.0:
			_bitten.append(e)
			e.take_damage(3, "Fish Ram")
			_p.trigger_hitstop(0.04)

func _jump_out(v := 0.0) -> void:
	_leap = 0.35
	_p.velocity.y = v if v < 0.0 else (_p.current_form.jump_velocity if _p.current_form.form_id != "fish" else -400.0)
	_p.jump_buffer_timer = 0.0
	_p.coyote_timer = 0.0
	_p.refill_air_actions()
	_p._sprite_squash = Vector2(0.8, 1.25)
	_leave()

func _splash() -> void:
	_p._spawn_water_splash()
	_p._play_sfx("water_splash")

func _breathe(delta: float, below: bool, fish: bool) -> void:
	under = below
	if below and not fish and not SeaCave.gift():
		air -= delta
		if air <= 0.0:
			air = 1.6
			_p.invuln_timer = 0.0
			_p.take_player_damage(1, "Drowning")
			_p._show_feedback(tr_("No air! Swim up!"), Color(0.6, 0.85, 1.0))
	else:
		air = minf(BREATH, air + delta * 9.0)
	if below:
		_bubble -= delta
		if _bubble <= 0.0 and _p.get_parent():
			_bubble = randf_range(0.35, 0.9)
			Player.ParticleBurstClass.spawn_at(_p.get_parent(), _p.global_position + Vector2(_p.facing_direction * 12.0, -8.0), 2, Color(0.8, 0.95, 1.0, 0.8), Color.WHITE, 8.0, 22.0, 0.8, 2, -60.0)
	if _gauge == null:
		_gauge = Node2D.new()
		_gauge.z_index = 30
		_gauge.draw.connect(_draw_air)
		_p.add_child(_gauge)
	_gauge.queue_redraw()

func tr_(s: String) -> String:
	return _p.tr(s)

## Bubbles over the head: how much air is left
func _draw_air() -> void:
	if not active or air >= BREATH - 0.05:
		return
	var n := 7
	var left := air / BREATH * n
	for i in n:
		var c := Vector2(-21 + i * 7, -36)
		if i < ceili(left):
			var k := clampf(left - i, 0.35, 1.0)
			_gauge.draw_circle(c, 3.0 * k, Color("bfeaff") if left > 2.0 else Color("ff9a8c"))
			_gauge.draw_rect(Rect2(c - Vector2(1, 2), Vector2(1, 1)), Color.WHITE)
		_gauge.draw_arc(c, 3.0, 0.0, TAU, 10, Color(0.1, 0.2, 0.35, 0.8), 1.0)
