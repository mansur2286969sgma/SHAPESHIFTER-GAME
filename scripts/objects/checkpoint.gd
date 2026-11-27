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
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		activate()

func activate() -> void:
	var was_active := is_active
	is_active = true
	_update_visuals()
	if not was_active:
		var am = get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_sfx"):
			am.play_sfx("checkpoint")
	checkpoint_activated.emit(global_position)

func _update_visuals() -> void:
	if beacon_rect:
		beacon_rect.color = Color(0.2, 0.9, 0.7, 1.0) if is_active else Color(0.4, 0.45, 0.5, 1.0)
	if label:
		label.text = "START / CHECKPOINT" if is_active else "CHECKPOINT"
	SpriteLoaderClass.apply_object_sprite(self, "checkpoint", [get_node_or_null("PoleRect"), beacon_rect], Vector2(24, 48))
