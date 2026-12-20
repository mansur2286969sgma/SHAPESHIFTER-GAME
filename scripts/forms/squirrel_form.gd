class_name SquirrelForm
extends "res://scripts/forms/base_form.gd"

## Flying Squirrel: small and fragile, but HOLD JUMP in the air to glide.
## Gliding is not flying, so storm winds (No-Fly Zones) don't stop it.
## Upgrades: Long Glide (fall even slower, glide faster), Double Jump.

@export_group("Glide")
@export var glide_fall_speed: float = 60.0
@export var glide_speed: float = 210.0
@export var bite_damage: int = 1

func _init() -> void:
	form_id = "squirrel"
	display_name = "Squirrel"
	form_color = Color(0.62, 0.48, 0.36)
	collider_size = Vector2(18, 16)
	frame_size = Vector2i(24, 20)
	animations = {
		"idle": {"frames": 4, "fps": 7.0, "loop": true},
		"run": {"frames": 6, "fps": 13.0, "loop": true},
		"jump": {"frames": 4, "fps": 10.0, "loop": false},
		"fall": {"frames": 4, "fps": 10.0, "loop": true},
		"land": {"frames": 4, "fps": 12.0, "loop": false},
		"attack": {"frames": 4, "fps": 14.0, "loop": false},
		"hurt": {"frames": 4, "fps": 10.0, "loop": false},
		"glide": {"frames": 4, "fps": 8.0, "loop": true},
		"transform_intro": {"frames": 6, "fps": 8.0, "loop": false},
	}
	move_speed = 290.0
	acceleration = 2000.0
	friction = 1700.0
	jump_velocity = -440.0
	push_force = 0.0
	can_pick_up = false
	stamina_cost = 15.0
	max_hp = 3
	power = 1

func attack(player: CharacterBody2D) -> void:
	if player.has_method("perform_squirrel_bite"):
		player.perform_squirrel_bite()
