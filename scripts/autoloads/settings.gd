extends Node

## Player settings that live outside the save game (so "New Game" never resets them):
## volumes, fullscreen, screen shake and key bindings. Stored in user://settings.cfg.
## Also adds default gamepad bindings to every gameplay action.

const PATH := "user://settings.cfg"

## Actions that can be rebound in the Settings screen, with a readable name.
## Every action has two slots; each slot can be a keyboard key or a mouse button (wheel included).
const REBINDABLE: Array = [
	["move_left", "Move left"], ["move_right", "Move right"], ["move_up", "Up / fly up"], ["move_down", "Down / dive"],
	["jump", "Jump"], ["attack", "Attack"], ["dash", "Ability / dash"], ["dive_attack", "Heavy attack / Bird dive"],
	["block", "Block (hold)"], ["body_menu", "Body parts"], ["map", "World map"],
	["interact", "Pick up / talk"], ["form_wheel", "Form wheel (hold)"],
	["form_next", "Next form"], ["form_prev", "Previous form"],
	["weapon_1", "Weapon 1"], ["weapon_2", "Weapon 2"], ["weapon_3", "Weapon 3"],
	["transform_2", "Animal 1"], ["transform_3", "Animal 2"], ["transform_4", "Animal 3"], ["transform_1", "Back to human"],
	["pause", "Pause"],
]
const SLOTS := 2
const CONTROLS_VERSION := 5

