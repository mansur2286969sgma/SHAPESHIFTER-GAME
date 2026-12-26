class_name SettingsPanel
extends PanelContainer

## Settings screen (opened from the main menu): volumes, fullscreen, screen shake, key rebinding.
## Gamepad works out of the box (see Settings autoload for the default layout).

signal closed

var _waiting_action: String = ""
var _waiting_slot: int = 0
var _waiting_button: Button = null
var _wait_frames: int = 0
## "action:slot" -> Button
var _buttons: Dictionary = {}

static func open(parent: Node) -> SettingsPanel:
	var p := SettingsPanel.new()
	parent.add_child(p)
	return p

func _ready() -> void:
	z_index = 20
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := UIStyle.board(24, 10)
	add_theme_stylebox_override("panel", sb)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	add_child(root)
	root.add_child(_title("SETTINGS"))
	
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 2)
	root.add_child(grid)
	_slider_row(grid, "Music", GameState.music_volume, func(v): GameState.set_music_volume(v))
	_slider_row(grid, "Sound effects", GameState.sfx_volume, func(v): GameState.set_sfx_volume(v))
	var checks := GridContainer.new()
	checks.columns = 3
	checks.add_theme_constant_override("h_separation", 16)
	checks.add_theme_constant_override("v_separation", 0)
	root.add_child(checks)
	for spec in [["Fullscreen", Settings.fullscreen, func(on): Settings.set_fullscreen(on)],
			["Reduce screen shake", GameState.reduce_screen_shake, func(on): GameState.set_reduce_screen_shake(on)],
			["Tips", Settings.show_tips, func(on): Settings.set_show_tips(on)],
			["Speedrun timer", Settings.show_timer, func(on): Settings.set_show_timer(on)],
			["Night lighting", Settings.lighting, func(on): Settings.set_lighting(on)],
			["Gamepad vibration", Settings.vibration, func(on): Settings.set_vibration(on)]]:
		var c := CheckBox.new()
		c.text = spec[0]
		c.add_theme_font_size_override("font_size", 7)
		c.button_pressed = spec[1]
		c.toggled.connect(spec[2])
		checks.add_child(c)
	
	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 6)
	root.add_child(lang_row)
	lang_row.add_child(_label("Language"))
	var lang_group := ButtonGroup.new()
	for spec in Settings.LANGUAGES:
		var lb := _small_button(spec[1])
		lb.toggle_mode = true
		lb.button_group = lang_group
		lb.button_pressed = (Settings.language == spec[0])
		lb.custom_minimum_size = Vector2(50, 12)
		if spec[0] != "":
			lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var code: String = spec[0]
		lb.pressed.connect(func(): Settings.set_language(code))
		lang_row.add_child(lb)
	
	var how := _label("CONTROLS  (click a slot, then press a key or mouse button · Backspace clears · Esc cancels)")
	how.add_theme_color_override("font_color", UIStyle.GOLD)
	root.add_child(how)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 60)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var keys := GridContainer.new()
	keys.columns = 6
	keys.add_theme_constant_override("h_separation", 6)
	keys.add_theme_constant_override("v_separation", 1)
	scroll.add_child(keys)
	for a in Settings.REBINDABLE:
		var nl := _label(a[1])
		nl.custom_minimum_size = Vector2(84, 0)
		keys.add_child(nl)
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 2)
		for slot in Settings.SLOTS:
			var b := _small_button(Settings.binding_text(a[0], slot))
			b.custom_minimum_size = Vector2(48, 12)
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.pressed.connect(_start_rebind.bind(a[0], slot, b))
			pair.add_child(b)
			_buttons["%s:%d" % [a[0], slot]] = b
		keys.add_child(pair)
		keys.add_child(Control.new())
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	root.add_child(row)
	var reset := _small_button("Reset keys")
	reset.pressed.connect(func():
		Settings.reset_bindings()
		_refresh_keys())
	row.add_child(reset)
	var back := _small_button("Back")
	back.pressed.connect(_close)
	row.add_child(back)
	var pad := _label("")
	pad.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pad.text = Settings.format_keys(tr("Hold [Q] and point / scroll at an animal, release to transform. [Block] blocks, [Body] opens the body parts.  Gamepad: A jump, X attack, B ability, Y pick up, LB form wheel, LT/RT switch form, RB heavy attack, left stick press: block"))
	pad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pad.custom_minimum_size = Vector2(420, 0)
	pad.size_flags_horizontal = Control.SIZE_FILL
	pad.add_theme_color_override("font_color", UIStyle.SAND)
	pad.add_theme_font_size_override("font_size", 6)
	root.add_child(pad)
	
	back.grab_focus()

func _title(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", UIStyle.GOLD)
	return l

func _label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 7)
	return l

func _small_button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", 7)
	return b

func _slider_row(grid: GridContainer, name: String, value: float, cb: Callable) -> void:
	grid.add_child(_label(name))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(140, 10)
	s.value_changed.connect(cb)
	grid.add_child(s)

func _check_row(grid: GridContainer, name: String, value: bool, cb: Callable) -> void:
	grid.add_child(_label(name))
	var c := CheckBox.new()
	c.button_pressed = value
	c.toggled.connect(cb)
	grid.add_child(c)

func _start_rebind(action: String, slot: int, b: Button) -> void:
	if _waiting_button:
		_waiting_button.text = Settings.binding_text(_waiting_action, _waiting_slot)
	_waiting_action = action
	_waiting_slot = slot
	_waiting_button = b
	# ignore the click / Enter that opened the slot
	_wait_frames = 2
	b.text = tr("press...")

func _process(_delta: float) -> void:
	if _wait_frames > 0:
		_wait_frames -= 1

func _finish_rebind() -> void:
	_waiting_action = ""
	_waiting_button = null
	_refresh_keys()

func _input(event: InputEvent) -> void:
	if _waiting_action.is_empty():
		if event.is_action_pressed("ui_cancel"):
			_close()
			get_viewport().set_input_as_handled()
		return
	if _wait_frames > 0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.keycode == KEY_ESCAPE:
			_finish_rebind()
			return
		if event.keycode == KEY_BACKSPACE or event.keycode == KEY_DELETE:
			Settings.clear_slot(_waiting_action, _waiting_slot)
		else:
			Settings.rebind_slot(_waiting_action, _waiting_slot, event)
		_finish_rebind()
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		Settings.rebind_slot(_waiting_action, _waiting_slot, event)
		_finish_rebind()

func _refresh_keys() -> void:
	for k in _buttons:
		var parts: PackedStringArray = k.split(":")
		_buttons[k].text = Settings.binding_text(parts[0], int(parts[1]))

func _close() -> void:
	closed.emit()
	queue_free()
