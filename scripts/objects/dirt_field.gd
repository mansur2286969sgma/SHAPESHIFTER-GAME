@tool
class_name DirtField
extends Node2D

## A rectangle of soft dirt made of 24x24 cells. Solid for everyone, but the Mole digs through it
## cell by cell. Cells come back when the level is reloaded.

const CELL := 24.0
const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export var field_size: Vector2 = Vector2(96, 72):
	set(v):
		field_size = v
		queue_redraw()

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var cols := maxi(1, int(round(field_size.x / CELL)))
	var rows := maxi(1, int(round(field_size.y / CELL)))
	var tex = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/dirt_block.png")
	for r in rows:
		for c in cols:
			var cell := DirtCell.new()
			cell.position = Vector2(-field_size.x * 0.5 + CELL * (c + 0.5), -field_size.y * 0.5 + CELL * (r + 0.5))
			cell.texture = tex
			cell.variant = (r * 7 + c * 3) % 4
			add_child(cell)

## Editor preview
func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-field_size * 0.5, field_size), Color(0.45, 0.3, 0.2, 0.7))
