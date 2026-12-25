class_name BirdForm
extends "res://scripts/forms/base_form.gd"

## Bird Form (Slot 4):
## Small, light, fast in the air. Free flight, weak peck (J), and dive attack (L).

@export_group("Bird Flight")
@export var flight_speed: float = 255.0
@export var flight_acceleration: float = 1200.0
@export var flight_deceleration: float = 900.0
## Balance: wings tire. Climbing drains the most, level flight less, descending barely.
## Lands, springs, crystals and pogo bounces refill it.
@export var flight_time_limited: bool = true
@export var max_flight_time: float = 2.4
@export var max_flight_height: float = 0.0 # <= 0 means unlimited height

@export_group("Bird Combat")
@export var peck_damage: int = 1
@export var peck_reach: float = 20.0
@export var peck_cooldown: float = 0.2
@export var dive_speed: float = 750.0
@export var dive_damage: int = 3
@export var dive_self_damage: int = 1
@export var dive_cooldown: float = 1.0
@export var dive_aim_range: float = 280.0

func _init() -> void:
	form_id = "bird"
	display_name = "Bird"
	form_color = Color(0.95, 0.85, 0.25) # Yellow / Gold
	collider_size = Vector2(20, 20)
	frame_size = Vector2i(24, 24)
	animations = {
		"idle": {"frames": 4, "fps": 7.0, "loop": true},
		"run": {"frames": 4, "fps": 10.0, "loop": true},
		"jump": {"frames": 4, "fps": 10.0, "loop": false},
		"fall": {"frames": 4, "fps": 10.0, "loop": true},
		"land": {"frames": 4, "fps": 12.0, "loop": false},
		"attack": {"frames": 4, "fps": 12.0, "loop": false},
		"hurt": {"frames": 4, "fps": 10.0, "loop": false},
		"fly": {"frames": 6, "fps": 12.0, "loop": true},
		"dive": {"frames": 4, "fps": 16.0, "loop": true},
		"transform_intro": {"frames": 6, "fps": 8.0, "loop": false},
	}
	move_speed = 310.0
	acceleration = 1800.0
	friction = 1400.0
	jump_velocity = -430.0
	push_force = 0.0
	can_pick_up = false
	stamina_cost = 20.0
	max_hp = 3
	power = 1

func on_enter(player: CharacterBody2D) -> void:
	if "flight_time_remaining" in player:
		player.flight_time_remaining = max_flight_time
	if "flight_start_y" in player:
		player.flight_start_y = player.global_position.y
	if player.has_method("emit_flight_status"):
		player.emit_flight_status()

func handle_movement(player: CharacterBody2D, delta: float) -> bool:
	if player.is_diving:
		return true
	
	# In a No-Fly Zone or out of limited flight time: fall with normal gravity
	if player.in_no_fly_zone or (flight_time_limited and player.flight_time_remaining <= 0.0):
		if player.is_on_floor() and flight_time_limited:
			player.flight_time_remaining = max_flight_time
		player.emit_flight_status()
		return false
	
	# Free 8-directional flight
	var input_dir := PlayerInput.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.y == 0.0 and PlayerInput.is_action_pressed("jump"):
		input_dir.y = -1.0
		input_dir = input_dir.normalized()
	
	# Optional height limit (default unlimited when max_flight_height <= 0)
	if max_flight_height > 0.0 and player.global_position.y <= player.flight_start_y - max_flight_height:
		if input_dir.y < 0.0:
			input_dir.y = 0.0
	
	if input_dir.x != 0.0:
		player.facing_direction = signf(input_dir.x)
		player.update_facing_visuals()
	
	if input_dir != Vector2.ZERO:
		player.velocity = player.velocity.move_toward(input_dir * flight_speed, flight_acceleration * delta)
	else:
		player.velocity = player.velocity.move_toward(Vector2.ZERO, flight_deceleration * delta)
	
	# Optional flight time limit (resting on the ground / a ledge refills it)
	if flight_time_limited:
		if player.is_on_floor() or (input_dir.y >= 0.0 and player.test_move(player.global_transform, Vector2(0, 2))):
			player.flight_time_remaining = max_flight_time
		else:
			var rate := 0.6
			if input_dir.y < -0.1:
				rate = 1.0
			elif input_dir.y > 0.1:
				rate = 0.25
			if player._has_upg("bird_tailwind") or WizardTree.has("eagle_1"):
				rate *= 0.65
			player.flight_time_remaining = maxf(0.0, player.flight_time_remaining - delta * rate)
	
	player.emit_flight_status()
	return true

func attack(player: CharacterBody2D) -> void:
	if player.has_method("perform_bird_peck"):
		player.perform_bird_peck()

func dive_action(player: CharacterBody2D) -> void:
	if player.has_method("handle_bird_dive_input"):
		player.handle_bird_dive_input()
