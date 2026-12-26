class_name Holds
extends RefCounted

## Holding on: the human catches the edge of a ledge and pulls himself up, and swings on vines.
## Edge: hold toward the wall in the air near its top. Down lets go, jump away pushes off.

const HAND := 18.0                # the edge is this much above the middle of the body
const PULL_TIME := 0.24

var enabled := false
var state := ""                   # "", hang, pull, vine
var vine: SwingVine
var _p: Player
var _dir := 1.0
var _edge := Vector2.ZERO
var _t := 0.0
var _held := 0.0
var _cd := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _along := 0.0

func _init(player: Player) -> void:
	_p = player

func busy() -> bool:
	return state != ""

func anim() -> String:
	return "pull_up" if state == "pull" else "hang"

## True = the hero hangs, nothing else moves him
func step(delta: float) -> bool:
	_cd = maxf(0.0, _cd - delta)
	if state == "":
		if not enabled or _cd > 0.0 or not _can():
			return false
		if not _catch_vine() and not _catch_edge():
			return false
	_t += delta
	if _p._anim_hurt_timer > 0.0 or _p.current_form.form_id != "human":
		_let_go(0.4)
		return false
	match state:
		"hang": _hang(delta)
		"pull": _pull()
		"vine": _swing(delta)
	_p._update_animation(delta)
	return true

func _can() -> bool:
	return _p.current_form.form_id == "human" and not _p.is_on_floor() and not _p.swim.active and not _p.is_dashing and not _p._grappling \
		and not _p._slamming and not _p.weak and not _p.guard.active and _p._anim_attack_timer <= 0.0 and _p.story_anim == ""

func _solid(from: Vector2, to: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(from, to, 3, [_p.get_rid()])
	q.hit_from_inside = true
	return _p.get_world_2d().direct_space_state.intersect_ray(q)

func _catch_edge() -> bool:
	var axis := PlayerInput.get_axis("move_left", "move_right")
	if axis == 0.0 or _p.velocity.y < -120.0 or PlayerInput.is_action_pressed("move_down"):
		return false
	var d := signf(axis)
	if not _p.test_move(_p.global_transform, Vector2(d * 4.0, 0.0)):
		return false
	var at := _p.global_position
	var hit := _solid(at + Vector2(d * 19.0, -HAND - 16.0), at + Vector2(d * 19.0, -HAND + 10.0))
	if hit.is_empty() or hit["normal"].y > -0.9 or not hit["collider"] is StaticBody2D:
		return false
	var edge := Vector2(at.x, hit["position"].y)
	# room to stand up there
	var stand := Transform2D(0.0, Vector2(at.x + d * 21.0, edge.y - 25.0))
	if _p.test_move(stand, Vector2.ZERO):
		return false
	# and nothing right under the feet: then a step is enough
	if _p.test_move(_p.global_transform, Vector2(0.0, 10.0)):
		return false
	_dir = d
	_edge = edge
	_to = stand.origin
	state = "hang"
	_t = 0.0
	_held = 0.0
	_p.velocity = Vector2.ZERO
	_p.global_position.y = edge.y + HAND
	_p.facing_direction = d
	_p.update_facing_visuals()
	_p.is_wall_sliding = false
	_p._play_sfx("land")
	return true

func _hang(delta: float) -> void:
	_p.velocity = Vector2.ZERO
	var axis := PlayerInput.get_axis("move_left", "move_right")
	_held = _held + delta if axis == _dir else 0.0
	if PlayerInput.is_action_just_pressed("move_down"):
		_let_go(0.35)
	elif PlayerInput.is_action_just_pressed("jump") and axis == -_dir:
		_let_go(0.3)
		_p.facing_direction = -_dir
		_p.update_facing_visuals()
		_p.velocity = Vector2(-_dir * 260.0, -390.0)
		_p.jump_buffer_timer = 0.0
		_p._play_sfx("jump")
	elif PlayerInput.is_action_just_pressed("jump") or PlayerInput.is_action_just_pressed("move_up") or _held > 0.16:
		state = "pull"
		_t = 0.0
		_from = _p.global_position
		_p.restart_anim("pull_up", PULL_TIME)

func _pull() -> void:
	var k := minf(1.0, _t / PULL_TIME)
	_p.velocity = Vector2.ZERO
	_p.global_position = Vector2(lerpf(_from.x, _to.x, clampf(k * 2.0 - 1.0, 0.0, 1.0)), lerpf(_from.y, _to.y, clampf(k * 1.7, 0.0, 1.0)))
	if k >= 1.0:
		_let_go(0.1)
		_p.velocity.x = _dir * 90.0
		_p.jump_buffer_timer = 0.0

func _let_go(pause: float) -> void:
	if vine:
		vine.rider = null
		vine = null
	state = ""
	_cd = pause
	_p._last_wall_jump_dir = 0

# ------------------------------------------------------------------ the rope over a rock

var _last_hook: RockHook
var _last_hook_t := 0

func throw_hook() -> bool:
	if not enabled or state != "" or not _can():
		return false
	var best: RockHook = null
	var best_d := RockHook.REACH
	for r in _p.get_tree().get_nodes_in_group("rock_hooks"):
		var d: Vector2 = r.global_position - _p.global_position
		if d.y > -20.0 or d.length() > best_d or d.x * _p.facing_direction < -60.0:
			continue
		if r == _last_hook and Time.get_ticks_msec() - _last_hook_t < 700:
			continue
		best = r
		best_d = d.length()
	if best == null:
		return false
	vine = best
	best.catch(_p.global_position + Vector2(0, -14), _p.velocity, _p.facing_direction)
	best.rider = _p
	_along = best.length
	_last_hook = best
	state = "vine"
	_t = 0.0
	_p.velocity = Vector2.ZERO
	_p._play_sfx("human_throw")
	return true

# ------------------------------------------------------------------ vines

func _catch_vine() -> bool:
	for v in _p.get_tree().get_nodes_in_group("swing_vines"):
		var along: float = v.touch(_p.global_position + Vector2(0, -14))
		if along < 0.0:
			continue
		vine = v
		_along = along
		v.rider = _p
		v.push(_p.velocity)
		state = "vine"
		_t = 0.0
		_p.velocity = Vector2.ZERO
		_p._play_sfx("land")
		return true
	return false

func _swing(delta: float) -> void:
	if not is_instance_valid(vine):
		vine = null
		_let_go(0.2)
		return
	var axis := PlayerInput.get_axis("move_left", "move_right")
	vine.pump = axis
	if axis != 0.0:
		_p.facing_direction = signf(axis)
		_p.update_facing_visuals()
	_along = clampf(_along + PlayerInput.get_axis("move_up", "move_down") * 70.0 * delta, 24.0, vine.length)
	if vine is RockHook:
		_along = vine.length
		_last_hook_t = Time.get_ticks_msec()
	var to: Vector2 = vine.point(_along) + Vector2(0, 14)
	_p.velocity = Vector2.ZERO
	if _p.test_move(_p.global_transform, to - _p.global_position):
		_p.move_and_collide(to - _p.global_position)
		vine.speed *= -0.3
	else:
		_p.global_position = to
	if PlayerInput.is_action_just_pressed("jump") and _t > 0.05:
		var v: Vector2 = vine.speed_at(_along)
		_let_go(0.35)
		_p.velocity = Vector2(clampf(v.x * 1.15 + axis * 70.0, -430.0, 430.0), minf(-330.0, v.y - 250.0))
		_p.jump_buffer_timer = 0.0
		_p.refill_air_actions()
		_p._sprite_squash = Vector2(0.8, 1.25)
		_p._play_sfx("jump")
