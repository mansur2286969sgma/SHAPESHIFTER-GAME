class_name Collectible
extends Area2D

## Reusable level collectible (1..5) for Forest and future levels.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

signal collected(item: Node2D)

@export var collectible_id: String = ""
@export var collectible_color: Color = Color(0.25, 0.95, 0.75)
@export var collectible_size: Vector2 = Vector2(18, 18)
@export var enable_collect_sparkles: bool = true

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
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = collectible_size + Vector2(8, 8)
	
	SpriteLoaderClass.apply_object_sprite(self, "collectible", [color_rect], collectible_size)
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if is_collected:
		return
	if body.is_in_group("player"):
		is_collected = true
		if collision_shape:
			collision_shape.set_deferred("disabled", true)
		if enable_collect_sparkles and get_parent():
			ParticleBurstClass.spawn_at(get_parent(), global_position, 12, collectible_color, Color(1.0, 0.95, 0.45), 35.0, 105.0, 0.4, 3, -30.0)
		var am = get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_sfx"):
			am.play_sfx("collect")
		collected.emit(self)
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.15)
		tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
		tween.tween_callback(queue_free)

## Sharp Eye: a quick sparkle pulse that helps spot hidden collectibles
func reveal_shimmer() -> void:
	if is_collected or has_meta("_shimmering"):
		return
	set_meta("_shimmering", true)
	var tw = create_tween()
	tw.tween_property(self, "scale", Vector2(1.35, 1.35), 0.15)
	tw.parallel().tween_property(self, "modulate", Color(1.8, 1.8, 1.2), 0.15)
	tw.tween_property(self, "scale", Vector2.ONE, 0.3)
	tw.parallel().tween_property(self, "modulate", Color.WHITE, 0.3)
	tw.tween_callback(func(): remove_meta("_shimmering"))
