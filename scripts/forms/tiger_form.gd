class_name TigerForm
extends "res://scripts/forms/base_form.gd"

## Tiger Form:
## Agile ground predator. Cuts Cuttable objects (J) and climbs ClimbableWall surfaces.

@export_group("Tiger Combat")
@export var claw_damage: int = 2
@export var claw_reach: float = 30.0
@export var claw_cooldown: float = 0.22

@export_group("Tiger Climbing")
@export var climb_speed: float = 190.0
@export var wall_jump_velocity: Vector2 = Vector2(280.0, -390.0)

func _init() -> void:
	form_id = "tiger"
	display_name = "Tiger"
	form_color = Color(0.95, 0.6, 0.1) # Amber / Gold-Orange
	collider_size = Vector2(34, 28)
	frame_size = Vector2i(36, 28)
	animations = {
		"idle": {"frames": 4, "fps": 6.0, "loop": true},
		"run": {"frames": 6, "fps": 12.0, "loop": true},
		"jump": {"frames": 4, "fps": 10.0, "loop": false},
		"fall": {"frames": 4, "fps": 10.0, "loop": true},
		"land": {"frames": 4, "fps": 12.0, "loop": false},
		"attack": {"frames": 4, "fps": 14.0, "loop": false},
		"hurt": {"frames": 4, "fps": 10.0, "loop": false},
		"climb": {"frames": 4, "fps": 9.0, "loop": true},
		"cut": {"frames": 4, "fps": 14.0, "loop": false},
		"transform_intro": {"frames": 6, "fps": 8.0, "loop": false},
	}
	move_speed = 290.0
	acceleration = 1800.0
	friction = 1700.0
	jump_velocity = -430.0
	push_force = 60.0
	can_pick_up = false
	unlocked = true
	stamina_cost = 25.0

func handle_movement(player: CharacterBody2D, delta: float) -> bool:
	if player.climb_detach_timer > 0.0:
		player.is_climbing = false
		return false
	
	var wall_dir = player.get_adjacent_climbable_wall_dir()
	if wall_dir == 0:
		player.is_climbing = false
		return false
	
	var horiz = Input.get_axis("move_left", "move_right")
	var vert = Input.get_axis("move_up", "move_down")
	
	# Cling when holding toward the wall, or stay clinging if moving up/down
	if not player.is_climbing:
		if signf(horiz) == float(wall_dir):
			player.is_climbing = true
		else:
			return false
	
	# Release cling if holding away from the wall
	if horiz != 0.0 and signf(horiz) != float(wall_dir):
		player.is_climbing = false
		return false
	
	player.facing_direction = float(wall_dir)
	player.update_facing_visuals()
	player.velocity.x = 0.0
	player.velocity.y = move_toward(player.velocity.y, vert * climb_speed, 1600.0 * delta)
	
	# Wall jump away from wall
	if Input.is_action_just_pressed("jump"):
		player.is_climbing = false
		player.climb_detach_timer = 0.16
		player.velocity = Vector2(-float(wall_dir) * wall_jump_velocity.x, wall_jump_velocity.y)
		player.facing_direction = -float(wall_dir)
		player.update_facing_visuals()
	
	return true

func attack(player: CharacterBody2D) -> void:
	if player.has_method("perform_tiger_claw"):
		player.perform_tiger_claw()
