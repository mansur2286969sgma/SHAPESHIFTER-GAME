class_name GameIntro
extends CanvasLayer

## The window before a mini-game: what to do, which keys, a small picture. Then 3, 2, 1.
## A game calls it from _ready:  GameIntro.before(self, "hammer")
## The game stands still until the count is over. "Don't show again" is remembered in the
## settings; while the count runs [E] opens the window anyway.

## [key, text]. Keys are action names; "" = only a line of text
const GAMES := {
	"hammer": {"title": "The hammer", "goal": "Drive the nail in. Six blows, the last one is the biggest.",
		"rows": [["attack", "Strike when the big ring touches the small one"], ["", "Too early or too late is a miss. Four good blows are enough"]]},
	"breath": {"title": "Breathe together", "goal": "Calm the beast: breathe at the same time.",
		"rows": [["block", "Press when the big ring meets the small one"], ["", "Four good breaths out of six are enough"]]},
	"pull": {"title": "The sword in the stone", "goal": "Not by strength. Pull each time the stone breathes out.",
		"rows": [["attack", "Press when the big ring meets the small one"], ["", "Four good pulls out of six are enough"]]},
	"saw": {"title": "A saw for two", "goal": "Pull the saw in turns: you, then the carpenter.",
		"rows": [["move_left", "When the light is on the left, press as the ring closes"], ["move_right", "When the light is on the right, press as the ring closes"], ["", "You can't lose. A mistake only makes it slower"]]},
	"arm": {"title": "Arm wrestling", "goal": "Push his hand down to the table before he pushes yours.",
		"rows": [["attack", "Press when the white line is on green: you push"], ["block", "Hold when \"!\" appears: he is about to jerk"], ["", "While you hold, you can't push, and the arm gets tired (blue line)"]]},
	"axe": {"title": "Axe throwing", "goal": "Three axes each. Closer to the middle means more points.",
		"rows": [["attack", "1. Power: stop the bar on green"], ["attack", "2. Arc: stop the line when it points at green"], ["attack", "3. Aim: the cross shakes, throw when it is in the middle"], ["move", "Move the cross with the keys or the mouse"]]},
	"brew": {"title": "Cooking the medicine", "goal": "Put three herbs in the pot in the right order and boil each of them.",
		"rows": [["move", "Choose a herb"], ["attack", "Throw it into the pot"], ["attack", "Then tap again and again: keep the line on green until the side bar is full"], ["", "Order: first what cools, then what warms, then what binds"]]},
	# alone, from memory: the window must not give the order away
	"serum": {"title": "The serum", "goal": "Put three herbs in the pot in the right order and boil each of them.",
		"rows": [["move", "Choose a herb"], ["attack", "Throw it into the pot"], ["attack", "Then tap again and again: keep the line on green until the side bar is full"], ["", "Nobody will tell you the order. Remember the lesson"]]},
}

var id := ""
var game: Node
var _mode := Node.PROCESS_MODE_INHERIT
var _t := 0.0
var _count := -1.0                    # < 0: the window is open
var _again: CheckBox
var _panel: Control
var _pic: Control
var _num: Control

static func before(g: Node, what: String) -> void:
	var i := GameIntro.new()
	i._mode = g.process_mode
	# the whole game sleeps, its keys too: a click on "Start" is not a blow
	i.process_mode = Node.PROCESS_MODE_PAUSABLE
	g.process_mode = Node.PROCESS_MODE_DISABLED
	i.id = what
	i.game = g
	g.add_child.call_deferred(i)
	var k := SkipKey.new()
	k.game = g
	k.process_mode = Node.PROCESS_MODE_PAUSABLE
	g.add_child.call_deferred(k)

func _ready() -> void:
	layer = 60
	PlayerInput.locked = true
	_num = Control.new()
	_num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_num.draw.connect(_draw_count)
	add_child(_num)
	if id in Settings.skip_intros:
		_count = 1.8
	else:
		_open()

## What the game gives when it is skipped: fair work, nothing more
static func skip(g: Node) -> void:
	var fair = 0
	if g is RhythmGame:
		fair = RhythmGame.NEED
	elif g is SawGame:
		fair = 10
	elif g is ArmGame:
		fair = false
	elif g is AxeGame:
		fair = -1
	PlayerInput.locked = false
	g.finished.emit(fair)
	g.queue_free()


## In the corner of every small game: a key that does the work for you
class SkipKey extends CanvasLayer:
	var game: Node
	var _used := false

	func _ready() -> void:
		layer = 61
		var l := GamePopup.label("[Backspace] skip", 8, Color(1, 1, 1, 0.75))
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
		l.add_theme_constant_override("outline_size", 4)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		l.offset_left = -110.0
		l.offset_right = -8.0
		l.offset_top = -18.0
		l.offset_bottom = -6.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(l)

	func _input(e: InputEvent) -> void:
		if _used or not is_instance_valid(game):
			return
		if (e is InputEventKey and e.pressed and e.keycode == KEY_BACKSPACE) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_BACK):
			_used = true
			get_viewport().set_input_as_handled()
			GameIntro.skip(game)


