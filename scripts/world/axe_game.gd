class_name AxeGame
extends CanvasLayer

## Axe throwing, three axes each, in turns. Every throw has three steps (Attack each time):
##   power: the bar runs up and down, the mark shows the right strength
##   arc:   the line swings, too high or too low spoils the throw
##   aim:   the cross shakes, more after bad first steps; move it with the keys or the mouse

signal finished(result: int)            # 1 won, 0 draw, -1 lost

const ORDER := ["villager", "carpenter", "daughter"]
## how far from the middle he usually throws (pixels), and how sure he is
const SKILL := {"villager": [34.0, 22.0], "carpenter": [22.0, 13.0], "daughter": [9.0, 10.0]}
const RINGS := [[9.0, 50], [21.0, 30], [34.0, 20], [47.0, 10], [61.0, 5]]
const C := Vector2(240, 128)
const THROWS := 3

var id := "villager"
var step := "power"                    # power, arc, aim, fly, his, over
var throw_n := 0
var mine := 0
var his := 0
var power := 0.0
var arc := 0.0
var aim := Vector2.ZERO
var err_power := 0.0
var err_arc := 0.0
var _t := 0.0
var _stuck: Array = []                 # [place, angle, mine?]
var _fly_to := Vector2.ZERO
var _hit := true
var _flash := 0.0
var _word := ""
var _c: Control
var _mouse := Vector2.ZERO
var _last := 0

static func play(host: Node, who: String) -> AxeGame:
	var g := AxeGame.new()
	g.id = who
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
	GameIntro.before(self, "axe")
	_t = -0.35

static func score_at(p: Vector2) -> int:
	for r in RINGS:
		if p.length() <= r[0]:
			return r[1]
	return 0

func _input(e: InputEvent) -> void:
	if step == "aim" and e is InputEventMouseMotion:
		_mouse += e.relative * 0.35

func shaking() -> float:
	return 11.0 + 30.0 * err_power + 24.0 * err_arc

func cross() -> Vector2:
	var s := shaking()
	return aim + Vector2(sin(_t * 3.1) + 0.6 * sin(_t * 5.3 + 1.0), cos(_t * 2.6) + 0.6 * sin(_t * 4.7)) * s * 0.62

func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 1.2)
	_c.queue_redraw()
	_t += delta
	var press := Input.is_action_just_pressed("attack") and _t > 0.12
	match step:
		"power":
			power = 0.5 - 0.5 * cos(maxf(0.0, _t) * 3.4)
			if press:
				err_power = clampf(absf(power - 0.72) / 0.5, 0.0, 1.0)
				_next("arc", err_power)
		"arc":
			arc = sin(_t * 3.0)
			if press:
				err_arc = clampf(absf(arc), 0.0, 1.0)
				_next("aim", err_arc)
				aim = Vector2(randf_range(-26, 26), randf_range(-20, 20))
				_mouse = Vector2.ZERO
		"aim":
			aim += Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down")) * 62.0 * delta + _mouse
			_mouse = Vector2.ZERO
			aim = aim.limit_length(72.0)
			if press or _t > 7.0:
				# a weak throw falls short, a wrong arc goes over or under
				_fly_to = cross() + Vector2(0, (0.72 - power) * 22.0 + arc * 10.0)
				_hit = not (err_power > 0.85 and err_arc > 0.7)
				step = "fly"
				_t = 0.0
				AudioManager.play_sfx("human_throw")
		"fly":
			if _t >= 0.5:
				_land(true)
		"his":
			if _t >= 1.15:
				_land(false)
			elif _t >= 0.65 and _t - delta < 0.65:
				var sk: Array = SKILL[id]
				_fly_to = Vector2.from_angle(randf() * TAU) * maxf(0.0, randfn(sk[0], sk[1]))
				_hit = true
				AudioManager.play_sfx("human_throw")

func _next(to: String, error: float) -> void:
	step = to
	_t = 0.0
	_say("Perfect!" if error < 0.12 else ("Good" if error < 0.4 else "Hm..."))
	AudioManager.play_sfx_pitch("refund", 1.3 - error * 0.6, 0.0)

func _say(w: String) -> void:
	_word = w
	_flash = 1.0

func _land(me: bool) -> void:
	var s := score_at(_fly_to) if _hit else 0
	_last = s
	if s > 0:
		_stuck.append([_fly_to, randf_range(-0.35, 0.35), me])
		AudioManager.play_sfx("attack_hit")
		AudioManager.play_sfx_pitch("worm_clang", 1.2, -6.0)
	else:
		AudioManager.play_sfx("shadow_shift")
	if s == 50:
		AudioManager.play_sfx("star")
	_say("+%d" % s if s > 0 else ("Missed!"))
	_t = 0.0
	if me:
		mine += s
		step = "his"
		return
	his += s
	throw_n += 1
	if throw_n < THROWS:
		step = "power"
		_t = -0.8
	else:
		step = "over"
		_say("Victory!" if mine > his else ("A draw!" if mine == his else "Lost"))
		if mine > his:
			AudioManager.play_sfx("achievement")
		await get_tree().create_timer(1.9).timeout
		PlayerInput.locked = false
		finished.emit(signi(mine - his))
		queue_free()

