class_name HintSign
extends Area2D

## Reusable gray-box sign that displays a text hint when the player is nearby (or always).

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export_multiline var hint_text: String = "Hint text here"
@export var always_visible: bool = false

@onready var label: Label = $Label

func _ready() -> void:
	if label:
		label.text = hint_text
		label.visible = always_visible
	SpriteLoaderClass.apply_object_sprite(self, "hint_sign", [get_node_or_null("Post"), get_node_or_null("Board")], Vector2(32, 36))
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and label:
		label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if not always_visible and body.is_in_group("player") and label:
		label.visible = false
