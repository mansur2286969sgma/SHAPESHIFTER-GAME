class_name ArmGame
extends CanvasLayer

## Arm wrestling.
##   the light runs over the bar: press Attack in the green part to push (yellow edge: a little)
##   "!" over his head: a jerk is coming, hold Block through it. Blocking tires the arm, and
##   while blocking you can't push
##   the old warrior feints: his sign may flash with nothing behind it
##   the bear man: near defeat his eyes light up, and the table may not survive

signal finished(won: bool)

const ORDER := ["villager", "carpenter", "trainer", "bear_man"]
## push: how hard he leans all the time · tempo: speed of the light · jerk: seconds between jerks,
## pull: what a jerk takes · feint: chance of a false sign · zone: size of the green part
const MEN := {
	"villager": {"push": 0.035, "tempo": 0.85, "jerk": 6.0, "pull": 0.22, "feint": 0.0, "zone": 0.24, "skin": "f6c79c", "sleeve": "e8e0cf", "thick": 9.0},
	"carpenter": {"push": 0.062, "tempo": 0.95, "jerk": 5.0, "pull": 0.32, "feint": 0.0, "zone": 0.2, "skin": "d99a72", "sleeve": "c9a15a", "thick": 11.0},
	"trainer": {"push": 0.065, "tempo": 1.15, "jerk": 3.4, "pull": 0.34, "feint": 0.45, "zone": 0.18, "skin": "c98f66", "sleeve": "6e3b34", "thick": 11.0},
	"bear_man": {"push": 0.095, "tempo": 1.2, "jerk": 3.6, "pull": 0.4, "feint": 0.0, "zone": 0.17, "skin": "d99f74", "sleeve": "7a4a32", "thick": 13.0},
}
const WARN := 0.62
const JERK := 0.55

var id := "villager"
var pos := 0.0                    # -1 lost .. 1 won
var tired := 0.0                  # 0..1 of the holding arm
var broke := false
var beast := false                # the bear man's eyes are alight
var phase := "ready"              # ready, play, warn, jerk, over
var needle := 0.0
var _m: Dictionary
var _dir := 1.0
var _t := 0.0
var _next := 3.0
var _false := false
var _pressed := false
var _flash := 0.0
var _good := 0
var _shake := 0.0
var _word := ""
var _combo := 0
var _c: Control
var _won := false

static func play(host: Node, who: String) -> ArmGame:
	var g := ArmGame.new()
	g.id = who
	host.add_child(g)
	return g

func _ready() -> void:
	layer = 42
	_m = MEN[id]
	PlayerInput.locked = true
	_c = Control.new()
	_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_c.draw.connect(_paint)
	add_child(_c)
	GameIntro.before(self, "arm")
	_t = 1.6
	_word = "Ready..."
	_flash = 1.0

func holding() -> bool:
	return Input.is_action_pressed("block")

func zone() -> float:
	return float(_m["zone"]) * (0.8 if beast else 1.0)

func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 1.8)
	_shake = maxf(0.0, _shake - delta * 3.0)
	_c.queue_redraw()
	_t -= delta
	match phase:
		"ready":
			if _t <= 0.0:
				phase = "play"
				_say("Go!")
				_next = float(_m["jerk"]) * 0.8
				AudioManager.play_sfx("step_heavy")
			return
		"over":
			return
	var tempo: float = float(_m["tempo"]) * (1.25 if beast else 1.0) * (1.0 + 0.12 * maxf(0.0, pos))
	needle += _dir * tempo * 2.0 * delta
	if absf(needle) >= 1.0:
		needle = signf(needle)
		_dir = -_dir
		_pressed = false
	var hold := holding()
	tired = clampf(tired + (0.42 if hold else -0.3) * delta, 0.0, 1.0)
	pos -= float(_m["push"]) * (1.35 if beast else 1.0) * delta
	if not hold and Input.is_action_just_pressed("attack"):
		_push()
	match phase:
		"play":
			_next -= delta
			if _next <= 0.0:
				phase = "warn"
				_t = WARN * (0.8 if beast else 1.0)
				_false = randf() < float(_m["feint"])
				AudioManager.play_sfx_pitch("shadow_shift", 1.3, 0.0)
		"warn":
			if _t <= 0.0:
				if _false:
					phase = "play"
					_next = float(_m["jerk"]) * randf_range(0.4, 0.7)
				else:
					phase = "jerk"
					_t = JERK
					_shake = 1.0
					AudioManager.play_sfx("bear_smash" if beast else "step_heavy")
					if hold and tired < 0.98:
						_say("Held!")
						_good += 1
					else:
						_say("Pulled!")
						_combo = 0
		"jerk":
			var held := hold and tired < 0.98
			pos -= float(_m["pull"]) * (1.2 if beast else 1.0) / JERK * delta * (0.08 if held else 1.0)
			if _t <= 0.0:
				phase = "play"
				_next = float(_m["jerk"]) * randf_range(0.8, 1.2) * (0.75 if beast else 1.0)
	if id == "bear_man" and not beast and pos > 0.45:
		beast = true
		_shake = 1.5
		_say("His eyes lit up!")
		AudioManager.play_sfx("yeti_roar")
	pos = clampf(pos, -1.0, 1.0)
	if absf(pos) >= 1.0:
		_end(pos > 0.0)