func _open() -> void:
	_count = -1.0
	_t = 0.0
	var spec: Dictionary = GAMES[id]
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.03, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(cc)
	var board := PanelContainer.new()
	board.custom_minimum_size = Vector2(372, 0)
	board.add_theme_stylebox_override("panel", UIStyle.board(14, 10))
	cc.add_child(board)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	board.add_child(vb)
	for l in [[spec["title"], 12, Color("ffd873")], [spec["goal"], 8, UIStyle.CREAM]]:
		var t := GamePopup.label(l[0], l[1], l[2])
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(340, 0)
		vb.add_child(t)
	_pic = Control.new()
	_pic.custom_minimum_size = Vector2(340, 58)
	_pic.draw.connect(_draw_picture)
	vb.add_child(_pic)
	for r in spec["rows"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vb.add_child(row)
		row.add_child(_key(r[0]))
		var t := GamePopup.label(r[1], 8, UIStyle.CREAM if r[0] != "" else Color("c8b8a0"))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(t)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14)
	vb.add_child(foot)
	_again = CheckBox.new()
	_again.text = "Don't show again"
	_again.add_theme_font_size_override("font_size", 8)
	_again.button_pressed = id in Settings.skip_intros
	_again.focus_mode = Control.FOCUS_NONE
	foot.add_child(_again)
	var no := GamePopup.button("Skip", func(): GameIntro.skip(game))
	no.custom_minimum_size = Vector2(70, 18)
	no.focus_mode = Control.FOCUS_NONE
	foot.add_child(no)
	var go := GamePopup.button("Start", _start)
	go.custom_minimum_size = Vector2(84, 18)
	go.focus_mode = Control.FOCUS_NONE
	foot.add_child(go)

## A key cap with what the player really has bound
func _key(action: String) -> Control:
	var text := ""
	if action == "move":
		text = "%s %s" % [Settings.binding_text("move_left"), Settings.binding_text("move_right")]
	elif action != "":
		text = Settings.binding_text(action)
	var c := Control.new()
	c.custom_minimum_size = Vector2(46, 17)
	c.draw.connect(func():
		if text == "":
			c.draw_circle(Vector2(38, 8), 2.0, Color("c8b8a0"))
			return
		c.draw_rect(Rect2(0, 0, 46, 17), Color("1c1218"))
		c.draw_rect(Rect2(1, 1, 44, 13), Color("e8dcc0"))
		c.draw_rect(Rect2(1, 14, 44, 2), Color("a8987c"))
		var f := UIStyle.fit(8)          # no outline: dark letters on a light key
		c.draw_string(f[0], Vector2(0, 11), text, HORIZONTAL_ALIGNMENT_CENTER, 46, f[1], Color("3a2430")))
	return c

func _start() -> void:
	if _count >= 0.0 or _panel == null:
		return
	if _again.button_pressed != (id in Settings.skip_intros):
		if _again.button_pressed:
			Settings.skip_intros.append(id)
		else:
			Settings.skip_intros.erase(id)
		Settings.save_settings()
	AudioManager.play_sfx("ui_click")
	_panel.queue_free()
	_panel = null
	_count = 1.8
	_t = 0.0

func _process(delta: float) -> void:
	_t += delta
	if _count < 0.0:
		if _pic:
			_pic.queue_redraw()
		return
	var before_n := ceili(_count / 0.6)
	_count -= delta
	_num.queue_redraw()
	if ceili(_count / 0.6) != before_n and _count > 0.0:
		AudioManager.play_sfx_pitch("ui_click", 1.0, 0.0)
	if _count <= 0.0:
		set_process(false)
		if is_instance_valid(game):
			game.process_mode = _mode
		queue_free()

func _input(e: InputEvent) -> void:
	if _count < 0.0:
		# not at once: someone who taps [E] through a talk must not close this unread
		if _t > 0.8 and not e.is_echo() and (e.is_action_pressed("interact") or e.is_action_pressed("jump") or e.is_action_pressed("ui_accept")):
			get_viewport().set_input_as_handled()
			_start()
	elif _t > 0.6 and _count > 0.0 and e.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_open()

func _draw_count() -> void:
	if _count < 0.0:
		return
	var n := ceili(_count / 0.6)
	var k := fposmod(_count, 0.6) / 0.6
	_num.draw_circle(Vector2(240, 135), 30.0 + 6.0 * k, Color(0.08, 0.05, 0.07, 0.85))
	UIStyle.draw_text(_num, Vector2(190, 144), str(maxi(1, n)), 24, Color("ffd873"), HORIZONTAL_ALIGNMENT_CENTER, 100)
	UIStyle.draw_text(_num, Vector2(120, 190), Settings.format_keys(tr("[E] how to play")), 8, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 240)

# ------------------------------------------------------------------ the pictures: they move and show the right moment

