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

## She doesn't stop at a wall: running into it is enough, holding toward it carries her up,
## and at the top she leaps over the edge.
func handle_movement(player: CharacterBody2D, delta: float) -> bool:
	var was: bool = player.is_climbing
	var dir: int = player.get_adjacent_climbable_wall_dir()
	var horiz := PlayerInput.get_axis("move_left", "move_right")
	if was and dir == 0:
		player.is_climbing = false
		if player.velocity.y < -40.0:
			player.velocity = Vector2(player.facing_direction * 170.0, -300.0)
		return false
	if dir == 0 or player.climb_detach_timer > 0.0:
		player.is_climbing = false
		return false
	if player.is_on_floor() and signf(horiz) == float(dir):
		player.is_climbing = true
		player.global_position.y -= 2.0
	var on: bool = super.handle_movement(player, delta)
	if on and signf(horiz) == float(dir) and PlayerInput.get_axis("move_up", "move_down") == 0.0 and player.velocity.x == 0.0:
		player.velocity.y = move_toward(player.velocity.y, -climb_speed, 3600.0 * delta)
	return on
