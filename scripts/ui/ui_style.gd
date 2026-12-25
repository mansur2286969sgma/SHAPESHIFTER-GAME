class_name UIStyle
extends RefCounted

## One look for the whole interface: wooden boards, parchment, two pixel fonts.
## install() puts it into the default theme; snap() keeps every text on the pixel grid
## (small font at 8, big font at 12 or 24), so letters are never blurry.
## Art: tools/art/ui_wood.py, fonts: tools/font/build_fonts.py.

const DIR := "res://assets/ui/"
const CREAM := Color("eadfbd")
const SAND := Color("b7a884")
const GOLD := Color("e8b860")
const DARK := Color("150d0c")
const INK := Color("2b1c18")

static var big: Font
static var small: Font

static func install(tree: SceneTree) -> void:
	if big != null:
		return
	big = _font("res://assets/fonts/big.ttf")
	small = _font("res://assets/fonts/small.ttf")
	small.fallbacks = [big]
	var rest := ThemeDB.fallback_font
	if rest:
		big.fallbacks = [rest]
	var t := ThemeDB.get_default_theme()
	t.default_font = big
	t.default_font_size = 12
	ThemeDB.fallback_font = big
	ThemeDB.fallback_font_size = 12
	for c in ["PanelContainer", "Panel"]:
		t.set_stylebox("panel", c, board())
	for c in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", c, button_box("button"))
		t.set_stylebox("hover", c, button_box("button_hover"))
		t.set_stylebox("pressed", c, button_box("button_on"))
		t.set_stylebox("hover_pressed", c, button_box("button_on"))
		t.set_stylebox("disabled", c, button_box("button_off"))
		t.set_stylebox("focus", c, button_box("focus"))
		t.set_color("font_color", c, CREAM)
		t.set_color("font_hover_color", c, Color("fff6da"))
		t.set_color("font_focus_color", c, Color("fff6da"))
		t.set_color("font_pressed_color", c, Color("fff6da"))
		t.set_color("font_hover_pressed_color", c, Color("fff6da"))
		t.set_color("font_disabled_color", c, Color("7d6a58"))
	for n in ["checked", "checked_disabled"]:
		t.set_icon(n, "CheckBox", tex("check"))
	for n in ["unchecked", "unchecked_disabled"]:
		t.set_icon(n, "CheckBox", tex("uncheck"))
	for n in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var none := StyleBoxEmpty.new()
		none.set_content_margin_all(2)
		t.set_stylebox(n, "CheckBox", none)
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(n, "CheckBox", CREAM)
	t.set_stylebox("focus", "CheckBox", button_box("focus"))
	t.set_color("font_color", "Label", CREAM)
	t.set_constant("line_spacing", "Label", 1)
	for c in ["VScrollBar", "HScrollBar"]:
		var track := StyleBoxFlat.new()
		track.bg_color = DARK
		track.set_content_margin_all(2)
		t.set_stylebox("scroll", c, track)
		var grab := StyleBoxFlat.new()
		grab.bg_color = Color("835a36")
		grab.set_content_margin_all(2)
		for n in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(n, c, grab)
	var groove := StyleBoxFlat.new()
	groove.bg_color = DARK
	groove.border_color = Color("835a36")
	groove.set_border_width_all(1)
	groove.content_margin_top = 3
	groove.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", groove)
	var full := StyleBoxFlat.new()
	full.bg_color = Color("9fb352")
	for n in ["grabber_area", "grabber_area_highlight"]:
		t.set_stylebox(n, "HSlider", full)
	var knob: Texture2D = tex("ring")
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(n, "HSlider", knob)
	tree.node_added.connect(_on_node)

static func _font(path: String) -> FontFile:
	var f := load(path) as FontFile
	f = f.duplicate() as FontFile
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.force_autohinter = false
	return f

static var _tex: Dictionary = {}

static func tex(id: String) -> Texture2D:
	if not _tex.has(id):   # kept here: a texture used only in _draw() must stay loaded
		_tex[id] = load(DIR + id + ".png")
	return _tex[id]

static func _on_node(n: Node) -> void:
	if n is Label or n is Button:
		_snap_later.call_deferred(n.get_instance_id())

## Size asked for -> [font, size on the pixel grid]
static func fit(size: int) -> Array:
	if size <= 8:
		return [small, 8]
	return [big, 12 if size < 16 else (24 if size < 30 else 36)]

static func _snap_later(id: int) -> void:
	var n := instance_from_id(id) as Control      # it may be gone by now
	if n:
		snap(n)

static func snap(n: Control) -> void:
	if not is_instance_valid(n) or not n.has_theme_font_size_override("font_size"):
		return
	var f := fit(n.get_theme_font_size("font_size"))
	n.add_theme_font_override("font", f[0])
	n.add_theme_font_size_override("font_size", f[1])
	if n.has_theme_constant_override("outline_size"):
		n.add_theme_constant_override("outline_size", mini(4, n.get_theme_constant("outline_size")))

static func _nine(id: String, edge: int, mx: float, my: float, tiled := true) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex(id)
	sb.set_texture_margin_all(edge)
	if tiled:
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.content_margin_left = mx
	sb.content_margin_right = mx
	sb.content_margin_top = my
	sb.content_margin_bottom = my
	return sb

## Dark planks in a wooden frame: windows and menus
static func board(mx := 10.0, my := 8.0) -> StyleBoxTexture:
	return _nine("board", 6, mx, my)

## A plain plank: hints and small notes
static func sign_board(mx := 10.0, my := 3.0) -> StyleBoxTexture:
	return _nine("sign", 6, mx, my)

static func button_box(id: String) -> StyleBoxTexture:
	return _nine(id, 2, 6, 2, false)

## Text for _draw(): snapped font with a dark outline. align as in draw_string.
static func draw_text(ci: CanvasItem, pos: Vector2, text: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var f := fit(size)
	var a := Color(DARK, col.a)
	for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)]:
		ci.draw_string(f[0], pos.round() + o, text, align, width, f[1], a)
	ci.draw_string(f[0], pos.round(), text, align, width, f[1], col)
