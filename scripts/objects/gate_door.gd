class_name GateDoor
extends StaticBody2D

## Solid door on land opened by an UnderwaterGate.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export var door_size: Vector2 = Vector2(24, 96)
@export var door_color: Color = Color(0.25, 0.55, 0.75)

var is_open: bool = false

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect

func _ready() -> void:
	if color_rect:
		color_rect.color = door_color
		color_rect.size = door_size
		color_rect.position = -door_size / 2.0
	if collision_shape and collision_shape.shape is RectangleShape2D:
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = door_size
	SpriteLoaderClass.apply_object_sprite(self, "gate_door", [color_rect], door_size, true)

func open() -> void:
	if is_open:
		return
	is_open = true
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	var tween = create_tween()
	tween.tween_property(self, "position:y", position.y - door_size.y, 0.35)
	tween.parallel().tween_property(self, "modulate:a", 0.25, 0.35)
