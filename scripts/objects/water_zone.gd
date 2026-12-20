class_name WaterZone
extends Area2D

## Reusable water zone: deep water (sinking/swimming) or shallow water (walkable, no effect).

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export var is_deep: bool = true
@export var zone_size: Vector2 = Vector2(300, 120)
@export var deep_color: Color = Color(0.1, 0.32, 0.72, 0.48)
@export var shallow_color: Color = Color(0.22, 0.65, 0.85, 0.28)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect
@onready var label: Label = $Label

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	
	if color_rect:
		color_rect.color = deep_color if is_deep else shallow_color
		color_rect.size = zone_size
		color_rect.position = -zone_size / 2.0
	if collision_shape and collision_shape.shape is RectangleShape2D:
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = zone_size
	if label:
		label.visible = false
		label.text = "DEEP WATER" if is_deep else "SHALLOW WATER"
		label.position = Vector2(-zone_size.x / 2.0, -zone_size.y / 2.0 + 4.0)
		label.size = Vector2(zone_size.x, 20.0)
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	var spr = SpriteLoaderClass.apply_object_sprite(self, "water_deep" if is_deep else "water_shallow", [color_rect], zone_size, true)
	if spr:
		spr.modulate.a = 0.65
		spr.z_index = 5
	var fx := WaterSurfaceFX.new()
	fx.size = zone_size
	fx.deep = is_deep
	add_child(fx)

func _on_body_entered(body: Node2D) -> void:
	if is_deep and body.is_in_group("player") and body.has_method("set_in_deep_water"):
		body.set_in_deep_water(true)

func _on_body_exited(body: Node2D) -> void:
	if is_deep and body.is_in_group("player") and body.has_method("set_in_deep_water"):
		body.set_in_deep_water(false)
