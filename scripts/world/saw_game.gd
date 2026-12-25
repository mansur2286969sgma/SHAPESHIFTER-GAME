class_name SawGame
extends CanvasLayer

## A saw for two: pull it to your side, let him pull it to his. Left when the light is on the
## left, Right when on the right. In time = a long stroke, out of time = the saw jams a little.
## It cannot be lost, only sawn slower.

signal finished(clean: int)

const NEED := 18.0
const BEAT := 0.62
const WINDOW := 0.2

var cut := 0.0                     # strokes done
var clean := 0
var side := -1                     # whose turn: -1 left (the hero), 1 right
var _t := -1.0                     # time to the beat
var _x := 0.0
var _to := 0.0
var _answered := false
var _flash := 0.0
var _jam := 0.0
var _word := ""
var _done := false
var _c: Control

static func play(host: Node) -> SawGame:
	var g := SawGame.new()
	host.add_child(g)
	return g

func _ready() -> void:
	layer = 42
	PlayerInput.locked = true
	_c = Control.new()
	_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_c.draw.connect(_paint)
	add_child(_c)
	GameIntro.before(self, "saw")

func beat() -> float:
	return BEAT * (1.0 - 0.22 * cut / NEED)

func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 2.0)
	_jam = maxf(0.0, _jam - delta * 3.0)
	_x = lerpf(_x, _to, 1.0 - exp(-9.0 * delta))
	_c.queue_redraw()
	if _done:
		return
	_t += delta
	if not _answered and _t > -beat() * 0.6:
		var d := 0
		if Input.is_action_just_pressed("move_left"):
			d = -1
		elif Input.is_action_just_pressed("move_right"):
			d = 1
		if d != 0:
			_answered = true
			_stroke(d == side and absf(_t) <= WINDOW, absf(_t) < WINDOW * 0.45)
	if _t > WINDOW:
		if not _answered:
			_stroke(false, false)
		side = -side
		_answered = false
		_t = WINDOW - beat() - 0.0

func _stroke(good: bool, perfect: bool) -> void:
	_to = side * 46.0 if good else side * 14.0
	if good:
		cut += 1.0 if not perfect else 1.25
		clean += 1
		_word = "Perfect!" if perfect else "Good"
		AudioManager.play_sfx_pitch("ice_break", 1.5 if side < 0 else 1.25, -4.0)
	else:
		cut += 0.25
		_jam = 1.0
		_word = "It jams!"
		AudioManager.play_sfx_pitch("worm_clang", 0.7, -4.0)
	_flash = 1.0
	if cut >= NEED:
		_finish()

func _finish() -> void:
	_done = true
	cut = NEED
	_word = "Timber!"
	_flash = 2.0
	AudioManager.play_sfx("wall_break")
	AudioManager.play_sfx("star")
	await get_tree().create_timer(1.4).timeout
	PlayerInput.locked = false
	finished.emit(clean)
	queue_free()

func _tex(id: String) -> Texture2D:
	return CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/%s.png" % id)

func _paint() -> void:
	_c.draw_rect(Rect2(0, 0, 480, 270), Color(0.06, 0.03, 0.04, 0.6))
	_c.draw_style_box(UIStyle.board(), Rect2(56, 40, 368, 190))
	UIStyle.draw_text(_c, Vector2(56, 60), tr("A saw for two"), 12, Color("ffd873"), HORIZONTAL_ALIGNMENT_CENTER, 368)
	var log_at := Vector2(155, 128)
	var k := cut / NEED
	if _done:
		# the two halves fall apart
		var fall := (1.0 - clampf(_flash - 1.0, 0.0, 1.0)) * 0.14
		for s in [0, 1]:
			_c.draw_set_transform(Vector2(240, 185), fall * (1.0 if s else -1.0))
			_c.draw_texture_rect_region(_tex("objects/big_log"), Rect2(-85 + s * 87, -57, 84, 58), Rect2(s * 85, 0, 84, 58))
		_c.draw_set_transform(Vector2.ZERO)
	else:
		_c.draw_texture(_tex("objects/big_log"), log_at)
		_c.draw_rect(Rect2(237, 129, 6, 54.0 * k), Color("2a1a18"))
		var y := 108.0 + 54.0 * k + (randf_range(-1.5, 1.5) if _jam > 0.4 else 0.0)
		_c.draw_texture(_tex("objects/two_man_saw"), Vector2(roundf(120 + _x), roundf(y)))
		if absf(_x - _to) > 6.0:
			for i in 5:
				_c.draw_rect(Rect2(236 + randf_range(-8, 12), 186 + randf_range(0, 12), 2, 2), Color("e0bf8c"))
	for s in [-1, 1]:
		var x := 72.0 if s < 0 else 356.0
		var on: bool = side == s and not _done
		_c.draw_rect(Rect2(x - 2, 78, 56, 56), Color("ffd873") if on else Color("1c1218"))
		_c.draw_rect(Rect2(x, 80, 52, 52), Color("5a3a28"))
		_c.draw_texture_rect(_tex("portraits/hero" if s < 0 else "portraits/carpenter"), Rect2(x, 80, 52, 52), false)
		# the ring closes on the key
		var c := Vector2(x + 26, 156)
		_c.draw_circle(c, 11.0, Color("6fae52") if on else Color("3a2630"))
		_c.draw_arc(c, 11.0, 0.0, TAU, 24, Color("1c1218"), 2.0)
		UIStyle.draw_text(_c, c + Vector2(-20, 4), Settings.binding_text("move_left" if s < 0 else "move_right", 0), 12, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 40)
		if on and _t < 0.05:
			_c.draw_arc(c, 11.0 + 24.0 * clampf(-_t / beat(), 0.0, 1.0), 0.0, TAU, 32, Color("ffd873"), 2.0)
	if _flash > 0.0:
		UIStyle.draw_text(_c, Vector2(140, 92), tr(_word), 12, Color(1.0, 0.95, 0.75, minf(1.0, _flash * 1.6)), HORIZONTAL_ALIGNMENT_CENTER, 200)
	_c.draw_rect(Rect2(140, 204, 200, 6), Color("1c1218"))
	_c.draw_rect(Rect2(141, 205, 198 * k, 4), Color("9be07a"))
	UIStyle.draw_text(_c, Vector2(56, 222), tr("Pull left, then he pulls right: press when the ring closes"), 8, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 368)
