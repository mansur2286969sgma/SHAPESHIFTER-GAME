class_name Checkpoint
extends Area2D

## Respawn checkpoint marker.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

signal checkpoint_activated(pos: Vector2)

@export var is_active: bool = false

@onready var beacon_rect: ColorRect = $BeaconRect
@onready var label: Label = $Label

func _ready() -> void:
	_update_visuals()
	if label:
		label.visible = false
		label.add_theme_font_size_override("font_size", 8)
		label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
		label.add_theme_constant_override("outline_size", 3)
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		activate()

func activate() -> void:
	var was_active := is_active
	is_active = true
	_update_visuals()
	if not was_active:
		_flash_label()
		var am = get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_sfx"):
			am.play_sfx("checkpoint")
	checkpoint_activated.emit(global_position)

func _update_visuals() -> void:
	if beacon_rect:
		beacon_rect.color = Color(0.2, 0.9, 0.7, 1.0) if is_active else Color(0.4, 0.45, 0.5, 1.0)
	if label:
		label.text = "Checkpoint!"
	SpriteLoaderClass.apply_object_sprite(self, "checkpoint", [get_node_or_null("PoleRect"), beacon_rect], Vector2(24, 48))
	# Unlit checkpoints are dimmed so it's clear which ones you've reached
	modulate = Color.WHITE if is_active else Color(0.55, 0.58, 0.68)

func _flash_label() -> void:
	if not label:
		return
	label.visible = true
	label.modulate.a = 1.0
	var y0 := label.position.y
	var tw = create_tween()
	tw.tween_property(label, "position:y", y0 - 10.0, 0.9)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.tween_callback(func():
		label.visible = false
		label.position.y = y0)
