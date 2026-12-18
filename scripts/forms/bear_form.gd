class_name BearForm
extends "res://scripts/forms/base_form.gd"

## Bear Form (Slot 2):
## Slow and heavy, high push force for heavy boxes, and strong smash attack.

@export_group("Bear Combat")
@export var smash_damage: int = 3
@export var smash_reach: float = 36.0
@export var smash_cooldown: float = 0.45

func _init() -> void:
	form_id = "bear"
	display_name = "Bear"
	form_color = Color(0.55, 0.35, 0.18) # Brown
	collider_size = Vector2(44, 44)
	frame_size = Vector2i(40, 36)
	animations = {
		"idle": {"frames": 4, "fps": 5.0, "loop": true},
		"run": {"frames": 6, "fps": 8.0, "loop": true},
		"jump": {"frames": 4, "fps": 8.0, "loop": false},
		"fall": {"frames": 4, "fps": 8.0, "loop": true},
		"land": {"frames": 4, "fps": 10.0, "loop": false},
		"attack": {"frames": 4, "fps": 10.0, "loop": false},
		"hurt": {"frames": 4, "fps": 10.0, "loop": false},
		"smash": {"frames": 5, "fps": 12.0, "loop": false},
		"push": {"frames": 4, "fps": 7.0, "loop": true},
		"transform_intro": {"frames": 6, "fps": 8.0, "loop": false},
	}
	move_speed = 150.0
	acceleration = 900.0
	friction = 1200.0
	jump_velocity = -350.0
	push_force = 250.0
	can_pick_up = false
	stamina_cost = 25.0
	max_hp = 8
	power = 3

func attack(player: CharacterBody2D) -> void:
	if player.has_method("perform_bear_smash"):
		player.perform_bear_smash()
