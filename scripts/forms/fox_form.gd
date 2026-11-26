class_name FoxForm
extends "res://scripts/forms/base_form.gd"

## Fox Form (Slot 3):
## Fast and agile, small low-profile collider, horizontal dash (K).

@export_group("Fox Dash")
@export var dash_speed: float = 650.0
@export var dash_duration: float = 0.28
@export var dash_cooldown: float = 0.6
@export var bite_damage: int = 1

func _init() -> void:
	form_id = "fox"
	display_name = "Fox"
	form_color = Color(0.95, 0.45, 0.12) # Orange
	collider_size = Vector2(30, 20)
	move_speed = 360.0
	acceleration = 2200.0
	friction = 1800.0
	jump_velocity = -400.0
	push_force = 0.0
	can_pick_up = false
	stamina_cost = 25.0

func attack(player: CharacterBody2D) -> void:
	if player.has_method("perform_fox_bite"):
		player.perform_fox_bite()

func special_action(player: CharacterBody2D) -> void:
	if player.has_method("perform_fox_dash"):
		player.perform_fox_dash()
