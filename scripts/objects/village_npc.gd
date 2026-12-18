class_name VillageNPC
extends "res://scripts/objects/interactable.gd"

## Placeholder NPC square in the Hub village that shows a single line of dialogue.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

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
	var sf = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/villager", Vector2i(24, 32), {
		"idle": {"frames": 4, "fps": 5.0, "loop": true}
	})
	if sf != null:
		var aspr = AnimatedSprite2D.new()
		aspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		aspr.sprite_frames = sf
		add_child(aspr)
		aspr.play("idle")
		if body_rect:
			body_rect.visible = false

func get_prompt_text() -> String:
	return tr("[E] Talk to %s") % tr(npc_name)

func interact(player: Node2D) -> void:
	super.interact(player)
	dialogue_requested.emit(npc_name, dialogue_line)