func _push() -> void:
	if _pressed:
		return
	_pressed = true
	var off := absf(needle)
	if off <= zone():
		_combo = mini(_combo + 1, 5)
		pos += 0.105 + 0.012 * _combo
		_say("Good!" if off > zone() * 0.4 else "Perfect!")
		AudioManager.play_sfx_pitch("attack_hit", 0.9 + _combo * 0.07, 0.0)
	elif off <= zone() * 1.9:
		pos += 0.03
		_combo = 0
		AudioManager.play_sfx_pitch("attack_hit", 0.7, 0.0)
	else:
		pos -= 0.045
		_combo = 0
		_say("Off beat")
		AudioManager.play_sfx("shadow_shift")

func _say(w: String) -> void:
	_word = w
	_flash = 1.0

func _end(won: bool) -> void:
	phase = "over"
	_won = won
	broke = beast
	_shake = 2.0
	_say("The table!" if broke else ("Victory!" if won else "Down!"))
	AudioManager.play_sfx("wall_break")
	if won:
		AudioManager.play_sfx("achievement")
	await get_tree().create_timer(1.7).timeout
	PlayerInput.locked = false
	finished.emit(won)
	queue_free()

static func words(who: String, won: bool, broken: bool) -> Array:
	var h := OpponentPanel.NAMES[who] as String
	match who:
		"villager": return [[who, h, "I let you win. Almost." if won else "Ha! Nobody has ever lost to me before! Again?"]]
		"carpenter": return [[who, h, "Hm. Good hand. Shame to waste it on swords." if won else "I've been arguing with oak for thirty years. Oak is stronger than you."]]
		"trainer": return [[who, h, "You watched the shoulder. Good." if won else "You believed my eyes. Never believe eyes."]]
	if broken and won:
		return [[who, h, "The table! Did you see it? It got up, looked, and lay down again. By itself!"], ["carpenter", "Carpenter", "My table..."]]
	if broken:
		return [["carpenter", "Carpenter", "My table..."], [who, h, "Sorry. It was happy. It doesn't get to play often."]]
	return [[who, h, "It slept through it. You only fought me."]]

# ------------------------------------------------------------------ the picture

func _limb(a: Vector2, b: Vector2, w0: float, w1: float, col: Color) -> void:
	var n := (b - a).normalized().orthogonal()
	var edge := Color("1c1218")
	_c.draw_colored_polygon(PackedVector2Array([a + n * (w0 + 1.5), b + n * (w1 + 1.5), b - n * (w1 + 1.5), a - n * (w0 + 1.5)]), edge)
	_c.draw_circle(a, w0 + 1.5, edge)
	_c.draw_circle(a, w0, col)
	_c.draw_colored_polygon(PackedVector2Array([a + n * w0, b + n * w1, b - n * w1, a - n * w0]), col)
	_c.draw_colored_polygon(PackedVector2Array([a + n * w0, b + n * w1, b + n * w1 * 0.3, a + n * w0 * 0.3]), col.darkened(0.18) if n.y > 0 else col.lightened(0.14))

