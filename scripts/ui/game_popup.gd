class_name GamePopup
extends CanvasLayer

## Small framed window over the paused game (body parts, test panel). Esc closes it.

var box: VBoxContainer
var close_action: String = ""
var _was_paused := false

func _enter_tree() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true

func _exit_tree() -> void:
	if not _was_paused:
		get_tree().paused = false

func build_frame(title: String, width: float) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", style(Color(0.07, 0.08, 0.13, 0.97), Color(0.95, 0.78, 0.35), 2, 8))
	cc.add_child(panel)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var t := label(title, 11, Color(1.0, 0.88, 0.5))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)

static func style(bg: Color, border: Color, width: int, margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(margin)
	return sb

static func label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

static func button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 7)
	for st in ["pressed", "hover_pressed"]:   # toggled on = gold frame
		b.add_theme_stylebox_override(st, style(Color(0.2, 0.18, 0.1), Color(1.0, 0.82, 0.3), 1, 3))
	b.pressed.connect(cb)
	return b

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or (close_action != "" and event.is_action_pressed(close_action)):
		get_viewport().set_input_as_handled()
		queue_free()
