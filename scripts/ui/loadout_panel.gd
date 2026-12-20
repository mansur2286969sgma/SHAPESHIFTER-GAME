class_name LoadoutPanel
extends CanvasLayer

## "Main animals" screen opened at the village totem.
## Slot 1 is always the Human; the player picks three animals for slots 2-4.
## Mouse: click a slot, then an animal. Keyboard/gamepad: arrows + Enter,
## or press 2/3/4 to choose the slot. E / Esc closes.

const FormRegistryClass = preload("res://scripts/forms/form_registry.gd")
const FormWheelClass = preload("res://scripts/ui/form_wheel.gd")

signal closed()

var active_slot: int = 2
var _root: Control
var _panel: PanelContainer
var _slot_row: HBoxContainer
var _grid: GridContainer
var _hint: Label
var _forms: Dictionary = {}
var _slot_buttons: Array = []
var _animal_buttons: Dictionary = {}
var _open: bool = false
var _skin_buttons: Dictionary = {}
var _skin_hint: Label

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_forms = FormRegistryClass.create_all_forms()
	_build()
	_root.visible = false
	GameState.quick_slots_changed.connect(func(_s): if _open: _refresh())

func is_open() -> bool:
	return _open

func open_panel() -> void:
	if _open:
		return
	_open = true
	active_slot = 2
	PlayerInput.locked = true
	_root.visible = true
	_refresh()
	var first = _animal_buttons.get(GameState.get_slot_form_id(active_slot))
	if first:
		first.grab_focus()

func close_panel() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	var fo := _root.get_viewport().gui_get_focus_owner()
	if fo:
		fo.release_focus()
	# Unlock a moment later so the closing key press doesn't reach the player.
	get_tree().create_timer(0.12, true, false, true).timeout.connect(func():
		if not _open:
			PlayerInput.locked = false)
	closed.emit()

func _exit_tree() -> void:
	if _open:
		PlayerInput.locked = false

func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		close_panel()
		get_viewport().set_input_as_handled()
		return
	for s in [2, 3, 4]:
		if event.is_action_pressed("transform_%d" % s):
			_set_active_slot(s)
			get_viewport().set_input_as_handled()
			return

func _build() -> void:
	_root = Control.new()
	_full_rect(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	_full_rect(dim)
	_root.add_child(dim)
	var cc := CenterContainer.new()
	_full_rect(cc)
	_root.add_child(cc)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(300, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.13, 0.96)
	sb.border_color = Color(0.95, 0.78, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	_panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_panel.add_child(vb)

	var title := Label.new()
	title.text = "Main animals"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Key 1 is always the Human. Choose animals for keys 2, 3 and 4."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 6)
	sub.add_theme_color_override("font_color", Color(0.78, 0.8, 0.88))
	vb.add_child(sub)

	_slot_row = HBoxContainer.new()
	_slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_slot_row.add_theme_constant_override("separation", 6)
	vb.add_child(_slot_row)
	for s in range(1, 5):
		var b := _make_card(Vector2(44, 48))
		b.focus_mode = Control.FOCUS_NONE
		var slot_idx := s
		if s > 1:
			b.pressed.connect(func(): _set_active_slot(slot_idx))
		else:
			b.disabled = true
		_slot_row.add_child(b)
		_slot_buttons.append(b)

	var sep := HSeparator.new()
	vb.add_child(sep)

	_grid = GridContainer.new()
	_grid.columns = maxi(1, FormRegistryClass.FORM_ORDER.size() - 1)
	_grid.add_theme_constant_override("h_separation", 3)
	_grid.add_theme_constant_override("v_separation", 4)
	var center := CenterContainer.new()
	center.add_child(_grid)
	vb.add_child(center)
	for fid in FormRegistryClass.FORM_ORDER:
		if fid == "human" or not _forms.has(fid):
			continue
		var b := _make_card(Vector2(36, 50))
		var form_id: String = fid
		b.pressed.connect(func(): _assign(form_id))
		_grid.add_child(b)
		_animal_buttons[fid] = b

	# Skins
	var skin_row := HBoxContainer.new()
	skin_row.alignment = BoxContainer.ALIGNMENT_CENTER
	skin_row.add_theme_constant_override("separation", 3)
	var sl := Label.new()
	sl.text = "Look:"
	sl.add_theme_font_size_override("font_size", 7)
	skin_row.add_child(sl)
	for id in GameState.SKINS:
		var skb := Button.new()
		skb.text = GameState.SKINS[id][0]
		skb.add_theme_font_size_override("font_size", 6)
		skb.custom_minimum_size = Vector2(40, 12)
		var sid: String = id
		skb.pressed.connect(func(): GameState.set_skin(sid); _refresh())
		skb.mouse_entered.connect(func(): _show_skin_hint(sid))
		skb.focus_entered.connect(func(): _show_skin_hint(sid))
		skin_row.add_child(skb)
		_skin_buttons[id] = skb
	vb.add_child(skin_row)
	_skin_hint = Label.new()
	_skin_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skin_hint.add_theme_font_size_override("font_size", 6)
	_skin_hint.add_theme_color_override("font_color", Color(0.95, 0.8, 0.5))
	vb.add_child(_skin_hint)

	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 6)
	_hint.add_theme_color_override("font_color", Color(0.7, 0.72, 0.8))
	vb.add_child(_hint)

	var close := Button.new()
	close.text = "Done"
	close.add_theme_font_size_override("font_size", 8)
	close.custom_minimum_size = Vector2(60, 14)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(close_panel)
	vb.add_child(close)

static func _full_rect(c: Control) -> void:
	c.anchor_left = 0.0
	c.anchor_top = 0.0
	c.anchor_right = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = 0.0
	c.offset_top = 0.0
	c.offset_right = 0.0
	c.offset_bottom = 0.0

## A button that holds an icon, a name and a small corner tag.
func _make_card(min_size: Vector2) -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_size
	b.clip_contents = true
	var vb := VBoxContainer.new()
	vb.name = "Box"
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 0)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vb)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(min_size.x - 6, min_size.y - 21)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(icon)
	var name_lbl := Label.new()
	name_lbl.name = "Name"
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 6)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(name_lbl)
	var stats := Label.new()
	stats.name = "Stats"
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 5)
	stats.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(stats)
	var tag := Label.new()
	tag.name = "Tag"
	tag.position = Vector2(3, 0)
	tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tag.add_theme_font_size_override("font_size", 7)
	tag.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	tag.add_theme_color_override("font_outline_color", Color.BLACK)
	tag.add_theme_constant_override("outline_size", 2)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tag)
	return b

