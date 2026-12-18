class_name NoFlyZone
extends Area2D

const ZoneFXScript = preload("res://scripts/effects/zone_fx.gd")

## Trigger area where the Bird form cannot fly upward / stay airborne and falls.

@export var zone_size: Vector2 = Vector2(200, 140)
@export var zone_color: Color = Color(0.85, 0.2, 0.35, 0.16)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect
@onready var label: Label = $Label

func _ready() -> void:
	if color_rect:
		color_rect.color = zone_color
		color_rect.size = zone_size
		color_rect.position = -zone_size / 2.0
	if collision_shape and collision_shape.shape is RectangleShape2D:
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = zone_size
	if label:
		label.position = Vector2(-zone_size.x / 2.0, -zone_size.y / 2.0 - 20.0)
		label.size = Vector2(zone_size.x, 20.0)
	
	# Animated marker instead of a flat colour overlay + text
	if color_rect:
		color_rect.visible = false
	if label:
		label.visible = false
	var fx = ZoneFXScript.new()
	fx.kind = "wind"
	fx.zone_size = zone_size
	fx.color = Color(0.88, 0.94, 1.0, 0.4)
	add_child(fx)
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("set_in_no_fly_zone"):
		body.set_in_no_fly_zone(true)

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("set_in_no_fly_zone"):
		body.set_in_no_fly_zone(false)
