class_name LynxForm
extends TigerForm

## The lynx of the girl from the presentation. She moves like the Tiger (climbs, claws, pounces),
## only faster, and takes his place in the player: see ChaseLevel.

func _init() -> void:
	super._init()
	display_name = "Lynx"
	sprite_folder = "lynx"
	form_color = Color(0.86, 0.68, 0.48)
	collider_size = Vector2(38, 30)
	frame_size = Vector2i(64, 56)
	animations = {
		"idle": {"frames": 6, "fps": 6.0, "loop": true}, "run": {"frames": 8, "fps": 17.0, "loop": true},
		"jump": {"frames": 4, "fps": 10.0, "loop": false}, "fall": {"frames": 4, "fps": 8.0, "loop": true},
		"land": {"frames": 4, "fps": 16.0, "loop": false}, "attack": {"frames": 5, "fps": 20.0, "loop": false},
		"cut": {"frames": 5, "fps": 20.0, "loop": false}, "hurt": {"frames": 4, "fps": 10.0, "loop": false},
		"climb": {"frames": 8, "fps": 14.0, "loop": true}, "transform_intro": {"frames": 6, "fps": 8.0, "loop": false},
	}
	move_speed = 350.0
	acceleration = 2200.0
	jump_velocity = -470.0
	climb_speed = 265.0
	claw_reach = 38.0
	stamina_cost = 10.0
	max_hp = 5

const OFF := 25.0                  # from the slope to the middle of the body
var _boost := 0.0

func on_exit(player: CharacterBody2D) -> void:
	_straight(player)

func _straight(player: CharacterBody2D) -> void:
	player.anim_sprite.rotation = 0.0
	player.anim_sprite.offset = Vector2.ZERO

func _slope(player: CharacterBody2D) -> LynxSlope:
	for s in player.get_tree().get_nodes_in_group("lynx_slopes"):
		var rel: Vector2 = player.global_position - s.global_position
		var t := rel.dot(s.dir())
		if t > 0.0 and t < s.size.length() + 14.0 and rel.dot(s.normal()) < OFF + 9.0 and rel.dot(s.normal()) > 0.0:
			return s
	return null

## Running into a slope is enough: holding forward (or up) carries her to the top, where she leaps
## over the edge. Jump on the way is a burst of speed.
func handle_movement(player: CharacterBody2D, delta: float) -> bool:
	var s := _slope(player) if player.climb_detach_timer <= 0.0 else null
	if s == null:
		if player.anim_sprite.rotation != 0.0:
			_straight(player)
			player.is_climbing = false
		return super.handle_movement(player, delta)
	var axis := PlayerInput.get_axis("move_left", "move_right") - PlayerInput.get_axis("move_up", "move_down")
	if not player.is_climbing and axis <= 0.0:
		_straight(player)
		return false
	if not player.is_climbing:
		player.is_climbing = true
		_boost = 0.0
	var rel: Vector2 = player.global_position - s.global_position
	var along := rel.dot(s.dir())
	if along > s.size.length() - 6.0 and axis > 0.0:
		player.is_climbing = false
		player.climb_detach_timer = 0.16
		_straight(player)
		player.velocity = Vector2(move_speed * 0.8, -250.0)
		return true
	if axis < 0.0 and along < 26.0:
		player.is_climbing = false
		_straight(player)
		return false
	if PlayerInput.is_action_just_pressed("jump"):
		_boost = 0.3
		player._play_sfx("jump")
	_boost = maxf(0.0, _boost - delta)
	player.facing_direction = 1.0
	player.update_facing_visuals()
	player.anim_sprite.rotation = s.dir().angle()
	player.anim_sprite.offset = Vector2(0, 5)
	player.anim_sprite.speed_scale = 1.0 if axis != 0.0 else 0.0
	player.velocity = s.dir() * signf(axis) * climb_speed * (1.55 if _boost > 0.0 else 1.0) + s.normal() * (OFF - rel.dot(s.normal())) * 14.0
	if Engine.get_physics_frames() % 7 == 0 and axis > 0.0:
		ParticleBurst.spawn_at(player.get_parent(), player.global_position - s.normal() * 20.0 - s.dir() * 14.0, 3, Color("b8b4c4"), Color("7a7690"), 20.0, 70.0, 0.4, 2, 300.0)
	return true
