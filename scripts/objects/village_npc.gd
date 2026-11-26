class_name VillageNPC
extends "res://scripts/objects/interactable.gd"

## Placeholder NPC square in the Hub village that shows a single line of dialogue.

signal dialogue_requested(npc_name: String, line: String)

@export var npc_name: String = "Villager"
@export var npc_color: Color = Color(0.45, 0.7, 0.85)
@export_multiline var dialogue_line: String = "Welcome to the village!"

@onready var body_rect: ColorRect = $BodyRect
@onready var name_label: Label = $NameLabel

func _ready() -> void:
	super._ready()
	if body_rect:
		body_rect.color = npc_color
	if name_label:
		name_label.text = npc_name

func get_prompt_text() -> String:
	return "[E] Talk to " + npc_name

func interact(player: Node2D) -> void:
	super.interact(player)
	dialogue_requested.emit(npc_name, dialogue_line)
