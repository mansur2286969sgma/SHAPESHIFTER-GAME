class_name RhythmGame
extends CanvasLayer

## Hammer in time: a ring closes on the nail, strike when it touches. The beat gets a little
## faster, the last blow is the big one. It cannot be failed for good: too few hits and it starts again.

signal finished(score: int)            # good hits out of BEATS
signal struck(quality: int)            # 0 miss, 1 good, 2 perfect

const BEATS := 6
const NEED := 4
const LEAD := 0.95                     # the ring closes for this long
const PERFECT := 0.07
const GOOD := 0.15

var title := "Hammer in time!"
var style := "hammer"                  # hammer / breath / pull
var _t := -0.8
var _times: Array = []
var _marks: Array = []                 # -1 not yet, 0 miss, 1 good, 2 perfect
var _i := 0
var _paint: Control
var _hit := 0.0
var _flash := 0.0
var _word := ""
var _done := false

static func play(host: Node, text := "Hammer in time!", look := "hammer") -> RhythmGame:
	var g := RhythmGame.new()
	g.style = look
	g.title = text
	host.add_child(g)
	return g

func _ready() -> void:
	layer = 42
	PlayerInput.locked = true
	_paint = Control.new()
	_paint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paint.draw.connect(_draw_game)
	add_child(_paint)
	_paint.position.y = -94        # over the heads, the work stays in sight
	_start()
	GameIntro.before(self, style)

func _start() -> void:
	_t = -0.8
	_i = 0
	_times.clear()
	_marks.clear()
	var t := 0.6
	for k in BEATS:
		_times.append(t)
		_marks.append(-1)
		t += 0.86 - k * 0.06 if k < BEATS - 2 else 1.1

func _process(delta: float) -> void:
	_hit = maxf(0.0, _hit - delta * 5.0)
	_flash = maxf(0.0, _flash - delta * 2.2)
	_paint.queue_redraw()
	if _done:
		return
	_t += delta
	if _i < BEATS:
		if _t > _times[_i] + GOOD:
			_judge(0)
		elif Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("block"):
			var off := absf(_t - _times[_i])
			if off < 0.45:
				_judge(2 if off <= PERFECT else (1 if off <= GOOD else 0))
	elif _t > _times[BEATS - 1] + 0.75:
		var good := _marks.filter(func(m): return m > 0).size()
		if good < NEED:
			_word = "Once more!"
			_flash = 1.0
			AudioManager.play_sfx("shadow_shift")
			_start()
			return
		_done = true
		await get_tree().create_timer(0.35, true).timeout
		PlayerInput.locked = false
		finished.emit(good)
		queue_free()

func _judge(q: int) -> void:
	_marks[_i] = q
	var last := _i == BEATS - 1
	_i += 1
	_word = ["Missed", "Good", "Perfect!"][q]
	_flash = 1.0
	if q > 0:
		_hit = 1.0
		AudioManager.play_sfx_pitch("worm_clang" if style == "hammer" else "refund", (1.0 + _i * 0.06) if not last else 0.7, 0.0)
		if last and style == "hammer":
			AudioManager.play_sfx("wall_break")
	else:
		AudioManager.play_sfx("step_heavy")
	struck.emit(q)

func _tex(id: String) -> Texture2D:
	return CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s.png" % id)

func _draw_game() -> void:
	var r := Rect2(120, 150, 240, 92)
	_paint.draw_style_box(UIStyle.board(), r)
	UIStyle.draw_text(_paint, Vector2(120, 166), tr(title), 12, Color("ffd873"), HORIZONTAL_ALIGNMENT_CENTER, 240)
	var last := _i >= BEATS - 1
	var c := Vector2(240, 201)
	# the nail goes in with every good blow
	var deep := 0.0
	if style == "breath":
		_draw_breath(c)
		return
	if style == "pull":
		_draw_pull(c)
		return
	for m in _marks:
		deep += [0.0, 4.0, 5.0][m] if m > 0 else 0.0
	_paint.draw_texture_rect_region(_tex("ui_nail"), Rect2(c + Vector2(-8, -16 + deep), Vector2(16, 40 - deep)), Rect2(0, 0, 16, 40 - deep))
	_paint.draw_rect(Rect2(196, 219, 88, 8), Color("8a5a3a"))
	_paint.draw_rect(Rect2(196, 219, 88, 2), Color("b07a4c"))
	var top := c + Vector2(0, -14 + deep)
	var base := 15.0 if last else 11.0
	_paint.draw_arc(top, base, 0.0, TAU, 28, Color("fff2d8") if _flash < 0.6 else Color("9be07a") if _marks[maxi(0, _i - 1)] > 0 else Color("ff7a6a"), 2.0)
	if _i < BEATS:
		var left: float = _times[_i] - _t
		if left < LEAD:
			var k := clampf(left / LEAD, -0.2, 1.0)
			_paint.draw_arc(top, base + k * 46.0, 0.0, TAU, 40, Color("ff9a3c") if last else Color("ffd873"), 3.0 if last else 2.0)
	var swing := 1.0 - _hit
	_paint.draw_set_transform(top + Vector2(-34, 10 - 26 * swing), 0.35 - 0.6 * swing)
	_paint.draw_texture(_tex("ui_hammer"), Vector2(-12, -34))
	_paint.draw_set_transform(Vector2.ZERO)
	_draw_rest("[J] when the ring touches the nail")

