class_name Palette
extends RefCounted

## Loads the shared cartoon pixel-art palette from res://assets/palette.json.

const PALETTE_PATH: String = "res://assets/palette.json"
static var _colors: Dictionary = {}

static func get_color(color_name: String, fallback: Color = Color.WHITE) -> Color:
	if _colors.is_empty():
		_load_palette()
	return _colors.get(color_name, fallback)

static func _load_palette() -> void:
	if not FileAccess.file_exists(PALETTE_PATH):
		return
	var f = FileAccess.open(PALETTE_PATH, FileAccess.READ)
	if f == null:
		return
	var json = JSON.new()
	if json.parse(f.get_as_text()) == OK and json.data is Dictionary:
		for k in json.data:
			_colors[k] = Color.html(str(json.data[k]))
