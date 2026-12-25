class_name BrewGame
extends CanvasLayer

## Cooking a medicine, the way the guide teaches it:
##   1. first what cools, then what warms, then what binds
##   2. after every herb keep the fire in the green part until it is boiled in
## With the guide he tells what comes next. Alone the hero has to remember.

signal finished(mistakes: int)

const HERBS := {
	"plantain": {"name": "Plantain", "kind": "binds"}, "mint": {"name": "Mountain mint", "kind": "cools"}, "redleaf": {"name": "Redleaf", "kind": "warms"},
	"sunflower": {"name": "Sunflower of the summit", "kind": "warms"}, "moonshroom": {"name": "Moon mushroom", "kind": "cools"}, "searoot": {"name": "Sea root", "kind": "binds"},
}
const ORDER := ["cools", "warms", "binds"]
const BOIL := 2.6
const COLORS := {"cools": Color("6ac8e8"), "warms": Color("ff9a5a"), "binds": Color("8fd07a")}

var herbs: Array = []
var guided := true
var step := 0
var pick := 0
var mode := "pick"                 # pick, drop, boil, spoil, done
var heat := 0.35
var boiled := 0.0
var mistakes := 0
var _used: Array = []
var _t := 0.0
var _drop := ""
var _word := ""
var _flash := 0.0
var _liquid := Color("3a5a6a")
var _c: Control
var _bubbles: Array = []

static func play(host: Node, ids: Array, with_guide: bool) -> BrewGame:
	var g := BrewGame.new()
	g.herbs = ids.duplicate()
	g.guided = with_guide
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
	GameIntro.before(self, "brew" if guided else "serum")
	for i in 14:
		_bubbles.append([randf(), randf(), randf_range(1.0, 3.0)])

func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 0.8)
	_c.queue_redraw()
	match mode:
		"pick":
			if _t < 0.2:
				return
			if Input.is_action_just_pressed("move_left"):
				_turn(-1)
			elif Input.is_action_just_pressed("move_right"):
				_turn(1)
			elif Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("interact"):
				_drop = herbs[pick]
				mode = "drop"
				_t = 0.0
				AudioManager.play_sfx("human_throw")
		"drop":
			if _t >= 0.45:
				AudioManager.play_sfx("water_splash")
				if HERBS[_drop]["kind"] == ORDER[step]:
					_used.append(_drop)
					_liquid = _liquid.lerp(COLORS[ORDER[step]], 0.6)
					mode = "boil"
					heat = 0.3
					boiled = 0.0
				else:
					mistakes += 1
					mode = "spoil"
					_say("It hisses! Wrong order")
					AudioManager.play_sfx("shadow_shift")
				_t = 0.0
		"spoil":
			if _t > 1.3:
				_used.clear()
				step = 0
				_liquid = Color("3a5a6a")
				mode = "pick"
				_t = 0.0
				_turn(0)
		"boil":
			heat = clampf(heat - (0.34 + 0.05 * step) * delta, 0.0, 1.0)
			if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump"):
				heat = minf(1.0, heat + 0.13)
				AudioManager.play_sfx_pitch("step_heavy", 1.6, -8.0)
			if good():
				boiled += delta
			elif heat > 0.85:
				boiled = maxf(0.0, boiled - delta * 0.8)
			if boiled >= BOIL:
				step += 1
				_t = 0.0
				AudioManager.play_sfx("collect")
				if step >= ORDER.size():
					_end()
				else:
					_say("Boiled in!")
					mode = "pick"
					_turn(1)

func good() -> bool:
	return heat > 0.5 and heat < 0.76

func _turn(d: int) -> void:
	for i in herbs.size():
		pick = posmod(pick + d, herbs.size())
		if not herbs[pick] in _used:
			break
		if d == 0:
			d = 1

func _say(w: String) -> void:
	_word = w
	_flash = 1.0

func _end() -> void:
	mode = "done"
	_say("The medicine is ready!")
	AudioManager.play_sfx("achievement")
	await get_tree().create_timer(1.6).timeout
	PlayerInput.locked = false
	finished.emit(mistakes)
	queue_free()

func _tex(id: String) -> Texture2D:
	return CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s.png" % id)