func _paint() -> void:
	var sh := Vector2(randf_range(-2, 2), randf_range(-2, 2)) * minf(1.0, _shake)
	_c.draw_rect(Rect2(0, 0, 480, 270), Color(0.06, 0.03, 0.04, 0.72))
	_c.draw_set_transform(sh)
	_c.draw_style_box(UIStyle.board(), Rect2(70, 22, 340, 226))
	# faces
	for side in [0, 1]:
		var who: String = "hero" if side == 0 else id
		var r := Rect2(86 if side == 0 else 342, 60, 52, 52)
		_c.draw_rect(r.grow(2), Color("1c1218"))
		_c.draw_rect(r, Color("5a3a28"))
		var strain := Vector2(randf_range(-1, 1), 0) if phase in ["jerk", "play"] and absf(pos) > 0.5 else Vector2.ZERO
		_c.draw_texture_rect(CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/portraits/%s.png" % who), Rect2(r.position + strain, r.size), false)
		if side == 1 and beast:
			_c.draw_rect(Rect2(r.position + strain + Vector2(22, 22), Vector2(6, 3)), Color("7df0ff"))
			_c.draw_rect(Rect2(r.position + strain + Vector2(34, 22), Vector2(6, 3)), Color("7df0ff"))
		UIStyle.draw_text(_c, Vector2(r.position.x - 20, r.end.y + 12), tr("Hero" if side == 0 else OpponentPanel.NAMES[id]), 8, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 92)
	# the table
	var y := 176.0
	_c.draw_rect(Rect2(142, y, 196, 9), Color("1c1218"))
	_c.draw_rect(Rect2(143, y + 1, 194, 7), Color("8a5a3a"))
	_c.draw_rect(Rect2(143, y + 1, 194, 2), Color("b8885c"))
	if phase == "over" and broke:
		_c.draw_colored_polygon(PackedVector2Array([Vector2(228, y - 2), Vector2(252, y - 2), Vector2(240, y + 13)]), Color("2a1a1a"))
	# arms: the hands move on an arc between the elbows
	var a := pos * 1.05
	var hand := Vector2(240, y - 4) + Vector2(sin(a) * 62.0, -cos(a) * 66.0)
	var mine := Vector2(188, y - 7)
	var his := Vector2(292, y - 7)
	var thick: float = float(_m["thick"]) + (3.0 if beast else 0.0)
	var fur := Color("5a3a28")
	_limb(his, his.lerp(hand, 0.55), thick, thick - 1.0, fur if beast else Color(_m["sleeve"]))
	_limb(his.lerp(hand, 0.5), hand, thick - 1.0, thick - 3.5, fur.lightened(0.12) if beast else Color(_m["skin"]))
	_limb(mine, mine.lerp(hand, 0.55), 8.5, 7.5, Color("e8e0cf"))
	_limb(mine.lerp(hand, 0.5), hand, 7.0, 5.5, Color("8a5a3a"))
	# the clasp
	_c.draw_circle(hand, 12.5, Color("1c1218"))
	_c.draw_circle(hand + Vector2(2, 0), 10.5, fur.lightened(0.12) if beast else Color(_m["skin"]))
	_c.draw_circle(hand + Vector2(-3, 1), 8.0, Color("f6c79c"))
	for k in 4:
		var f := hand + Vector2(4, -7 + k * 4.4).rotated(a * 0.7)
		_c.draw_line(f, f + Vector2(7, 1).rotated(a * 0.7), Color("1c1218"), 5.0)
		_c.draw_line(f, f + Vector2(6, 1).rotated(a * 0.7), Color("f6c79c"), 3.0)
	# signs
	if phase == "warn" and int(_t * 14.0) % 2 == 0:
		_c.draw_rect(Rect2(364, 38, 7, 13), Color("ff6a4a"))
		_c.draw_rect(Rect2(364, 53, 7, 5), Color("ff6a4a"))
	if phase == "warn" or phase == "jerk":
		UIStyle.draw_text(_c, Vector2(180, 52), Settings.format_keys(tr("Hold [Block]!")), 12, Color("ff9a7a"), HORIZONTAL_ALIGNMENT_CENTER, 120)
	elif _flash > 0.0:
		UIStyle.draw_text(_c, Vector2(160, 52), tr(_word), 12, Color(1.0, 0.92, 0.6, minf(1.0, _flash * 2.0)), HORIZONTAL_ALIGNMENT_CENTER, 160)
	# who is winning
	_c.draw_rect(Rect2(150, 30, 180, 7), Color("1c1218"))
	_c.draw_rect(Rect2(151, 31, 178, 5), Color("3a2630"))
	_c.draw_rect(Rect2(240, 31, 88 * maxf(0.0, pos), 5), Color("9be07a"))
	_c.draw_rect(Rect2(240 + 88 * minf(0.0, pos), 31, -88 * minf(0.0, pos), 5), Color("ff7a6a"))
	_c.draw_rect(Rect2(239, 28, 2, 11), UIStyle.CREAM)
	# the rhythm bar
	var bar := Rect2(130, 198, 220, 14)
	_c.draw_rect(bar.grow(2), Color("1c1218"))
	_c.draw_rect(bar, Color("4a3034"))
	var z := zone()
	_c.draw_rect(Rect2(240 - 110 * z * 1.9, 198, 220 * z * 1.9, 14), Color("b8903c"))
	_c.draw_rect(Rect2(240 - 110 * z, 198, 220 * z, 14), Color("6fae52"))
	_c.draw_rect(Rect2(240 - 110 * z * 0.4, 198, 220 * z * 0.4, 14), Color("b4ec8c"))
	var nx := roundf(240 + 110 * needle)
	_c.draw_rect(Rect2(nx - 2, 194, 5, 22), Color("1c1218"))
	_c.draw_rect(Rect2(nx - 1, 195, 3, 20), Color(0.6, 0.6, 0.65) if _pressed or holding() else Color("fff2d8"))
	# how tired the holding arm is
	_c.draw_rect(Rect2(130, 217, 220, 4), Color("1c1218"))
	_c.draw_rect(Rect2(131, 218, 218 * (1.0 - tired), 2), Color("7df0ff") if tired < 0.7 else Color("ff7a6a"))
	UIStyle.draw_text(_c, Vector2(90, 236), Settings.format_keys(tr("[J] on green: push     [Block] hold: stand a jerk")), 8, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 300)
	_c.draw_set_transform(Vector2.ZERO)
