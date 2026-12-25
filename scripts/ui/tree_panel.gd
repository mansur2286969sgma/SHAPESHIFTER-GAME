class_name TreePanel
extends GamePopup

## The wizard's tree up close: twelve places for leaves on four branches.
## Arrows or the mouse choose, a press grows a leaf or takes it back.

const SIZE := Vector2(430, 158)
const COLORS := [Color("8fcf5a"), Color("4fc0a0"), Color("d08a52"), Color("9fc4ff")]
## where the leaves of a branch sit
const AT := [
	[Vector2(136, 116), Vector2(82, 98), Vector2(40, 62)],
	[Vector2(168, 82), Vector2(134, 52), Vector2(118, 18)],
	[Vector2(262, 82), Vector2(296, 52), Vector2(312, 18)],
	[Vector2(294, 116), Vector2(348, 98), Vector2(390, 62)],
]
var _canvas: Control
var _info: Label
var _left: Label
var _buttons := {}
var _at := "croc_1"
var _t := 0.0
var _pop := {}

static func open(host: Node) -> TreePanel:
	var p := TreePanel.new()
	host.add_child(p)
	return p

func _ready() -> void:
	build_frame("The wizard's tree", 452)
	_left = label("", 8, Color("bff0c8"))
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_left.position = Vector2(155, 2)
	_left.size = Vector2(120, 12)
	_canvas = Control.new()
	_canvas.custom_minimum_size = SIZE
	_canvas.draw.connect(_paint)
	box.add_child(_canvas)
	_canvas.add_child(_left)
	for id in WizardTree.SKILLS:
		var s: Array = WizardTree.SKILLS[id]
		var b := Button.new()
		b.flat = true
		b.size = Vector2(30, 28)
		b.position = AT[s[0]][s[1]] - Vector2(15, 28)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.pressed.connect(_press.bind(id))
		b.focus_entered.connect(_show.bind(id))
		b.mouse_entered.connect(b.grab_focus)
		_canvas.add_child(b)
		_buttons[id] = b
	_info = label("", 8, Color(0.96, 0.92, 0.8))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_info.custom_minimum_size = Vector2(430, 30)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_info)
	var done := button("Done", queue_free)
	done.custom_minimum_size = Vector2(70, 15)
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(done)
	_buttons["croc_1"].grab_focus()
	_show("croc_1")

func _show(id: String) -> void:
	_at = id
	var s: Array = WizardTree.SKILLS[id]
	var hint := "Press to take the leaf back" if WizardTree.has(id) else ("Press to grow" if WizardTree.can_grow(id) else ("No free leaves" if WizardTree.free_leaves() <= 0 else "First the leaf below"))
	_info.text = "%s: %s. %s\n%s" % [tr(WizardTree.BRANCHES[s[0]]), tr(s[2]), tr(s[3]), tr(hint)]
	_left.text = tr("Free leaves: %d") % WizardTree.free_leaves()

func _press(id: String) -> void:
	if WizardTree.has(id):
		WizardTree.pluck(id)
		AudioManager.play_sfx("human_pickup")
	elif WizardTree.grow(id):
		_pop[id] = 1.0
		AudioManager.play_sfx("star")
	else:
		AudioManager.play_sfx("step_heavy")
	_show(id)

func _process(delta: float) -> void:
	_t += delta
	for k in _pop:
		_pop[k] = maxf(0.0, _pop[k] - delta * 2.5)
	_canvas.queue_redraw()

func _limb(points: Array, w: float) -> void:
	var p := PackedVector2Array(points)
	_canvas.draw_polyline(p, Color("2a1a1c"), w + 3.0)
	_canvas.draw_polyline(p, Color("7a5234"), w)
	_canvas.draw_polyline(PackedVector2Array(points.map(func(q): return q + Vector2(-w * 0.25, -w * 0.2))), Color("a87a4c"), maxf(1.0, w * 0.25))

func _paint() -> void:
	_canvas.draw_rect(Rect2(Vector2.ZERO, SIZE), Color("1b2a30"))
	_canvas.draw_set_transform(Vector2(0, -14))
	for i in 26:      # sparks in the air
		var p := Vector2(fmod(i * 67.0 + _t * (3.0 + i % 4), SIZE.x), fmod(i * 41.0 - _t * (5.0 + i % 3) + 900.0, SIZE.y))
		_canvas.draw_rect(Rect2(p.round(), Vector2(1, 1)), Color(0.6, 1.0, 0.85, 0.25 + 0.2 * sin(_t * 2.0 + i)))
	_canvas.draw_rect(Rect2(0, 166, SIZE.x, 6), Color("3a2c26"))
	_canvas.draw_rect(Rect2(0, 166, SIZE.x, 2), Color("5fae62"))
	for b in 4:
		var a: Array = AT[b]
		var root := Vector2(211 if b < 2 else 219, 138 if b in [0, 3] else 112)
		_limb([root, a[0], a[1], a[2]], 5.0 if b in [0, 3] else 6.0)
	_limb([Vector2(202, 170), Vector2(211, 140), Vector2(213, 100), Vector2(215, 72)], 15.0)
	_limb([Vector2(230, 170), Vector2(219, 140), Vector2(217, 100), Vector2(215, 72)], 12.0)
	for q in [Vector2(215, 60), Vector2(204, 68), Vector2(227, 68), Vector2(215, 74)]:
		_canvas.draw_circle(q, 11.0, Color("1f4a3c"))
	for q in [Vector2(215, 58), Vector2(205, 66), Vector2(226, 66)]:
		_canvas.draw_circle(q, 8.0, Color("3f9a6c"))
	# shards shine in the trunk
	for i in 3:
		var c := Vector2(215, 118 + i * 16)
		_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(4, 0), c + Vector2(0, 6), c + Vector2(-4, 0)]), Color("ff6a55") if i < WizardTree.shards() else Color("3a2620"))
	for id in WizardTree.SKILLS:
		var s: Array = WizardTree.SKILLS[id]
		var c: Vector2 = AT[s[0]][s[1]]
		var on := WizardTree.has(id)
		var may := WizardTree.can_grow(id)
		var col: Color = COLORS[s[0]]
		if id == _at:
			_canvas.draw_arc(c, 16.0, 0.0, TAU, 28, Color("ffe6a8"), 2.0)
		if on:
			var k: float = 1.0 + 0.5 * float(_pop.get(id, 0.0)) + 0.04 * sin(_t * 2.0 + c.x)
			for d in [Vector2(-6, 2), Vector2(6, 2), Vector2(0, -6)]:
				_canvas.draw_circle(c + d * k, 7.5 * k, Color("14201c"))
			for d in [Vector2(-6, 2), Vector2(6, 2), Vector2(0, -6)]:
				_canvas.draw_circle(c + d * k, 6.0 * k, col)
				_canvas.draw_circle(c + d * k + Vector2(-2, -2), 2.0 * k, col.lightened(0.45))
		else:
			_canvas.draw_circle(c, 6.0, Color("14201c"))
			_canvas.draw_circle(c, 4.0, col if may and fmod(_t, 1.0) < 0.6 else Color("5a4a40"))
	for b in 4:
		UIStyle.draw_text(_canvas, [Vector2(70, 140), Vector2(26, 20), Vector2(324, 20), Vector2(280, 140)][b], tr(WizardTree.BRANCHES[b]), 8, COLORS[b], HORIZONTAL_ALIGNMENT_CENTER, 80)
