class_name FishForm
extends "res://scripts/forms/base_form.gd"

## Fish Form:
## Fast 8-directional swimmer underwater; flops slowly on land.

@export_group("Fish Swimming")
@export var swim_speed: float = 320.0
@export var swim_acceleration: float = 1300.0
@export var swim_deceleration: float = 950.0

@export_group("Fish On Land")
@export var flop_speed: float = 70.0
@export var flop_hop_velocity: float = -180.0

func _init() -> void:
	form_id = "fish"
	display_name = "Fish"
	form_color = Color(0.2, 0.85, 0.8) # Teal
	collider_size = Vector2(26, 16)
	frame_size = Vector2i(60, 36)
	animations = {
		"idle": {"frames": 6, "fps": 7.0, "loop": true},
		"run": {"frames": 6, "fps": 10.0, "loop": true},
		"jump": {"frames": 4, "fps": 8.0, "loop": false},
		"fall": {"frames": 4, "fps": 8.0, "loop": true},
		"land": {"frames": 4, "fps": 10.0, "loop": false},
		"attack": {"frames": 4, "fps": 16.0, "loop": false},
		"hurt": {"frames": 4, "fps": 10.0, "loop": false},
		"swim": {"frames": 8, "fps": 13.0, "loop": true},
		"flop": {"frames": 4, "fps": 8.0, "loop": true},
		"transform_intro": {"frames": 6, "fps": 8.0, "loop": false},
	}
	move_speed = 70.0
	acceleration = 600.0
	friction = 1200.0
	jump_velocity = -180.0
	push_force = 0.0
	can_pick_up = false
	unlocked = true
	stamina_cost = 20.0
	max_hp = 4
	power = 2

func handle_movement(player: CharacterBody2D, delta: float) -> bool:
	if not player.in_deep_water and "swim" in player and not player.swim.pools.is_empty() and not player.is_on_floor():
		# out of the water in an arc: the speed stays
		var dir := PlayerInput.get_axis("move_left", "move_right")
		player.velocity.y = minf(player.velocity.y + 1050.0 * delta, 620.0)
		player.velocity.x = move_toward(player.velocity.x, dir * 250.0, (900.0 if dir != 0.0 else 60.0) * delta)
		if dir != 0.0:
			player.facing_direction = signf(dir)
			player.update_facing_visuals()
		return true
	if not player.in_deep_water:
		# On land: fall back to standard movement (slow flop + tiny hop)
		return false
	
	# Free 8-directional swimming underwater
	var input_dir := PlayerInput.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.y == 0.0 and PlayerInput.is_action_pressed("jump"):
		input_dir.y = -1.0
		input_dir = input_dir.normalized()
	
	if input_dir.x != 0.0:
		player.facing_direction = signf(input_dir.x)
		player.update_facing_visuals()
	
	if input_dir != Vector2.ZERO:
		player.velocity = player.velocity.move_toward(input_dir * swim_speed * (1.25 if player._has_upg("fish_strong_fins") else 1.0), swim_acceleration * delta)
	else:
		player.velocity = player.velocity.move_toward(Vector2.ZERO, swim_deceleration * delta)
	
	return true

func attack(player: CharacterBody2D) -> void:
	if player.has_method("perform_fish_bite"):
		player.perform_fish_bite()

## [K] underwater: Turbo Swim burst (needs the "Turbo Swim" upgrade)
func special_action(player: CharacterBody2D) -> void:
	if player.has_method("perform_fish_turbo"):
		player.perform_fish_turbo()
