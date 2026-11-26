class_name GoalFlag
extends Area2D

## End-of-level goal flag. Reaching it completes the test playground run.

signal goal_reached()

var reached: bool = false

@onready var flag_rect: ColorRect = $FlagRect
@onready var label: Label = $Label

func _ready() -> void:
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
		goal_reached.emit()
