class_name GoalFlag
extends Area2D

## End-of-level goal flag. Reaching it completes the test playground run.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

signal goal_reached()

var reached: bool = false

@onready var flag_rect: ColorRect = $FlagRect
@onready var label: Label = $Label

func _ready() -> void:
	SpriteLoaderClass.apply_object_sprite(self, "goal_flag", [get_node_or_null("PoleRect"), flag_rect], Vector2(32, 64))
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if reached:
		return
	if body.is_in_group("player"):
		reached = true
		if flag_rect:
			flag_rect.color = Color(0.2, 1.0, 0.4, 1.0)
		if label:
			label.text = "GOAL REACHED!"
			label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.4))
		var am = get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_sfx"):
			am.play_sfx("level_complete")
		if am and am.has_method("set_music_state"):
			am.set_music_state("level_complete")
		goal_reached.emit()
