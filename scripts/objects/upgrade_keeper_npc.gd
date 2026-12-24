class_name UpgradeKeeperNPC
extends "res://scripts/objects/interactable.gd"

## Hub NPC that opens the Form Upgrades panel on [E].

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

signal upgrades_requested()

@export var npc_name: String = "Upgrade Keeper"
@export var npc_color: Color = Color(0.85, 0.72, 0.3)

@onready var body_rect: ColorRect = $BodyRect
@onready var name_label: Label = $NameLabel

func _ready() -> void:
	super._ready()
	if body_rect:
		body_rect.color = npc_color
	if name_label:
		name_label.text = npc_name
	var sf = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/upgrade_keeper", Vector2i(48, 48), {
		"idle": {"frames": 4, "fps": 5.0, "loop": true}
	})
	if sf != null:
		var aspr = AnimatedSprite2D.new()
		aspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		aspr.sprite_frames = sf
		aspr.position.y = -7.0
		add_child(aspr)
		aspr.play("idle")
		if body_rect:
			body_rect.visible = false

func get_prompt_text() -> String:
	return "[E] Upgrades"

func interact(player: Node2D) -> void:
	super.interact(player)
	upgrades_requested.emit()