func _fill_card(b: Button, form: Resource, tag_text: String) -> void:
	(b.get_node("Box/Icon") as TextureRect).texture = FormWheelClass.form_icon(form) if form else null
	(b.get_node("Box/Name") as Label).text = form.display_name if form else ""
	(b.get_node("Box/Stats") as Label).text = (tr("HP %d · STR %d") % [form.max_hp, form.power]) if form else ""
	(b.get_node("Tag") as Label).text = tag_text

func _style_card(b: Button, border: Color, width: int) -> void:
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.13, 0.15, 0.22) if state != "hover" else Color(0.2, 0.22, 0.32)
		if state == "focus":
			sb.bg_color = Color(0, 0, 0, 0)
			sb.draw_center = false
			sb.border_color = Color(1, 1, 1, 0.9)
			sb.set_border_width_all(1)
			sb.expand_margin_left = 1
			sb.expand_margin_right = 1
			sb.expand_margin_top = 1
			sb.expand_margin_bottom = 1
		else:
			sb.border_color = border
			sb.set_border_width_all(width)
		sb.set_corner_radius_all(4)
		b.add_theme_stylebox_override(state, sb)

func _set_active_slot(s: int) -> void:
	active_slot = clampi(s, 2, 4)
	_refresh()

func _assign(form_id: String) -> void:
	GameState.set_quick_slot(active_slot, form_id)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("ui_click")
	active_slot = 2 + ((active_slot - 2 + 1) % 3)
	_refresh()

func _refresh() -> void:
	for i in range(4):
		var s := i + 1
		var fid := GameState.get_slot_form_id(s)
		var b: Button = _slot_buttons[i]
		_fill_card(b, _forms.get(fid), str(s))
		var is_active := (s == active_slot)
		_style_card(b, Color(1.0, 0.82, 0.3) if is_active else Color(0.35, 0.38, 0.5), 2 if is_active else 1)
		b.modulate = Color(0.75, 0.75, 0.8) if s == 1 else Color.WHITE
	for fid in _animal_buttons:
		var b: Button = _animal_buttons[fid]
		var slot := GameState.quick_slots.find(fid)
		var tag := str(slot + 1) if slot > 0 else ""
		_fill_card(b, _forms[fid], tag)
		_style_card(b, Color(0.55, 0.85, 1.0) if slot > 0 else Color(0.3, 0.32, 0.42), 2 if slot > 0 else 1)
	if _hint:
		_hint.text = tr("Now choosing for key %d. Click an animal (or arrows + Enter).") % active_slot
	for id in _skin_buttons:
		var b: Button = _skin_buttons[id]
		var unlocked := GameState.is_skin_unlocked(id)
		b.disabled = not unlocked
		b.text = tr(GameState.SKINS[id][0])
		b.modulate = Color(1.0, 0.85, 0.4) if GameState.skin == id else Color.WHITE

func _show_skin_hint(id: String) -> void:
	if _skin_hint == null:
		return
	if GameState.is_skin_unlocked(id):
		_skin_hint.text = ""
	else:
		_skin_hint.text = tr("Locked: %s") % tr(GameState.SKINS[id][1])
