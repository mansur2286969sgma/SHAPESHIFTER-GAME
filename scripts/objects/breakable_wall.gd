class_name BreakableWall
extends StaticBody2D

## A wall that blocks passages and can only be broken by the Bear's strong attack.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

@export_group("Wall Properties")
@export var wall_size: Vector2 = Vector2(24, 96)
@export var wall_color: Color = Color(0.55, 0.28, 0.22)
@export var enable_break_particles: bool = true
## Reinforced wall: the Bear needs the "Heavy Smash" upgrade to break it
@export var requires_heavy_smash: bool = false
## Hidden wall: shimmers for a Human with the "Sharp Eye" upgrade (auto-on if the node name contains "Secret")
@export var is_secret: bool = false
## Colour tint for variants (steel wall, thin ice, grate...). White = original look.
@export var tint: Color = Color.WHITE
## false = draw the plain coloured rectangle (wall_color) instead of the brick sprite
@export var use_sprite: bool = true

var is_broken: bool = false

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect
@onready var crack_visual: ColorRect = $CrackVisual
@onready var hint_label: Label = $HintLabel

func _ready() -> void:
	if is_secret or name.containsn("secret"):
		add_to_group("secrets")
	if requires_heavy_smash and use_sprite and tint == Color.WHITE:
		# Steel wall look (unless the level set its own look)
		use_sprite = false
		wall_color = Color(0.52, 0.57, 0.66)
	modulate = tint
	if color_rect:
		color_rect.color = wall_color
		color_rect.size = wall_size
		color_rect.position = -wall_size / 2.0
	if crack_visual:
		crack_visual.size = Vector2(6, wall_size.y * 0.7)
		crack_visual.position = Vector2(-3, -wall_size.y * 0.35)
	if collision_shape and collision_shape.shape is RectangleShape2D:
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = wall_size
	if hint_label:
		hint_label.visible = false
	if use_sprite:
		SpriteLoaderClass.apply_object_sprite(self, "breakable_wall", [color_rect, crack_visual], wall_size, true)
	elif crack_visual and wall_size.x > wall_size.y:
		# Horizontal plates (thin ice, grates): lay the crack along the plate
		crack_visual.size = Vector2(wall_size.x * 0.7, 3)
		crack_visual.position = Vector2(-wall_size.x * 0.35, -1.5)

## Called when an attack hits this wall. Returns true if the wall broke.
func try_break(can_break_walls: bool) -> bool:
	if is_broken:
		return false
	
	if can_break_walls:
		_break_wall()
		return true
	else:
		_show_need_bear_hint()
		return false

func _break_wall() -> void:
	is_broken = true
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if enable_break_particles and get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position, 14, wall_color, Color(0.85, 0.65, 0.45), 45.0, 145.0, 0.45, 4, 240.0)
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.parallel().tween_property(self, "scale", Vector2(1.2, 0.8), 0.2)
	tween.tween_callback(queue_free)

func _show_need_bear_hint() -> void:
	if color_rect:
		color_rect.color = Color(0.8, 0.4, 0.3)
		var flash = create_tween()
		flash.tween_property(color_rect, "color", wall_color, 0.15)
	
	show_hint("Need Bear!")

func show_hint(text: String) -> void:
	if hint_label:
		hint_label.text = text
		hint_label.visible = true
		hint_label.modulate.a = 1.0
		var tween = create_tween()
		tween.tween_interval(0.6)
		tween.tween_property(hint_label, "modulate:a", 0.0, 0.3)
		tween.tween_callback(func(): hint_label.visible = false)

## Sharp Eye: brief golden shimmer so the player notices the secret
func reveal_shimmer() -> void:
	if is_broken or has_meta("_shimmering"):
		return
	set_meta("_shimmering", true)
	var tw = create_tween()
	tw.tween_property(self, "modulate", Color(1.8, 1.6, 0.7), 0.15)
	tw.tween_property(self, "modulate", tint, 0.35)
	tw.tween_callback(func(): remove_meta("_shimmering"))
