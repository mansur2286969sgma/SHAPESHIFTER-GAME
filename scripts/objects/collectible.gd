class_name Collectible
extends Area2D

## Reusable level collectible (1..5) for Forest and future levels.

signal collected(item: Node2D)

@export var collectible_id: String = ""
@export var collectible_color: Color = Color(0.25, 0.95, 0.75)
@export var collectible_size: Vector2 = Vector2(18, 18)

var is_collected: bool = false

@onready var color_rect: ColorRect = $ColorRect
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("collectibles")
	if collectible_id.is_empty():
		collectible_id = name
	if color_rect:
		color_rect.color = collectible_color
		color_rect.size = collectible_size
		color_rect.position = -collectible_size / 2.0
	if collision_shape and collision_shape.shape is RectangleShape2D:
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = collectible_size + Vector2(8, 8)
	
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if is_collected:
		return
	if body.is_in_group("player"):
		is_collected = true
		if collision_shape:
			collision_shape.set_deferred("disabled", true)
		collected.emit(self)
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.15)
		tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
		tween.tween_callback(queue_free)
