class_name UnderwaterGate
extends Area2D

## Underwater lever/gate that only the Fish form can activate on touch.
## Opens a linked GateDoor on land and emits situation_changed("underwater_gate").

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

signal gate_activated(by_player: Node2D)

@export var target_door_path: NodePath

var is_activated: bool = false

@onready var color_rect: ColorRect = $ColorRect
@onready var label: Label = $Label

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	SpriteLoaderClass.apply_object_sprite(self, "underwater_gate", [color_rect], Vector2(28, 28))
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if is_activated:
		return
	if body.is_in_group("player") and "current_form" in body and body.current_form != null:
		if body.current_form.form_id == "fish":
			is_activated = true
			if color_rect:
				color_rect.color = Color(0.25, 1.0, 0.45, 1.0)
			if label:
				label.text = "GATE OPEN!"
			
			if not target_door_path.is_empty():
				var door = get_node_or_null(target_door_path)
				if door and door.has_method("open"):
					door.open()
			var am = get_node_or_null("/root/AudioManager")
			if am and am.has_method("play_sfx"):
				am.play_sfx("gate_open")
			
			if body.has_signal("situation_changed"):
				body.situation_changed.emit("underwater_gate")
			gate_activated.emit(body)
