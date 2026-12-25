class_name Possession
extends CanvasLayer

## The necromancer tries to move into the hero. But the place is taken: the beasts that the hero
## once stopped fighting with now stand by him. Press Block again and again to push the guest out.

signal finished()

const WORDS := [
	["He", "It's empty in here. It's quiet. I'll be careful, you won't feel a thing."],
	["Bear", "It isn't empty."],
	["He", "What is it? Who's breathing here?!"],
	["Eagle", "He let go once. He won't let go of himself."],
	["He", "There are so many of you... He isn't a vessel. He's a home!"],
]
var power := 34.0
var _t := 0.0
var _pop := 0.0
var _word := 0
var _word_t := 0.0
var _done := false
var _c: Control
var _fade := 0.0

static func play(host: Node) -> Possession:
	var p := Possession.new()
	host.add_child(p)
	return p

func _ready() -> void:
	layer = 44
	PlayerInput.locked = true
	_c = Control.new()
	_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_c.draw.connect(_paint)
	add_child(_c)
	for s in [["great_bear", Vector2i(84, 78), Vector2(92, 170), 2.0, "enemies/great_bear", "idle", 4], ["eagle", Vector2i(92, 72), Vector2(388, 90), 2.0, "eagle", "fly", 6]]:
		var a := AnimatedSprite2D.new()
		a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		a.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/" + s[4], s[1], {s[5]: {"frames": s[6], "fps": 5.0, "loop": true}})
		a.scale = Vector2(s[3], s[3])
		a.position = s[2]
		a.modulate = Color(0.6, 1.0, 1.25, 0.0)
		a.flip_h = s[0] == "eagle"
		a.name = s[0]
		a.play(s[5])
		add_child(a)
	AudioManager.play_sfx("shadow_shift")

func _process(delta: float) -> void:
	_t += delta
	_pop = maxf(0.0, _pop - delta * 6.0)
	_word_t += delta
	_c.queue_redraw()
	if _done:
		_fade += delta
		return
	if _t > 1.0:
		power = clampf(power - delta * lerpf(9.0, 17.0, power / 100.0), 0.0, 100.0)
		if Input.is_action_just_pressed("block") or Input.is_action_just_pressed("attack"):
			power += 6.0
			_pop = 1.0
			AudioManager.play_sfx_pitch("step_heavy", 0.7 + power * 0.007, -4.0)
	var step := clampi(int(power / 21.0), 0, WORDS.size() - 1)
	if step > _word:
		_word += 1
		_word_t = 0.0
		if _word == 1 or _word == 3:
			AudioManager.play_sfx("yeti_roar" if _word == 1 else "bird_dive")
			create_tween().tween_property(get_node("great_bear" if _word == 1 else "eagle"), "modulate:a", 0.75, 0.6)
	if power >= 100.0:
		_done = true
		AudioManager.play_sfx("wall_break")
		AudioManager.play_sfx("achievement")
		await get_tree().create_timer(1.1, true).timeout
		finished.emit()
		queue_free()

func _paint() -> void:
	var k := minf(1.0, _t / 0.8)
	_c.draw_rect(Rect2(0, 0, 480, 270), Color(0.03, 0.02, 0.06, k))
	var mine := power / 100.0
	for i in 40:       # his cold against the hero's warmth
		var a := i * 0.157 + _t * (0.4 + (i % 3) * 0.1)
		var r := lerpf(36.0, 190.0, mine) + sin(_t * 3.0 + i) * 6.0
		_c.draw_circle(Vector2(240, 128) + Vector2(cos(a), sin(a) * 0.7) * r, 5.0 + (i % 4), Color(0.42, 0.78, 1.0, 0.5 * (1.0 - mine) + 0.1))
	for i in 5:
		_c.draw_circle(Vector2(240, 128), lerpf(14.0, 150.0, mine) * (1.0 - i * 0.17), Color(1.0, 0.62 + i * 0.07, 0.3 + i * 0.1, 0.1 + i * 0.05))
	_c.draw_circle(Vector2(240, 128), 9.0 + _pop * 5.0, Color("fff2d0"))
	if _done:
		_c.draw_rect(Rect2(0, 0, 480, 270), Color(1, 0.96, 0.86, clampf(_fade * 1.4, 0.0, 1.0)))
		return
	var w: Array = WORDS[_word]
	var him: bool = w[0] == "He"
	UIStyle.draw_text(_c, Vector2(40, 32), tr(w[1]), 12, Color(0.62, 0.85, 1.0, minf(1.0, _word_t * 2.0)) if him else Color(1.0, 0.86, 0.55, minf(1.0, _word_t * 2.0)), HORIZONTAL_ALIGNMENT_CENTER, 400)
	_c.draw_texture_rect(UIStyle.tex("button_on"), Rect2(222, 212 - roundf(_pop * 3.0), 36, 22), false)
	UIStyle.draw_text(_c, Vector2(222, 228 - roundf(_pop * 3.0)), Settings.binding_text("block"), 12, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 36)
	UIStyle.draw_text(_c, Vector2(90, 206), tr("Again and again! Push him out!"), 8, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 300)
	_c.draw_rect(Rect2(139, 240, 202, 8), Color("1c1218"))
	_c.draw_rect(Rect2(140, 241, 200, 6), Color("2f5f8a"))
	_c.draw_rect(Rect2(140, 241, 200.0 * mine, 6), Color("ffb84a"))
