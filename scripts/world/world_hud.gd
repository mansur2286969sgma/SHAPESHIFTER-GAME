class_name WorldHud
extends CanvasLayer

## Right side of the screen in the open world: day, wood and stone, what to do next,
## and the name of a place when the hero comes to it.

var quest := ""
var quest7 := ""                  # the dragons
var quest6 := ""                  # the hunt
var quest5 := ""                  # the blacksmith and the sword
var quest4 := ""                  # the winged man's
var quest3 := ""                  # the carpenter's errand
var quest2 := ""                  # a friend's errand
var quiet := false                # a hint is on the screen: the errand waits
var _box: Control
var _title: Label
var _pop := {"wood": 0.0, "stone": 0.0, "boards": 0.0}

func _ready() -> void:
	layer = 6
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.draw.connect(_paint)
	add_child(_box)
	_title = GamePopup.label("", 24, Color(1.0, 0.93, 0.72))
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_title.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.1))
	_title.add_theme_constant_override("outline_size", 4)
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 44
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.modulate.a = 0.0
	add_child(_title)

func _process(delta: float) -> void:
	for k in _pop:
		_pop[k] = maxf(0.0, _pop[k] - delta * 3.0)
	_box.queue_redraw()

func got(what: String) -> void:
	_pop[what] = 1.0

func place(text: String) -> void:
	_title.text = tr(text)
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 1.0, 0.4)
	tw.tween_interval(1.8)
	tw.tween_property(_title, "modulate:a", 0.0, 0.8)

func _paint() -> void:
	var w: Dictionary = GameState.world
	var more: bool = int(w["boards"]) > 0 or Sawmill.step_of() >= 5
	var r := Rect2(362, 29, 113, 36) if more else Rect2(396, 29, 79, 36)
	_box.draw_style_box(UIStyle.board(), r)
	# the sun or the moon moves over the board
	var t := float(w["clock"])
	var night := WorldSky.phase_at(t) == "night"
	_box.draw_rect(Rect2(402, 36, 7, 7), Color("c8d4f0") if night else Color("ffd873"))
	_box.draw_rect(Rect2(404, 34, 3, 11), Color("c8d4f0") if night else Color("ffd873"))
	if night:
		_box.draw_rect(Rect2(406, 36, 3, 4), Color("3a2a22"))
	UIStyle.draw_text(_box, Vector2(414, 44), tr("Day %d") % int(w["day"]), 8, UIStyle.CREAM)
	var x := 367.0 if more else 401.0
	for k in (["wood", "stone", "boards"] if more else ["wood", "stone"]):
		_box.draw_texture(CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/icon_%s.png" % k), Vector2(x, 48 - roundf(_pop[k] * 3.0)))
		UIStyle.draw_text(_box, Vector2(x + 16, 58), str(int(w[k])), 8, Color("fff2b0") if _pop[k] > 0.0 else UIStyle.CREAM)
		x += 35.0 if more else 37.0
	var y := 68.0
	for q in [[quest, "ffe6a8"], [quest2, "ffb49a"], [quest3, "c8e6a0"], [quest4, "bfe4ff"], [quest5, "e2d4ff"], [quest6, "ffc4d0"], [quest7, "8fd4ff"]]:
		if q[0] == "" or quiet:
			continue
		var t2 := Settings.format_keys(tr(q[0]))
		var width := UIStyle.small.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var r2 := Rect2(475.0 - width - 12.0, y, width + 12.0, 14)
		_box.draw_rect(r2, Color(UIStyle.DARK, 0.62))
		UIStyle.draw_text(_box, r2.position + Vector2(6, 10), t2, 8, Color(q[1]))
		y += 16.0
