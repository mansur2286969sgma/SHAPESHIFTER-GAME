class_name ChoiceBox
extends CanvasLayer

## A question with a few answers: up / down or the mouse, then Attack / interact.
##   var i: int = await ChoiceBox.ask(self, "Question?", ["a", "b"])

signal picked(index: int)

var _buttons: Array = []

static func ask(host: Node, question: String, answers: Array) -> int:
	var c := ChoiceBox.new()
	host.add_child(c)
	c._build(question, answers)
	var i: int = await c.picked
	return i

func _build(question: String, answers: Array) -> void:
	layer = 36
	add_to_group("dialogue")
	PlayerInput.locked = true
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.board(12, 8))
	panel.custom_minimum_size = Vector2(330, 0)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.offset_top = 90
	add_child(cc)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)
	var q := GamePopup.label(question, 12, Color("ffd873"))
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(q)
	for i in answers.size():
		var b := GamePopup.button(answers[i], func(): _pick(i))
		b.add_theme_font_size_override("font_size", 8)
		b.custom_minimum_size = Vector2(300, 18)
		vb.add_child(b)
		_buttons.append(b)
	# a press that closed the talk must not choose an answer
	await get_tree().create_timer(0.25).timeout
	if _buttons.size() > 0 and is_instance_valid(_buttons[0]):
		_buttons[0].grab_focus()

func _pick(i: int) -> void:
	AudioManager.play_sfx("ui_click")
	visible = false
	picked.emit(i)
	queue_free()

func _input(e: InputEvent) -> void:
	var f := get_viewport().gui_get_focus_owner()
	if e.is_action_pressed("interact") and f in _buttons:
		get_viewport().set_input_as_handled()
		f.pressed.emit()
	elif (e.is_action_pressed("move_down") or e.is_action_pressed("move_up")) and f in _buttons:
		var i := _buttons.find(f) + (1 if e.is_action_pressed("move_down") else -1)
		_buttons[posmod(i, _buttons.size())].grab_focus()
		get_viewport().set_input_as_handled()
