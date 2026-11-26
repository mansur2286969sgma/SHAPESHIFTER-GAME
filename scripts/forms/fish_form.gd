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
	move_speed = 70.0
	acceleration = 600.0
	friction = 1200.0
	jump_velocity = -180.0
	push_force = 0.0
	can_pick_up = false
	unlocked = true
	stamina_cost = 20.0

func handle_movement(player: CharacterBody2D, delta: float) -> bool:
	if not player.in_deep_water:
		# On land: fall back to standard movement (slow flop + tiny hop)
		return false
	
	# Free 8-directional swimming underwater
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.y == 0.0 and Input.is_action_pressed("jump"):
		input_dir.y = -1.0
		input_dir = input_dir.normalized()
	
	if input_dir.x != 0.0:
		player.facing_direction = signf(input_dir.x)
		player.update_facing_visuals()
	
	if input_dir != Vector2.ZERO:
		player.velocity = player.velocity.move_toward(input_dir * swim_speed, swim_acceleration * delta)
	else:
		player.velocity = player.velocity.move_toward(Vector2.ZERO, swim_deceleration * delta)
	
	return true
