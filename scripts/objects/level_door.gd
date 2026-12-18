class_name LevelDoor
extends "res://scripts/objects/interactable.gd"

## Portal door in the Hub village that loads a level if unlocked.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export var level_id: String = "forest"
@export var door_title: String = "1. Forest"
@export var unlocked_color: Color = Color(0.25, 0.75, 0.45)
@export var locked_color: Color = Color(0.35, 0.35, 0.38)

var is_unlocked: bool = false

@onready var door_rect: ColorRect = $DoorRect
@onready var title_label: Label = $TitleLabel
@onready var status_label: Label = $StatusLabel

func _ready() -> void:
	super._ready()
	refresh_state()

func refresh_state() -> void:
	is_unlocked = GameState.is_level_unlocked(level_id)
	var is_completed = GameState.is_level_completed(level_id)
	
	if door_rect:
		door_rect.color = unlocked_color if is_unlocked else locked_color
	if title_label:
		title_label.text = door_title
	if status_label:
		if not is_unlocked:
			status_label.text = "Locked: complete the previous level"
			status_label.add_theme_color_override("font_color", Color(0.75, 0.4, 0.4))
		elif is_completed:
			status_label.text = GameState.stars_text(GameState.get_best_stars(level_id))
			status_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.55))
		else:
			status_label.text = "Unlocked"
			status_label.add_theme_color_override("font_color", Color(0.8, 0.95, 1.0))
	SpriteLoaderClass.apply_object_sprite(self, "door_unlocked" if is_unlocked else "door_locked", [get_node_or_null("FrameRect"), door_rect], Vector2(56, 84))

func get_prompt_text() -> String:
	if is_unlocked:
		return tr("[E] Enter %s") % tr(door_title)
	return "Locked"

func interact(player: Node2D) -> void:
	super.interact(player)
	if not is_unlocked:
		return
	if GameState.LEVEL_SCENES.has(level_id):
		GameState.current_level_id = level_id
		SceneLoader.change_scene(GameState.LEVEL_SCENES[level_id])
