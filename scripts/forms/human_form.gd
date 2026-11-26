class_name HumanForm
extends "res://scripts/forms/base_form.gd"

## Human Form (Slot 1):
## Balanced platforming, melee punch, and ability to pick up sticks and stones.

@export_group("Human Combat")
@export var punch_damage_unarmed: int = 1
@export var punch_reach_unarmed: float = 26.0
@export var punch_cooldown: float = 0.25

func _init() -> void:
	form_id = "human"
	display_name = "Human"
	form_color = Color(0.25, 0.65, 0.95) # Cyan / Blue
	collider_size = Vector2(24, 48)
	move_speed = 240.0
	acceleration = 1400.0
	friction = 1600.0
	jump_velocity = -420.0
	push_force = 40.0
	can_pick_up = true
	stamina_cost = 15.0

func attack(player: CharacterBody2D) -> void:
	if player.has_method("perform_human_punch"):
		player.perform_human_punch()
