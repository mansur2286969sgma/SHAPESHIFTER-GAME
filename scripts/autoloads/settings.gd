extends Node

## Player settings that live outside the save game (so "New Game" never resets them):
## volumes, fullscreen, screen shake and key bindings. Stored in user://settings.cfg.
## Also adds default gamepad bindings to every gameplay action.

const PATH := "user://settings.cfg"

## Actions that can be rebound in the Settings screen, with a readable name
const REBINDABLE: Array = [
	["move_left", "Move left"], ["move_right", "Move right"], ["move_up", "Up / fly up"], ["move_down", "Down / dive"],
	["jump", "Jump"], ["attack", "Attack"], ["dash", "Special (dash / throw / turbo)"], ["dive_attack", "Bird dive"],
	["interact", "Pick up / talk"], ["form_wheel", "Form wheel (hold)"],
	["transform_1", "Quick form 1"], ["transform_2", "Quick form 2"], ["transform_3", "Quick form 3"], ["transform_4", "Quick form 4"],
	["pause", "Pause"],
]

## Gamepad defaults: [action, button index] or [action, axis, direction]
const PAD_DEFAULTS: Array = [
	["jump", JOY_BUTTON_A], ["attack", JOY_BUTTON_X], ["dash", JOY_BUTTON_B], ["interact", JOY_BUTTON_Y],
	["form_wheel", JOY_BUTTON_LEFT_SHOULDER], ["dive_attack", JOY_BUTTON_RIGHT_SHOULDER], ["pause", JOY_BUTTON_START],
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
## "" = follow the system language (Russian if the OS is Russian, otherwise English)
var language: String = ""
var _default_keys: Dictionary = {}

func _ready() -> void:
	# Remember the project's default keyboard bindings (for "Reset")
	for a in REBINDABLE:
		_default_keys[a[0]] = _key_events(a[0])
	_add_gamepad_defaults()
	load_settings()
	apply_language()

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

## Primary keyboard key of an action, as text
func key_text(action: String) -> String:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var code: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
			return OS.get_keycode_string(code)
	return "-"

## Replace the PRIMARY keyboard key of an action (secondary keys like arrows stay)
func rebind(action: String, key_event: InputEventKey) -> void:
	var keys := _key_events(action)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	var primary := InputEventKey.new()
	primary.physical_keycode = key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
	InputMap.action_add_event(action, primary)
	for i in range(1, keys.size()):
		InputMap.action_add_event(action, keys[i])
	save_settings()

func reset_bindings() -> void:
	for a in REBINDABLE:
		for ev in InputMap.action_get_events(a[0]):
			if ev is InputEventKey:
				InputMap.action_erase_event(a[0], ev)
		for ev in _default_keys.get(a[0], []):
			InputMap.action_add_event(a[0], ev.duplicate())
	save_settings()

const LANGUAGES: Array = [["", "Auto"], ["en", "English"], ["ru", "Русский"]]

func apply_language() -> void:
	var loc := language
	if loc == "":
		loc = "ru" if OS.get_locale_language() in ["ru", "kk", "uk", "be"] else "en"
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

func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "music", GameState.music_volume)
	cf.set_value("audio", "sfx", GameState.sfx_volume)
	cf.set_value("video", "fullscreen", fullscreen)
	cf.set_value("video", "show_timer", show_timer)
	cf.set_value("video", "lighting", lighting)
	cf.set_value("input", "vibration", vibration)
	cf.set_value("video", "reduce_shake", GameState.reduce_screen_shake)
	cf.set_value("general", "language", language)
	for a in REBINDABLE:
		for ev in InputMap.action_get_events(a[0]):
			if ev is InputEventKey:
				cf.set_value("keys", a[0], ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode)
				break
	cf.save(PATH)

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	GameState.music_volume = clampf(float(cf.get_value("audio", "music", GameState.music_volume)), 0.0, 1.0)
	GameState.sfx_volume = clampf(float(cf.get_value("audio", "sfx", GameState.sfx_volume)), 0.0, 1.0)
	GameState.reduce_screen_shake = bool(cf.get_value("video", "reduce_shake", false))
	language = str(cf.get_value("general", "language", ""))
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
	if cf.has_section("keys"):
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
