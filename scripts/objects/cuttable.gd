class_name Cuttable
extends StaticBody2D

## Reusable cuttable object (Bush, Rope, Net) that only the Tiger's claws can cut.

signal cut()

enum CuttableType { BUSH, ROPE, NET }

@export var cuttable_type: CuttableType = CuttableType.BUSH
@export var object_size: Vector2 = Vector2(28, 72)
@export var target_object_path: NodePath

var is_cut: bool = false

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect
@onready var hint_label: Label = $HintLabel

func _ready() -> void:
	# Bushes block player movement (layer 2); Ropes/Nets don't block walking (layer 16)
	if cuttable_type == CuttableType.BUSH:
		collision_layer = 2
	else:
		collision_layer = 16
	
	if color_rect:
		color_rect.size = object_size
		color_rect.position = -object_size / 2.0
		match cuttable_type:
			CuttableType.BUSH:
				color_rect.color = Color(0.25, 0.55, 0.22)
			CuttableType.ROPE:
				color_rect.color = Color(0.75, 0.6, 0.35)
			CuttableType.NET:
				color_rect.color = Color(0.65, 0.65, 0.5)
	
	if collision_shape and collision_shape.shape is RectangleShape2D:
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = object_size
	if hint_label:
		hint_label.visible = false

func try_cut(can_cut: bool) -> bool:
	if is_cut:
		return false
	if not can_cut:
		_show_need_tiger_hint()
		return false
	
	is_cut = true
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	if not target_object_path.is_empty():
		var target = get_node_or_null(target_object_path)
		if target and target.has_method("release_from_rope"):
			target.release_from_rope()
	
	cut.emit()
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	tween.tween_callback(queue_free)
	return true

func _show_need_tiger_hint() -> void:
	if hint_label:
		hint_label.text = "Need Tiger!"
		hint_label.visible = true
		hint_label.modulate.a = 1.0
		var tween = create_tween()
		tween.tween_interval(0.6)
		tween.tween_property(hint_label, "modulate:a", 0.0, 0.25)
		tween.tween_callback(func(): hint_label.visible = false)
