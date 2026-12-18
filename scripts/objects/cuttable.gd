class_name Cuttable
extends StaticBody2D

## Reusable cuttable object (Bush, Rope, Net) that only the Tiger's claws can cut.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

signal cut()

enum CuttableType { BUSH, ROPE, NET }

@export var cuttable_type: CuttableType = CuttableType.BUSH
@export var object_size: Vector2 = Vector2(28, 72)
@export var target_object_path: NodePath
@export var enable_cut_particles: bool = true
## Metal chain: the Tiger needs the "Strong Claws" upgrade to cut it
@export var requires_strong_claws: bool = false

var is_cut: bool = false

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect
@onready var hint_label: Label = $HintLabel

func _ready() -> void:
	if name.containsn("secret"):
		add_to_group("secrets")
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
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = object_size
	if hint_label:
		hint_label.visible = false
	var cname = ["cuttable_bush", "cuttable_rope", "cuttable_net"][int(cuttable_type)]
	var spr = SpriteLoaderClass.apply_object_sprite(self, cname, [color_rect], object_size, true)
	if requires_strong_claws:
		# Chains look metallic
		modulate = Color(0.75, 0.8, 0.95)
		if color_rect:
			color_rect.color = Color(0.55, 0.58, 0.65)

func try_cut(can_cut: bool) -> bool:
	if is_cut:
		return false
	if not can_cut:
		_show_need_tiger_hint()
		return false
	
	is_cut = true
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if enable_cut_particles and get_parent():
		var pcol: Color = color_rect.color if color_rect else Color(0.75, 0.6, 0.35)
		ParticleBurstClass.spawn_at(get_parent(), global_position, 10, pcol, Color(0.95, 0.9, 0.7), 35.0, 110.0, 0.35, 3, 200.0)
	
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
	show_hint("Need Tiger!")

func show_hint(text: String) -> void:
	if hint_label:
		hint_label.text = text
		hint_label.visible = true
		hint_label.modulate.a = 1.0
		var tween = create_tween()
		tween.tween_interval(0.6)
		tween.tween_property(hint_label, "modulate:a", 0.0, 0.25)
		tween.tween_callback(func(): hint_label.visible = false)

func reveal_shimmer() -> void:
	if is_cut or has_meta("_shimmering"):
		return
	set_meta("_shimmering", true)
	var base := modulate
	var tw = create_tween()
	tw.tween_property(self, "modulate", Color(1.8, 1.6, 0.7), 0.15)
	tw.tween_property(self, "modulate", base, 0.35)
	tw.tween_callback(func(): remove_meta("_shimmering"))