## Gamepad defaults: [action, button index] or [action, axis, direction]
const PAD_DEFAULTS: Array = [
	["jump", JOY_BUTTON_A], ["attack", JOY_BUTTON_X], ["dash", JOY_BUTTON_B], ["interact", JOY_BUTTON_Y],
	["form_wheel", JOY_BUTTON_LEFT_SHOULDER], ["dive_attack", JOY_BUTTON_RIGHT_SHOULDER], ["block", JOY_BUTTON_LEFT_STICK], ["body_menu", JOY_BUTTON_RIGHT_STICK], ["pause", JOY_BUTTON_START],
	["move_left", JOY_BUTTON_DPAD_LEFT], ["move_right", JOY_BUTTON_DPAD_RIGHT], ["move_up", JOY_BUTTON_DPAD_UP], ["move_down", JOY_BUTTON_DPAD_DOWN],
	["restart", JOY_BUTTON_BACK],
]
const PAD_AXES: Array = [
	["move_left", JOY_AXIS_LEFT_X, -1.0], ["move_right", JOY_AXIS_LEFT_X, 1.0],
	["move_up", JOY_AXIS_LEFT_Y, -1.0], ["move_down", JOY_AXIS_LEFT_Y, 1.0],
	["form_next", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["form_prev", JOY_AXIS_TRIGGER_LEFT, 1.0],
]

var fullscreen: bool = false
## Speedrun timer in the HUD
var show_timer: bool = false
## Night lighting (CanvasModulate + 2D lights)
var lighting: bool = true
## Gamepad vibration
var vibration: bool = true
## Mini-games whose rules window the player has switched off (see GameIntro)
var skip_intros: Array = []
## Short tips on the wooden board
var show_tips := true
## "" = follow the system language (Russian if the OS is Russian, otherwise English)
var language: String = ""
var _default_keys: Dictionary = {}

func _ready() -> void:
	UIStyle.install(get_tree())
	_use_key_places()
	# Remember the project's default keyboard bindings (for "Reset")
	for a in REBINDABLE:
		_default_keys[a[0]] = _kbm_events(a[0])
	_add_gamepad_defaults()
	load_settings()
	apply_language()

## Keys are told apart by their place on the keyboard, not by the letter: with a Russian layout
## the browser says "Ф" instead of "A", and A / D would not work
func _use_key_places() -> void:
	for action in InputMap.get_actions():
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey and ev.physical_keycode != 0:
				ev.keycode = KEY_NONE

func _key_events(action: String) -> Array:
	var out: Array = []
	if InputMap.has_action(action):
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				out.append(ev.duplicate())
	return out

func _add_gamepad_defaults() -> void:
	for spec in PAD_DEFAULTS:
		if not InputMap.has_action(spec[0]):
			continue
		var ev := InputEventJoypadButton.new()
		ev.button_index = spec[1]
		InputMap.action_add_event(spec[0], ev)
	for spec in PAD_AXES:
		if not InputMap.has_action(spec[0]):
			continue
		var ev := InputEventJoypadMotion.new()
		ev.axis = spec[1]
		ev.axis_value = spec[2]
		InputMap.action_add_event(spec[0], ev)

## Keyboard + mouse events of an action, in slot order (gamepad events are left alone)
func _kbm_events(action: String) -> Array:
	var out: Array = []
	if InputMap.has_action(action):
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey or ev is InputEventMouseButton:
				out.append(ev.duplicate())
	return out

func _set_kbm_events(action: String, events: Array) -> void:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey or ev is InputEventMouseButton:
			InputMap.action_erase_event(action, ev)
	for ev in events:
		if ev != null:
			InputMap.action_add_event(action, ev)

## Readable name of one input event (keys and mouse buttons)
func event_text(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var code: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		return OS.get_keycode_string(code)
	if ev is InputEventMouseButton:
		match ev.button_index:
			MOUSE_BUTTON_LEFT:
				return tr("LMB")
			MOUSE_BUTTON_RIGHT:
				return tr("RMB")
			MOUSE_BUTTON_MIDDLE:
				return tr("MMB")
			MOUSE_BUTTON_WHEEL_UP:
				return tr("Wheel up")
			MOUSE_BUTTON_WHEEL_DOWN:
				return tr("Wheel down")
			MOUSE_BUTTON_XBUTTON1:
				return tr("Mouse 4")
			MOUSE_BUTTON_XBUTTON2:
				return tr("Mouse 5")
		return tr("Mouse %d") % ev.button_index
	return "-"

## Text of a binding slot (0 = first, 1 = second), "-" if empty
func binding_text(action: String, slot: int = 0) -> String:
	var evs := _kbm_events(action)
	return event_text(evs[slot]) if slot < evs.size() else "-"

## Primary binding of an action as text (kept for older callers)
func key_text(action: String) -> String:
	return binding_text(action, 0)

## Replace [J], [K], [E]... in hint texts with what the player actually has bound.
func format_keys(text: String) -> String:
	for spec in [["[J]", "attack"], ["[K]", "dash"], ["[L]", "dive_attack"], ["[E]", "interact"], ["[Q]", "form_wheel"], ["[S]", "move_down"], ["[Block]", "block"], ["[Body]", "body_menu"], ["[M]", "map"], ["[Weapon1]", "weapon_1"], ["[Animal1]", "transform_2"], ["[Animal2]", "transform_3"], ["[Animal3]", "transform_4"], ["[Space]", "jump"]]:
		if text.contains(spec[0]):
			text = text.replace(spec[0], "[%s]" % binding_text(spec[1], 0))
	return text

## Make a clean copy of a key / mouse event to store as a binding
func _clean_event(ev: InputEvent) -> InputEvent:
	if ev is InputEventKey:
		var k := InputEventKey.new()
		k.physical_keycode = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		return k
	if ev is InputEventMouseButton:
		var m := InputEventMouseButton.new()
		m.button_index = ev.button_index
		m.pressed = true
		return m
	return null

## Put a key or mouse button into a slot of an action
func rebind_slot(action: String, slot: int, ev: InputEvent) -> void:
	var clean := _clean_event(ev)
	if clean == null:
		return
	var evs := _kbm_events(action)
	while evs.size() <= slot:
		evs.append(null)
	evs[slot] = clean
	_set_kbm_events(action, evs.filter(func(e): return e != null))
	save_settings()

func clear_slot(action: String, slot: int) -> void:
	var evs := _kbm_events(action)
	if slot < evs.size():
		evs.remove_at(slot)
		_set_kbm_events(action, evs)
		save_settings()

## Old API: replace the primary binding
func rebind(action: String, key_event: InputEvent) -> void:
	rebind_slot(action, 0, key_event)

func reset_bindings() -> void:
	for a in REBINDABLE:
		var evs: Array = []
		for ev in _default_keys.get(a[0], []):
			evs.append(ev.duplicate())
		_set_kbm_events(a[0], evs)
	save_settings()

func _encode(ev: InputEvent) -> String:
	if ev is InputEventKey:
		return "k%d" % (ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode)
	if ev is InputEventMouseButton:
		return "m%d" % ev.button_index
	return ""

func _decode(code: String) -> InputEvent:
	if code.length() < 2:
		return null
	var n := int(code.substr(1))
	if code[0] == "k":
		var k := InputEventKey.new()
		k.physical_keycode = n
		return k
	if code[0] == "m":
		var m := InputEventMouseButton.new()
		m.button_index = n
		m.pressed = true
		return m
	return null

const LANGUAGES: Array = [["", "Auto"], ["en", "English"], ["ru", "Русский"]]

func apply_language() -> void:
	var loc := language
	if loc == "":
		loc = "en" if ChaseEdition.on() else "ru" if OS.get_locale_language() in ["ru", "kk", "uk", "be"] else "en"
	TranslationServer.set_locale(loc)

func set_language(code: String) -> void:
	language = code
	apply_language()
	save_settings()

func set_lighting(on: bool) -> void:
	lighting = on
	save_settings()

func set_vibration(on: bool) -> void:
	vibration = on
	save_settings()

## Short gamepad rumble (no-op without a gamepad or when vibration is off)
func rumble(weak: float, strong: float, duration: float) -> void:
	if not vibration:
		return
	for d in Input.get_connected_joypads():
		Input.start_joy_vibration(d, weak, strong, duration)

func set_show_timer(on: bool) -> void:
	show_timer = on
	save_settings()

func set_fullscreen(on: bool) -> void:
	fullscreen = on
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	save_settings()

func set_show_tips(on: bool) -> void:
	show_tips = on
	save_settings()

func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "music", GameState.music_volume)
	cf.set_value("audio", "sfx", GameState.sfx_volume)
	cf.set_value("video", "fullscreen", fullscreen)
	cf.set_value("video", "show_timer", show_timer)
	cf.set_value("video", "lighting", lighting)
	cf.set_value("input", "vibration", vibration)
	cf.set_value("input", "controls_v", CONTROLS_VERSION)
	cf.set_value("video", "reduce_shake", GameState.reduce_screen_shake)
	cf.set_value("general", "language", language)
	cf.set_value("general", "show_tips", show_tips)
	cf.set_value("general", "skip_intros", ",".join(skip_intros))
	for a in REBINDABLE:
		var codes: Array = []
		for ev in _kbm_events(a[0]):
			codes.append(_encode(ev))
		cf.set_value("bindings", a[0], ",".join(codes))
	cf.save(PATH)

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	GameState.music_volume = clampf(float(cf.get_value("audio", "music", GameState.music_volume)), 0.0, 1.0)
	GameState.sfx_volume = clampf(float(cf.get_value("audio", "sfx", GameState.sfx_volume)), 0.0, 1.0)
	GameState.reduce_screen_shake = bool(cf.get_value("video", "reduce_shake", false))
	language = str(cf.get_value("general", "language", ""))
	show_tips = bool(cf.get_value("general", "show_tips", true))
	skip_intros = Array(str(cf.get_value("general", "skip_intros", "")).split(",", false))
	var am = get_node_or_null("/root/AudioManager")
	if am:
		if am.has_method("set_music_volume"):
			am.set_music_volume(GameState.music_volume)
		if am.has_method("set_sfx_volume"):
			am.set_sfx_volume(GameState.sfx_volume)
	show_timer = bool(cf.get_value("video", "show_timer", false))
	lighting = bool(cf.get_value("video", "lighting", true))
	vibration = bool(cf.get_value("input", "vibration", true))
	if bool(cf.get_value("video", "fullscreen", false)):
		fullscreen = true
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if cf.has_section("bindings"):
		# v3: Shift = special, RMB = heavy attack. v4: the wheel moved to F, Q blocks.
		# v5: 1-3 draw weapons, 4-6 are the animals.
		# Actions whose default moved are reset once; every other saved key stays.
		var saved_v := int(cf.get_value("input", "controls_v", 1))
		var moved: Array = []
		if saved_v < 3:
			moved.append_array(["dash", "dive_attack"])
		if saved_v < 4:
			moved.append("form_wheel")
		if saved_v < 5:
			moved.append_array(["transform_1", "transform_2", "transform_3", "transform_4"])
		for action in cf.get_section_keys("bindings"):
			if not InputMap.has_action(action):
				continue
			if action in moved:
				continue
			var evs: Array = []
			for code in str(cf.get_value("bindings", action)).split(",", false):
				var ev := _decode(code)
				if ev:
					evs.append(ev)
			_set_kbm_events(action, evs)
	elif cf.has_section("keys"):
		# settings from older versions: only the primary keyboard key was stored
		for action in cf.get_section_keys("keys"):
			if not InputMap.has_action(action):
				continue
			var ev := InputEventKey.new()
			ev.physical_keycode = int(cf.get_value("keys", action))
			rebind_silent(action, ev)

func rebind_silent(action: String, key_event: InputEventKey) -> void:
	var keys := _key_events(action)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	InputMap.action_add_event(action, key_event)
	for i in range(1, keys.size()):
		InputMap.action_add_event(action, keys[i])
