class_name SlopeRun
extends RefCounted

## Running up a LynxSlope: walking into it is enough. Holding forward (or up) carries the runner
## to the top, where he leaps over the edge. Jump on the way is a burst of speed. The picture is
## turned along the slope. Used by the lynx and by the claws of the hero.

const OFF := 25.0                  # from the slope to the middle of the body
var _boost := 0.0
var _on := false

func stop(player: CharacterBody2D) -> void:
	if not _on:
		return
	_on = false
	player.is_climbing = false
	player.anim_sprite.rotation = 0.0
	player.anim_sprite.offset = Vector2.ZERO

static func slope_at(player: CharacterBody2D) -> LynxSlope:
	for s in player.get_tree().get_nodes_in_group("lynx_slopes"):
		var rel: Vector2 = player.global_position - s.global_position
		var t := rel.dot(s.dir())
		if t > 0.0 and t < s.size.length() + 14.0 and rel.dot(s.normal()) < OFF + 9.0 and rel.dot(s.normal()) > 0.0:
			return s
	return null

## The edges of a slope, where the body touches its corner
static func near(player: CharacterBody2D) -> bool:
	for s in player.get_tree().get_nodes_in_group("lynx_slopes"):
		var rel: Vector2 = player.global_position - s.global_position
		if absf(rel.x - s.size.x * 0.5 * s.side) < s.size.x * 0.5 + 40.0 and rel.y < 30.0 and rel.y > -s.size.y - 40.0:
			return true
	return false

## True while the slope carries the runner
func move(player: CharacterBody2D, delta: float, speed: float, leap: float, sink := 5.0) -> bool:
	var s := slope_at(player) if player.climb_detach_timer <= 0.0 else null
	if s == null:
		stop(player)
		return false
	var axis := PlayerInput.get_axis("move_left", "move_right") * s.side - PlayerInput.get_axis("move_up", "move_down")
	if not _on:
		if axis <= 0.0 or (player.velocity.y < -120.0 and not player.is_on_floor()):
			return false
		_on = true
		player.is_climbing = true
		_boost = 0.0
	var rel: Vector2 = player.global_position - s.global_position
	var along := rel.dot(s.dir())
	if along > s.size.length() - 6.0 and axis > 0.0:
		stop(player)
		player.climb_detach_timer = 0.16
		player.velocity = Vector2(leap * s.side, -285.0)
		player.refill_air_actions()
		return true
	if axis < 0.0 and along < 26.0:
		stop(player)
		return false
	if PlayerInput.is_action_just_pressed("jump"):
		_boost = 0.3
		player.jump_buffer_timer = 0.0
		player._play_sfx("jump")
	_boost = maxf(0.0, _boost - delta)
	player.is_climbing = true
	player.facing_direction = s.side
	player.update_facing_visuals()
	player.anim_sprite.flip_h = s.side < 0.0
	player.anim_sprite.rotation = Vector2(s.size.x, -s.size.y).angle() * s.side
	player.anim_sprite.offset = Vector2(0, sink)
	player.anim_sprite.speed_scale = 1.0 if axis != 0.0 else 0.0
	player.velocity = s.dir() * signf(axis) * speed * (1.55 if _boost > 0.0 else 1.0) + s.normal() * (OFF - rel.dot(s.normal())) * 14.0
	if Engine.get_physics_frames() % 7 == 0 and axis > 0.0:
		ParticleBurst.spawn_at(player.get_parent(), player.global_position - s.normal() * 20.0 - s.dir() * 14.0, 3, Color("b8b4c4"), Color("7a7690"), 20.0, 70.0, 0.4, 2, 300.0)
	return true
