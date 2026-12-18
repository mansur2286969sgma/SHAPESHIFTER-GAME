class_name ClimbableWall
extends StaticBody2D

## Wall surface that only the Tiger form can cling to and climb.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export var wall_size: Vector2 = Vector2(28, 180)
@export var wall_color: Color = Color(0.22, 0.45, 0.25)
@export var grip_color: Color = Color(0.4, 0.75, 0.35)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect
@onready var grip_stripe: ColorRect = $GripStripe

func _ready() -> void:
	add_to_group("climbable_walls")
	if color_rect:
		color_rect.color = wall_color
		color_rect.size = wall_size
		color_rect.position = -wall_size / 2.0
	if grip_stripe:
		grip_stripe.color = grip_color
		grip_stripe.size = Vector2(6, wall_size.y)
		grip_stripe.position = Vector2(-3, -wall_size.y / 2.0)
	if collision_shape and collision_shape.shape is RectangleShape2D:
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = wall_size
	SpriteLoaderClass.apply_object_sprite(self, "climbable_wall", [color_rect, grip_stripe], wall_size, true)
