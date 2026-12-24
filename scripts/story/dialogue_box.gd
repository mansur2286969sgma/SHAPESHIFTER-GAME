class_name DialogueBox
extends CanvasLayer

## Talking heads: portrait, name, text that types itself. Attack / jump / interact shows
## the whole line, then goes on. Esc skips the talk. Usage:
##   await DialogueBox.say(self, [["woman", "Villager", "..."], ["hero", "You", "..."]])

signal finished()

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const CHARS_PER_SEC := 46.0

var lines: Array = []
var _i := -1
var _shown := 0.0
var _portrait: TextureRect
var _name: Label
var _text: Label
var _more: Label
var _done := false

static func say(host: Node, talk: Array) -> void:
	var d := DialogueBox.new()
	d.lines = talk
	host.add_child(d)
	await d.finished

func _ready() -> void:
	layer = 35
	add_to_group("dialogue")
	PlayerInput.locked = true
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", GamePopup.style(Color(0.06, 0.06, 0.1, 0.95), Color(0.85, 0.68, 0.36), 1, 6))
	panel.position = Vector2(50, 196)
	panel.custom_minimum_size = Vector2(380, 64)
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(52, 52)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(_portrait)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 1)
	row.add_child(vb)
	_name = GamePopup.label("", 8, Color(1.0, 0.85, 0.45))
	vb.add_child(_name)
	_text = GamePopup.label("", 9, Color(0.96, 0.95, 0.9))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.custom_minimum_size = Vector2(300, 32)
	vb.add_child(_text)
	_more = GamePopup.label("▼", 7, Color(1.0, 0.85, 0.45))
	_more.position = Vector2(412, 248)
	add_child(_more)
	_next()

func _next() -> void:
	_i += 1
	if _i >= lines.size():
		_finish()
		return
	var l: Array = lines[_i]
	_portrait.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/portraits/%s.png" % l[0])
	_name.text = l[1]
	_text.text = Settings.format_keys(tr(l[2]))
	_text.visible_characters = 0
	_shown = 0.0

func _process(delta: float) -> void:
	if _done:
		return
	var total := _text.get_total_character_count()
	if _text.visible_characters < total:
		var before := int(_shown)
		_shown += delta / maxf(0.05, Engine.time_scale) * CHARS_PER_SEC
		_text.visible_characters = mini(total, int(_shown))
		if int(_shown) / 4 != before / 4:
			AudioManager.play_sfx_pitch("ui_click", randf_range(1.3, 1.6), -20.0)
	_more.visible = _text.visible_characters >= total and fmod(Time.get_ticks_msec() / 1000.0, 0.7) < 0.45

func _input(event: InputEvent) -> void:
	if _done or get_tree().paused:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_finish()
	elif event.is_action_pressed("interact") or event.is_action_pressed("jump") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _text.visible_characters < _text.get_total_character_count():
			_shown = 9999.0
			_text.visible_characters = _text.get_total_character_count()
		else:
			_next()

func _finish() -> void:
	_done = true
	visible = false
	# unlock a moment later so the closing press is not also a jump or a strike
	await get_tree().create_timer(0.12, true, false, true).timeout
	PlayerInput.locked = false
	finished.emit()
	queue_free()

func _exit_tree() -> void:
	PlayerInput.locked = false
