class_name MoleForm
extends "res://scripts/forms/base_form.gd"

## Mole Form:
## Small and sturdy. Digs through soft dirt: just push into a dirt block (left/right/down/up)
## and it crumbles. [J] digs the block in front instantly, [S]+[J] digs straight down.

@export_group("Mole Digging")
@export var dig_time: float = 0.16 ## seconds of pushing into dirt before it crumbles
@export var claw_damage: int = 1

func _init() -> void:
	form_id = "mole"
	display_name = "Mole"
	form_color = Color(0.55, 0.42, 0.36)
	collider_size = Vector2(20, 16)
	frame_size = Vector2i(28, 18)
	animations = {
		"idle": {"frames": 4, "fps": 6.0, "loop": true},
		"run": {"frames": 6, "fps": 12.0, "loop": true},
		"jump": {"frames": 4, "fps": 10.0, "loop": false},
		"fall": {"frames": 4, "fps": 10.0, "loop": true},
		"land": {"frames": 4, "fps": 12.0, "loop": false},
		"attack": {"frames": 4, "fps": 16.0, "loop": false},
		"hurt": {"frames": 4, "fps": 10.0, "loop": false},
		"dig": {"frames": 4, "fps": 16.0, "loop": true},
		"transform_intro": {"frames": 6, "fps": 8.0, "loop": false},
	}
	move_speed = 200.0
	acceleration = 1800.0
	friction = 1800.0
	jump_velocity = -360.0
	push_force = 0.0
	can_pick_up = false
	stamina_cost = 20.0
	max_hp = 5
	power = 1

func attack(player: CharacterBody2D) -> void:
	if player.has_method("perform_mole_dig"):
		player.perform_mole_dig()