static func words(who: String, won: int) -> Array:
	var h := OpponentPanel.NAMES[who] as String
	if won == 0:
		return [[who, h, "Even! So nobody pays for the soup."]]
	return {
		"villager": [[who, h, "I hit the wall twice! The wall counts, doesn't it?" if won > 0 else "I closed my eyes and threw! That's the secret!"]],
		"carpenter": [[who, h, "Good throw. Now go and get my axes out of the wood." if won > 0 else "An axe is not a sword. Don't push it, let it go."]],
		"daughter": [[who, h, "Finally! I was getting bored of winning." if won > 0 else "Eleven hundred spoons. You'll catch up."]],
	}[who]

func _axe_at(p: Vector2, angle: float, size: float, me: bool) -> void:
	_c.draw_set_transform(p.round(), angle, Vector2(size, size))
	_c.draw_texture(CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/axe_fly.png"), Vector2(-32, -10), Color.WHITE if me else Color(1.0, 0.82, 0.72))
	_c.draw_set_transform(Vector2.ZERO)

func _paint() -> void:
	_c.draw_rect(Rect2(0, 0, 480, 270), Color(0.06, 0.03, 0.04, 0.72))
	_c.draw_style_box(UIStyle.board(), Rect2(60, 14, 360, 246))
	# the wall and the target
	_c.draw_rect(Rect2(150, 48, 180, 150), Color("4a3024"))
	for x in range(150, 330, 18):
		_c.draw_rect(Rect2(x, 48, 1, 150), Color("2c1c18"))
		_c.draw_rect(Rect2(x + 1, 48, 1, 150), Color("6b4630"))
	_c.draw_texture(CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/axe_target.png"), C - Vector2(66, 66))
	for s in _stuck:
		_axe_at(C + s[0], s[1], 0.8, s[2])
	# scores
	for side in [0, 1]:
		var who: String = "hero" if side == 0 else id
		var x := 82.0 if side == 0 else 346.0
		_c.draw_rect(Rect2(x - 1, 55, 54, 54), Color("1c1218"))
		_c.draw_rect(Rect2(x, 56, 52, 52), Color("5a3a28"))
		_c.draw_texture_rect(CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/portraits/%s.png" % who), Rect2(x, 56, 52, 52), false)
		UIStyle.draw_text(_c, Vector2(x - 14, 122), tr("Hero" if side == 0 else OpponentPanel.NAMES[id]), 8, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 80)
		UIStyle.draw_text(_c, Vector2(x - 14, 144), str(mine if side == 0 else his), 24, Color("ffd873"), HORIZONTAL_ALIGNMENT_CENTER, 80)
		var left := THROWS - throw_n - (1 if side == 0 and step in ["his"] else 0)
		for k in THROWS:
			_c.draw_rect(Rect2(x + 10 + k * 12, 152, 8, 4), Color("e6ecf4") if k < left else Color("3a2630"))
	UIStyle.draw_text(_c, Vector2(60, 36), tr({"power": "1. Power: stop at the mark", "arc": "2. Arc: stop when it is level", "aim": "3. Aim: catch the middle", "fly": "", "his": "Now his throw", "over": ""}[step]), 12, Color("ffd873"), HORIZONTAL_ALIGNMENT_CENTER, 360)
	# power
	var bar := Rect2(160, 208, 160, 10)
	_c.draw_rect(bar.grow(1), Color("1c1218"))
	_c.draw_rect(bar, Color("3a2630"))
	_c.draw_rect(Rect2(160 + 160 * 0.66, 208, 160 * 0.12, 10), Color("6fae52"))
	_c.draw_rect(Rect2(160, 210, 160 * power, 6), Color("e0a84a") if step == "power" else Color("8a6a3a"))
	# arc
	if step in ["power", "arc", "aim"]:
		var from := Vector2(106, 236)
		var pts := PackedVector2Array()
		for k in 13:
			var u := k / 12.0
			pts.append(from + Vector2(268 * u, -sin(u * PI) * 12.0 * (1.0 if step == "power" else 1.0) - (0.0 if step == "power" else arc * 12.0 * u)))
		_c.draw_polyline(pts, Color("7df0ff") if step == "arc" else Color(0.4, 0.5, 0.55), 2.0)
		_c.draw_rect(Rect2(376, 232, 10, 8), Color("6fae52"))
	if step == "aim":
		var p := C + cross()
		_c.draw_arc(p, 9.0, 0.0, TAU, 20, Color("1c1218"), 4.0)
		_c.draw_arc(p, 9.0, 0.0, TAU, 20, Color("fff2d8"), 2.0)
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_c.draw_line(p + d * 5.0, p + d * 14.0, Color("fff2d8"), 2.0)
	if step == "fly" or (step == "his" and _t >= 0.65):
		var u := clampf(_t / 0.5 if step == "fly" else (_t - 0.65) / 0.5, 0.0, 1.0)
		var from := Vector2(110, 262) if step == "fly" else Vector2(370, 262)
		var at := from.lerp(C + _fly_to, u) + Vector2(0, -sin(u * PI) * 46.0)
		_axe_at(at, u * TAU * 2.0 * (1.0 if step == "fly" else -1.0), lerpf(2.0, 0.8, u), step == "fly")
	if _flash > 0.0:
		UIStyle.draw_text(_c, Vector2(140, 66 - (1.0 - _flash) * 5.0), tr(_word), 12, Color(1.0, 0.95, 0.75, minf(1.0, _flash * 2.0)), HORIZONTAL_ALIGNMENT_CENTER, 200)
	UIStyle.draw_text(_c, Vector2(60, 252), Settings.format_keys(tr("[J] stop / throw     move the cross with the keys or the mouse")), 8, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 360)