## Two hearts, a man's and a beast's: the ring is one breath
func _draw_breath(c: Vector2) -> void:
	c.y -= 2.0
	var calm := float(_marks.filter(func(m): return m > 0).size()) / BEATS
	var red := Color("d8453e").lerp(Color("7df0ff"), calm)
	var beat := 1.0 + 0.25 * _hit
	for s in [-1.0, 1.0]:
		var h := c + Vector2(s * lerpf(26.0, 9.0, calm), 0)
		var r := (8.0 if s < 0 else 11.0) * beat
		_paint.draw_circle(h, r + 2.0, Color("1c1218"))
		_paint.draw_circle(h, r, red if s > 0 else Color("7df0ff"))
		_paint.draw_circle(h - Vector2(r * 0.35, r * 0.35), r * 0.25, Color(1, 1, 1, 0.7))
	_paint.draw_arc(c, 24.0, 0.0, TAU, 40, Color("fff2d8") if _flash < 0.6 else Color("9be07a") if _marks[maxi(0, _i - 1)] > 0 else Color("ff7a6a"), 2.0)
	if _i < BEATS:
		var left: float = _times[_i] - _t
		if left < LEAD:
			_paint.draw_arc(c, 24.0 + clampf(left / LEAD, -0.2, 1.0) * 40.0, 0.0, TAU, 48, Color("bfeaff"), 2.0)
	_draw_rest("[Block] when the rings meet")

## The stone breathes: the ring closes on the hilt, the sword comes up a little each time
func _draw_pull(c: Vector2) -> void:
	c.y += 15.0
	var up := 1.5 * _marks.filter(func(m): return m > 0).size()
	var sword := _tex("sword_stone_0")
	_paint.draw_texture_rect_region(sword, Rect2(c + Vector2(-36, -40 - up), Vector2(72, 50)), Rect2(0, 0, 72, 50))
	_paint.draw_texture_rect_region(_tex("sword_stone_2"), Rect2(c + Vector2(-36, 4), Vector2(72, 7)), Rect2(0, 48, 72, 7))
	var top := c + Vector2(-1, -28 - up)
	_paint.draw_arc(top, 12.0, 0.0, TAU, 28, Color("fff2d8") if _flash < 0.6 else Color("9be07a") if _marks[maxi(0, _i - 1)] > 0 else Color("ff7a6a"), 2.0)
	if _i < BEATS:
		var left: float = _times[_i] - _t
		if left < LEAD:
			_paint.draw_arc(top, 12.0 + clampf(left / LEAD, -0.2, 1.0) * 30.0, 0.0, TAU, 40, Color("9fe0ff"), 2.0)
	_draw_rest("[J] when the rings meet")

func _draw_rest(text: String) -> void:
	if _flash > 0.0 and _word != "":
		UIStyle.draw_text(_paint, Vector2(292, 196 - (1.0 - _flash) * 6.0), tr(_word), 12, Color(1, 0.95, 0.8, minf(1.0, _flash * 1.6)))
	for k in BEATS:
		var col: Color = [Color("ff7a6a"), Color("ffe08a"), Color("9be07a")][_marks[k]] if _marks[k] >= 0 else Color(0.25, 0.18, 0.16)
		_paint.draw_rect(Rect2(134 + k * 9, 192, 6, 6 if k < BEATS - 1 else 10), Color("1c1218"))
		_paint.draw_rect(Rect2(135 + k * 9, 193, 4, 4 if k < BEATS - 1 else 8), col)
	UIStyle.draw_text(_paint, Vector2(120, 236), Settings.format_keys(tr(text)), 8, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 240)
