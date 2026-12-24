class_name BaseForm
extends Resource

## Base class for all player forms.
## All forms export their stats so they can be tuned in the Godot inspector.

@export_group("Form Identity")
@export var form_id: String = "base"
@export var display_name: String = "Base"
@export var form_color: Color = Color.WHITE
@export var collider_size: Vector2 = Vector2(24, 48)
@export var frame_size: Vector2i = Vector2i(24, 32)
@export var animations: Dictionary = {}
## Another sprite folder than form_id (the bear of the rage chapter)
@export var sprite_folder: String = ""

@export_group("Movement Stats")
@export var move_speed: float = 240.0
@export var acceleration: float = 1400.0
@export var friction: float = 1600.0
@export var jump_velocity: float = -420.0
@export var push_force: float = 0.0

@export_group("Form Rules & Stamina")
@export var unlocked: bool = true
@export var can_pick_up: bool = false
@export var stamina_cost: float = 20.0

@export_group("Health & Strength")
## Max hearts in this form. Health is shared as a percentage: switching forms keeps the same %,
## so a big form simply has more hearts to lose.
@export var max_hp: int = 5
## Main attack damage (shown in the form wheel / loadout as "Strength")
@export var power: int = 1

## Called when form is switched to.
func on_enter(_player: CharacterBody2D) -> void:
	pass

## Called when form is switched away from.
func on_exit(_player: CharacterBody2D) -> void:
	pass

## Optional movement override. Return true if the form handles its own velocity/gravity.
func handle_movement(_player: CharacterBody2D, _delta: float) -> bool:
	return false

## Form primary attack (bound to J).
func attack(_player: CharacterBody2D) -> void:
	pass

## Form special action (RMB / K). Forms without their own special do a dodge dash.
func special_action(player: CharacterBody2D) -> void:
	if player.has_method("perform_generic_dash"):
		player.perform_generic_dash()

## Form dive action (bound to L).
func dive_action(_player: CharacterBody2D) -> void:
	pass
