class_name SettingsPanel
extends PanelContainer

## Settings screen (opened from the main menu): volumes, fullscreen, screen shake, key rebinding.
## Gamepad works out of the box (see Settings autoload for the default layout).

signal closed

var _waiting_action: String = ""
var _waiting_button: Button = null
var _buttons: Dictionary = {}

static func open(parent: Node) -> SettingsPanel:
	var p := SettingsPanel.new()
	parent.add_child(p)
	return p

func _ready() -> void:
	z_index = 20
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.09, 1.0)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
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
	var checks := HBoxContainer.new()
	checks.add_theme_constant_override("separation", 16)
	root.add_child(checks)
	for spec in [["Fullscreen", Settings.fullscreen, func(on): Settings.set_fullscreen(on)],
			["Reduce screen shake", GameState.reduce_screen_shake, func(on): GameState.set_reduce_screen_shake(on)],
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
	
	root.add_child(_title("KEYS  (click, then press a key)"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 92)
	root.add_child(scroll)
	var keys := GridContainer.new()
	keys.columns = 4
	keys.add_theme_constant_override("h_separation", 8)
	keys.add_theme_constant_override("v_separation", 1)
	scroll.add_child(keys)
	for a in Settings.REBINDABLE:
		keys.add_child(_label(a[1]))
		var b := _small_button(Settings.key_text(a[0]))
		b.custom_minimum_size = Vector2(70, 12)
		b.pressed.connect(_start_rebind.bind(a[0], b))
		keys.add_child(b)
		_buttons[a[0]] = b
	var pad := _label("Gamepad: stick/D-pad move, A jump, X attack, B special, Y pick up, LB form wheel, LT/RT switch form, RB bird dive, Start pause")
	pad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pad.custom_minimum_size = Vector2(400, 0)
	pad.add_theme_color_override("font_color", Color(0.7, 0.74, 0.82))
	root.add_child(pad)
	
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
	back.grab_focus()

func _title(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))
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

func _start_rebind(action: String, b: Button) -> void:
	if _waiting_button:
		_waiting_button.text = Settings.key_text(_waiting_action)
	_waiting_action = action
	_waiting_button = b
	b.text = "press a key..."

func _input(event: InputEvent) -> void:
	if _waiting_action.is_empty():
		if event.is_action_pressed("ui_cancel"):
			_close()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode != KEY_ESCAPE:
			Settings.rebind(_waiting_action, event)
		_waiting_button.text = Settings.key_text(_waiting_action)
		_waiting_action = ""
		_waiting_button = null
		get_viewport().set_input_as_handled()

func _refresh_keys() -> void:
	for a in _buttons:
		_buttons[a].text = Settings.key_text(a)

func _close() -> void:
	closed.emit()
	queue_free()
