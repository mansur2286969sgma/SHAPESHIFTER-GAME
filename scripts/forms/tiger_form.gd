class_name TigerForm
extends "res://scripts/forms/base_form.gd"

## Tiger Form:
## Agile ground predator. Cuts Cuttable objects (J) and climbs ClimbableWall surfaces.

@export_group("Tiger Combat")
@export var claw_damage: int = 2
@export var claw_reach: float = 30.0
@export var claw_cooldown: float = 0.22

@export_group("Tiger Climbing")
@export var climb_speed: float = 215.0
@export var wall_jump_velocity: Vector2 = Vector2(280.0, -390.0)

func _init() -> void:
	form_id = "tiger"
	display_name = "Tiger"
	form_color = Color(0.95, 0.6, 0.1) # Amber / Gold-Orange
	collider_size = Vector2(34, 28)
	frame_size = Vector2i(86, 58)
	animations = {
		"idle": {"frames": 6, "fps": 6.0, "loop": true},
		"run": {"frames": 8, "fps": 15.0, "loop": true},
		"jump": {"frames": 4, "fps": 10.0, "loop": false},
		"fall": {"frames": 4, "fps": 10.0, "loop": true},
		"land": {"frames": 4, "fps": 12.0, "loop": false},
		"attack": {"frames": 5, "fps": 19.0, "loop": false},
		"hurt": {"frames": 4, "fps": 10.0, "loop": false},
		"climb": {"frames": 8, "fps": 14.0, "loop": true},
		"cut": {"frames": 5, "fps": 19.0, "loop": false},
		"transform_intro": {"frames": 6, "fps": 8.0, "loop": false},
	}
	move_speed = 310.0
	acceleration = 1800.0
	friction = 1700.0
	jump_velocity = -430.0
	push_force = 60.0
	can_pick_up = false
	unlocked = true
	stamina_cost = 25.0
	max_hp = 6
	power = 2

var _run := SlopeRun.new()

func on_exit(player: CharacterBody2D) -> void:
	_run.stop(player)

func handle_movement(player: CharacterBody2D, delta: float) -> bool:
	# up steep slopes at a run
	if _run.move(player, delta, climb_speed, move_speed * 0.8, 5.0):
		return true
	if player.climb_detach_timer > 0.0:
		player.is_climbing = false
		return false
	
	var wall_dir = player.get_adjacent_climbable_wall_dir()
	if wall_dir == 0:
		player.is_climbing = false
		return false
	
	var horiz = PlayerInput.get_axis("move_left", "move_right")
	var vert = PlayerInput.get_axis("move_up", "move_down")
	var wall_run: bool = player.has_method("_has_upg") and player._has_upg("tiger_wall_run")
	
	# Cling when holding toward the wall, or stay clinging if moving up/down.
	# On the ground the tiger only grabs the wall when pressing UP, so a normal jump
	# next to a wall is still a normal jump (not a wall-jump away from it).
	if not player.is_climbing:
		var on_ground: bool = player.is_on_floor()
		if signf(horiz) == float(wall_dir) and (not on_ground or vert < 0.0):
			player.is_climbing = true
		elif on_ground and vert < 0.0:
			player.is_climbing = true
		else:
			return false
	elif player.is_on_floor() and vert > 0.0:
		player.is_climbing = false
		return false
	
	# Release cling if holding away from the wall
	if horiz != 0.0 and signf(horiz) != float(wall_dir):
		player.is_climbing = false
		return false
	
	player.facing_direction = float(wall_dir)
	player.update_facing_visuals()
	player.velocity.x = 0.0
	var speed: float = climb_speed * (1.6 if wall_run else 1.0)
	player.velocity.y = move_toward(player.velocity.y, vert * speed, 1600.0 * delta)
	
	# Wall jump away from wall
	if PlayerInput.is_action_just_pressed("jump"):
		player.is_climbing = false
		player.climb_detach_timer = 0.16
		var wj: Vector2 = wall_jump_velocity * (Vector2(1.1, 1.15) if wall_run else Vector2.ONE)
		player.velocity = Vector2(-float(wall_dir) * wj.x, wj.y)
		player.facing_direction = -float(wall_dir)
		player.update_facing_visuals()
	
	return true

func attack(player: CharacterBody2D) -> void:
	if player.has_method("perform_tiger_claw"):
		player.perform_tiger_claw()