func _paint() -> void:
	_c.draw_rect(Rect2(0, 0, 480, 270), Color(0.06, 0.03, 0.04, 0.66))
	_c.draw_style_box(UIStyle.board(), Rect2(66, 16, 348, 240))
	UIStyle.draw_text(_c, Vector2(66, 36), tr("The guide's salve" if guided else "The serum"), 12, Color("ffd873"), HORIZONTAL_ALIGNMENT_CENTER, 348)
	# the herbs in a row
	for i in herbs.size():
		var x := 132.0 + i * 82.0
		var used: bool = herbs[i] in _used
		var on := i == pick and mode == "pick"
		_c.draw_rect(Rect2(x - 2, 44, 56, 52), Color("ffd873") if on else Color("1c1218"))
		_c.draw_rect(Rect2(x, 46, 52, 48), Color("5a3a28"))
		if not used and not (mode == "drop" and _drop == herbs[i]):
			_c.draw_texture_rect(_tex("herb_" + herbs[i]), Rect2(x + 5, 48, 42, 45), false)
		var spec: Dictionary = HERBS[herbs[i]]
		UIStyle.draw_text(_c, Vector2(x - 20, 107), tr(spec["name"]), 8, UIStyle.CREAM if not used else Color(0.5, 0.45, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 92)
		if guided or mistakes > 0:
			UIStyle.draw_text(_c, Vector2(x - 20, 117), tr(spec["kind"]), 8, COLORS[spec["kind"]], HORIZONTAL_ALIGNMENT_CENTER, 92)
	# the pot over the fire
	var pot := Vector2(180, 138)
	for k in 5:
		var h := (8.0 + 26.0 * heat) * (0.7 + 0.3 * sin(_t * 13.0 + k * 1.7))
		_c.draw_colored_polygon(PackedVector2Array([Vector2(204 + k * 18, 226), Vector2(212 + k * 18, 226 - h), Vector2(220 + k * 18, 226)]), Color("ff8a3c") if k % 2 else Color("ffd24a"))
	_c.draw_texture(_tex("brew_pot"), pot)
	_c.draw_set_transform(pot + Vector2(60, 22), 0.0, Vector2(1.0, 0.19))
	_c.draw_circle(Vector2.ZERO, 46.0, _liquid if mode != "spoil" else Color("5a4a3a"))
	_c.draw_set_transform(Vector2.ZERO)
	for b in _bubbles:
		var u := fmod(b[1] + _t * (0.3 + heat), 1.0)
		if heat > 0.25:
			_c.draw_circle(pot + Vector2(22 + b[0] * 76, 20 - u * 14.0), b[2] * (1.0 - u * 0.5), Color(_liquid.lightened(0.4), 1.0 - u))
	if mode == "spoil":
		for k in 6:
			_c.draw_circle(pot + Vector2(30 + k * 12, 4 - _t * 30.0 - k * 3), 7.0 + _t * 5.0, Color(0.3, 0.28, 0.3, 0.6 - _t * 0.4))
	if mode == "drop":
		var x := 132.0 + herbs.find(_drop) * 82.0 + 5.0
		var u := _t / 0.45
		_c.draw_texture_rect(_tex("herb_" + _drop), Rect2(lerpf(x, 219, u), 48 + u * u * 96.0 - sin(u * PI) * 14.0, 42, 45), false)
	# heat
	_c.draw_rect(Rect2(350, 128, 14, 98), Color("1c1218"))
	_c.draw_rect(Rect2(352, 130, 10, 94), Color("3a2630"))
	_c.draw_rect(Rect2(352, 130 + 94 * 0.24, 10, 94 * 0.26), Color("6fae52"))
	_c.draw_rect(Rect2(346, 130 + 94 * (1.0 - heat) - 1, 22, 3), Color("fff2d8"))
	_c.draw_rect(Rect2(374, 128, 6, 98), Color("1c1218"))
	var part := boiled / BOIL if mode == "boil" else 0.0
	_c.draw_rect(Rect2(375, 129 + 96 * (1.0 - part), 4, 96 * part), Color("9be07a"))
	# words
	var tip := ""
	if mode == "pick":
		tip = tr("Now what %s" % ORDER[step]) if guided else tr("What goes next? Remember the lesson")
	elif mode == "boil":
		tip = Settings.format_keys(tr("Tap [J]: keep the fire in the green"))
	if _flash > 0.35 and _word != "":
		tip = tr(_word)
	UIStyle.draw_text(_c, Vector2(66, 134), tip, 8, Color("ffe6a8"), HORIZONTAL_ALIGNMENT_CENTER, 280)
	UIStyle.draw_text(_c, Vector2(66, 248), Settings.format_keys(tr("[Left] / [Right] choose     [J] throw it in")).replace("[Left]", "[%s]" % Settings.binding_text("move_left")).replace("[Right]", "[%s]" % Settings.binding_text("move_right")), 8, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 348)
