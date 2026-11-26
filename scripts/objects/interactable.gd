class_name Interactable
extends Area2D

## Reusable base class for all [E]-interactable objects in the hub (doors, NPCs, board).

signal interacted(by_player: Node2D)

@export var prompt_text: String = "[E] Interact"

@onready var prompt_label: Label = get_node_or_null("PromptLabel")

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	if prompt_label:
		prompt_label.visible = false
		prompt_label.text = prompt_text
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func interact(player: Node2D) -> void:
	interacted.emit(player)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and prompt_label:
		prompt_label.text = get_prompt_text()
		prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player") and prompt_label:
		prompt_label.visible = false

func get_prompt_text() -> String:
	return prompt_text