func _word(x: float, y: float, text: String, col: Color, w := 90.0) -> void:
	UIStyle.draw_text(_pic, Vector2(x - w * 0.5, y), tr(text), 8, col, HORIZONTAL_ALIGNMENT_CENTER, w)

func _bar(x: float, y: float, w: float, zone: float) -> void:
	_pic.draw_rect(Rect2(x - 1, y - 1, w + 2, 12), Color("1c1218"))
	_pic.draw_rect(Rect2(x, y, w, 10), Color("4a3034"))
	_pic.draw_rect(Rect2(x + w * (0.5 - zone * 0.5), y, w * zone, 10), Color("6fae52"))

func _draw_picture() -> void:
	var good := Color("9be07a")
	var bad := Color("ff8a7a")
	match id:
		"hammer", "breath", "saw", "pull":
			for i in 3:
				var c := Vector2(70 + i * 100, 24)
				var r: float = [22.0, 11.0, 5.0][i]
				_pic.draw_circle(c, 11.0, Color("3a2630"))
				_pic.draw_arc(c, 11.0, 0.0, TAU, 28, Color("fff2d8"), 2.0)
				_pic.draw_arc(c, r, 0.0, TAU, 32, good if i == 1 else Color("ffd873"), 3.0 if i == 1 else 2.0)
				_word(c.x, 55, ["Early", "Now!", "Late"][i], good if i == 1 else bad)
				if i == 1 and fmod(_t, 0.9) < 0.45:
					_pic.draw_arc(c, 15.0, 0.0, TAU, 32, Color(good, 0.5), 2.0)
		"arm":
			_bar(40, 14, 130, 0.26)
			var x := 105.0 + sin(_t * 2.4) * 63.0
			_pic.draw_rect(Rect2(x - 1, 10, 3, 18), Color("fff2d8"))
			var on := absf(x - 105.0) < 16.0
			_word(105, 46, "Press now!" if on else "Wait...", good if on else bad)
			var warn := fmod(_t, 2.2) < 1.3
			if warn:
				_pic.draw_rect(Rect2(252, 6, 7, 16), Color("ff6a4a"))
				_pic.draw_rect(Rect2(252, 25, 7, 6), Color("ff6a4a"))
			_word(256, 46, "Hold the block!" if warn else "Let go", bad if warn else good, 120)
		"axe":
			for i in 3:
				var x := 60.0 + i * 110.0
				_word(x, 55, ["Power", "Arc", "Aim"][i], UIStyle.CREAM)
				if i == 0:
					_pic.draw_rect(Rect2(x - 36, 18, 72, 10), Color("3a2630"))
					_pic.draw_rect(Rect2(x + 12, 18, 10, 10), Color("6fae52"))
					_pic.draw_rect(Rect2(x - 36, 20, 72 * (0.5 - 0.5 * cos(_t * 2.6)), 6), Color("e0a84a"))
				elif i == 1:
					var a := sin(_t * 2.2) * 14.0
					_pic.draw_line(Vector2(x - 34, 26), Vector2(x + 26, 26 - a), good if absf(a) < 3.0 else Color("7df0ff"), 2.0)
					_pic.draw_rect(Rect2(x + 28, 22, 8, 8), Color("6fae52"))
				else:
					for r in [[18.0, "c9a06a"], [12.0, "a8503c"], [5.0, "f2cf6b"]]:
						_pic.draw_circle(Vector2(x, 23), r[0], Color(r[1]))
					var c := Vector2(x + sin(_t * 2.7) * 10.0, 23 + cos(_t * 2.1) * 8.0)
					_pic.draw_arc(c, 5.0, 0.0, TAU, 16, good if c.distance_to(Vector2(x, 23)) < 4.0 else Color.WHITE, 2.0)
		"brew", "serum":
			var secret := id == "serum"
			for i in 3:
				var x := 44.0 + i * 62.0
				var col: Color = Color("c8b8a0") if secret else [Color("6ac8e8"), Color("ff9a5a"), Color("8fd07a")][i]
				_pic.draw_circle(Vector2(x, 22), 12.0, Color("1c1218"))
				_pic.draw_circle(Vector2(x, 22), 10.0, col)
				UIStyle.draw_text(_pic, Vector2(x - 10, 26), str(i + 1), 12, Color("1c1218"), HORIZONTAL_ALIGNMENT_CENTER, 20)
				_word(x, 50, "?" if secret else ["cools", "warms", "binds"][i], col, 64)
				if i < 2:
					_pic.draw_line(Vector2(x + 18, 22), Vector2(x + 42, 22), UIStyle.CREAM, 2.0)
			_pic.draw_rect(Rect2(248, 2, 12, 46), Color("3a2630"))
			_pic.draw_rect(Rect2(248, 14, 12, 14), Color("6fae52"))
			var h := 21.0 + sin(_t * 2.2) * 16.0
			_pic.draw_rect(Rect2(243, h, 22, 3), Color("fff2d8"))
			var ok := h > 13.0 and h < 27.0
			_word(302, 27, "Good fire" if ok else ("Too hot" if h < 14.0 else "Tap!"), good if ok else bad, 70)
