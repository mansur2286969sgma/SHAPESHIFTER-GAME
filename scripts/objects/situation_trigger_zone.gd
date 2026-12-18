class_name SituationTriggerZone
extends Area2D

## Generic trigger zone that emits player.situation_changed(source_name)
## when a specific form enters (e.g. fish_underwater_tunnel, tiger_climb_ledge).

@export var required_form_id: String = "fish"
@export var source_name: String = "fish_underwater_tunnel"
@export var zone_size: Vector2 = Vector2(64, 64)
@export var one_shot: bool = true

var triggered: bool = false

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	if collision_shape and collision_shape.shape is RectangleShape2D:
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = zone_size
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if one_shot and triggered:
		return
	if body.is_in_group("player") and "current_form" in body and body.current_form != null:
		if required_form_id.is_empty() or body.current_form.form_id == required_form_id:
			triggered = true
			if body.has_signal("situation_changed"):
				body.situation_changed.emit(source_name)
