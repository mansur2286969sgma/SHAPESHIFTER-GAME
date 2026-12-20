class_name StoryScreen
extends Control

## Story slides: the intro (New Game) and the ending (after the Sky Ruins).
## Any key / click goes to the next slide, Esc skips. The ending finishes with
## run stats and credits, then returns to the village.

@export_enum("intro", "ending") var mode: String = "intro"

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const FormRegistryClass = preload("res://scripts/forms/form_registry.gd")
const FormWheelClass = preload("res://scripts/ui/form_wheel.gd")

# [background folder, sprites to show ([form, tint] pairs), text]
const INTRO := [
	["forest", [["human", ""], ["bear", ""], ["fox", ""], ["bird", ""]],
		"Long ago, the village of Mossvale lived in peace with the animal spirits."],
	["coast", [["bear", ""], ["fish", ""], ["tiger", ""]],
		"Every shifter could borrow their shapes: the strength of the Bear,\nthe speed of the Fox, the wings of the Bird."],
	["peak", [["human", "shadow"]],
		"Then the Shadow came. It stole the light of the spirits\nand hid in the ruins above the clouds."],
	["caves", [["human", ""]],
		"You are the last young shifter.\nFind the spirits, grow stronger and climb to the Sky Ruins."],
]
const ENDING := [
	["peak", [["human", "shadow"]],
		"The Shadow breaks apart into light.\nIt was only the spirits' fear, given a shape."],
	["forest", [["bear", ""], ["fox", ""], ["bird", ""], ["fish", ""], ["tiger", ""], ["mole", ""]],
		"The animal spirits are free again\nand they return to the forests, seas and mountains."],
	["coast", [["human", ""]],
		"Mossvale celebrates its shifter.\nBut the world is big, and there is always another shape to learn..."],
]

var _slides: Array = []
var _index: int = -1
var _bg: TextureRect
var _bg2: TextureRect
var _sprites: HBoxContainer
var _text: Label
var _hint: Label
var _busy: bool = false
var _done: bool = false
var _t: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slides = INTRO if mode == "intro" else ENDING
	var bgc := ColorRect.new()
	bgc.color = Color(0.03, 0.03, 0.06)
	bgc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bgc)
	_bg = _make_bg()
	_bg2 = _make_bg()
	_sprites = HBoxContainer.new()
	_sprites.alignment = BoxContainer.ALIGNMENT_CENTER
	_sprites.add_theme_constant_override("separation", 10)
	_sprites.anchor_left = 0.0
	_sprites.anchor_right = 1.0
	_sprites.offset_top = 92
	_sprites.offset_bottom = 156
	add_child(_sprites)
	var band := ColorRect.new()
	band.color = Color(0, 0, 0, 0.62)
	band.anchor_right = 1.0
	band.anchor_top = 1.0
	band.anchor_bottom = 1.0
	band.offset_top = -78
	add_child(band)
	_text = Label.new()
	_text.anchor_right = 1.0
	_text.anchor_top = 1.0
	_text.anchor_bottom = 1.0
	_text.offset_top = -74
	_text.offset_bottom = -18
	_text.offset_left = 20
	_text.offset_right = -20
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 10)
	_text.add_theme_color_override("font_color", Color(0.95, 0.93, 0.85))
	add_child(_text)
	_hint = Label.new()
	_hint.anchor_right = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -16
	_hint.offset_right = -8
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 6)
	_hint.add_theme_color_override("font_color", Color(0.6, 0.62, 0.7))
	_hint.text = "Any key: next   Esc: skip"
	add_child(_hint)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_music"):
		am.set_music("menu" if mode == "intro" else "level_complete")
	_next()

func _make_bg() -> TextureRect:
	var t := TextureRect.new()
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.modulate = Color(0.75, 0.75, 0.85, 1.0)
	add_child(t)
	return t

func _process(delta: float) -> void:
	_t += delta
	# gentle idle bob for the characters
	for i in _sprites.get_child_count():
		var c := _sprites.get_child(i) as Control
		if c:
			c.position.y = sin(_t * 2.0 + i * 0.9) * 2.0

func _unhandled_input(event: InputEvent) -> void:
	if _busy or _done:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("pause"):
		_finish()
	else:
		_next()

func _next() -> void:
	if _index >= 999:
		_finish()
		return
	_index += 1
	if _index >= _slides.size():
		if mode == "ending":
			_show_credits()
		else:
			_finish()
		return
	_busy = true
	var slide: Array = _slides[_index]
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.18 if _index > 0 else 0.0)
	tw.tween_callback(func(): _apply_slide(slide))
	tw.tween_property(self, "modulate:a", 1.0, 0.3)
	tw.tween_callback(func(): _busy = false)

func _apply_slide(slide: Array) -> void:
	var folder: String = slide[0]
	_bg.texture = SpriteLoaderClass.load_texture_safe("res://assets/backgrounds/%s/layer1.png" % folder)
	_bg2.texture = SpriteLoaderClass.load_texture_safe("res://assets/backgrounds/%s/layer2.png" % folder)
	for c in _sprites.get_children():
		c.queue_free()
	for spec in slide[1]:
		_sprites.add_child(_character(spec[0], spec[1]))
	_text.text = slide[2]
	_text.visible_ratio = 0.0
	var tw := create_tween()
	tw.tween_property(_text, "visible_ratio", 1.0, 0.9)

func _character(form_id: String, tint: String) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(48, 56)
	var forms: Dictionary = FormRegistryClass.create_all_forms()
	if not forms.has(form_id):
		return holder
	var r := TextureRect.new()
	r.texture = FormWheelClass.form_icon(forms[form_id])
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if tint == "shadow":
		r.modulate = Color(0.25, 0.1, 0.4, 1.0)
		holder.custom_minimum_size = Vector2(80, 64)
	holder.add_child(r)
	return holder

func _show_credits() -> void:
	_busy = true
	for c in _sprites.get_children():
		c.queue_free()
	var stars := 0
	var gems := 0
	var gems_total := 0
	var time_sum := 0.0
	for lid in GameState.LEVEL_ORDER:
		stars += GameState.get_best_stars(lid)
		gems += GameState.get_collected_for_level(lid).size()
		gems_total += int(GameState.LEVEL_TOTAL_COLLECTIBLES.get(lid, 0))
		time_sum += maxf(0.0, GameState.get_best_time(lid))
	var mins := int(time_sum) / 60
	var secs := int(time_sum) % 60
	var lines: Array = [
		tr("THE END"),
		"",
		tr("Stars: %d / %d") % [stars, GameState.LEVEL_ORDER.size() * 3],
		tr("Crystals: %d / %d") % [gems, gems_total],
		tr("Best times total: %d:%02d") % [mins, secs],
		tr("Achievements: %d / %d") % [GameState.achievements.size(), GameState.ACHIEVEMENTS.size()],
		"",
		tr("SHAPESHIFTER  —  made by Mansur"),
		tr("Thanks for playing!"),
		"",
		tr("New Game+ is now open in the main menu!"),
	]
	_text.offset_top = -250
	_text.text = "\n".join(lines)
	_text.visible_ratio = 1.0
	_text.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_text, "modulate:a", 1.0, 0.8)
	tw.tween_callback(func(): _busy = false)
	_hint.text = "Any key: back to the village"
	_index = 999

func _finish() -> void:
	if _done:
		return
	_done = true
	SceneLoader.change_scene(GameState.HUB_SCENE)
