class_name LettingGo
extends CanvasLayer

## The fall. The hero holds on to the air with all his might, and an eagle flies beside him.
## The only way is to let go: press nothing at all until the ring is full.

signal finished()

const NEED := 3.2
const WORDS := ["You're holding on.", "To what? There's nothing here.", "I was always beside you.", "Let go."]

var calm := 0.0
var _t := 0.0
var _done := false
var _flash := 0.0
var _c: Control
var _eagle: AnimatedSprite2D
var _hero: AnimatedSprite2D
var _lines: Array = []

static func play(host: Node) -> LettingGo:
	var l := LettingGo.new()
	host.add_child(l)
	return l

func _ready() -> void:
	layer = 44
	PlayerInput.locked = true
	_c = Control.new()
	_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_c.draw.connect(_paint)
	add_child(_c)
	_eagle = AnimatedSprite2D.new()
	_eagle.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/eagle", Vector2i(92, 72), {"fly": {"frames": 6, "fps": 5.0, "loop": true}})
	_eagle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_eagle.scale = Vector2(3, 3)
	_eagle.modulate = Color(0.7, 1.0, 1.2, 0.0)
	_eagle.play("fly")
	add_child(_eagle)
	_hero = AnimatedSprite2D.new()
	_hero.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/human", Vector2i(40, 44), {"fall": {"frames": 4, "fps": 10.0, "loop": true}, "glide": {"frames": 4, "fps": 6.0, "loop": true}})
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero.scale = Vector2(2, 2)
	_hero.play("fall")
	add_child(_hero)
	for i in 46:
		_lines.append([randf() * 480.0, randf() * 300.0, randf_range(20.0, 80.0), randf_range(0.6, 1.4)])
	AudioManager.play_sfx("bird_dive")

func holding_on() -> bool:
	for a in ["move_left", "move_right", "move_up", "move_down", "jump", "attack", "dash", "dive_attack", "block", "interact"]:
		if Input.is_action_pressed(a):
			return true
	return false

func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 0.7)
	_c.queue_redraw()
	if _t < 2.2 or _done:
		if not _done:
			_hero.rotation += delta * 5.0
	else:
		calm = maxf(0.0, calm - delta * 1.6) if holding_on() else calm + delta
	var k := clampf(calm / NEED, 0.0, 1.0)
	_hero.rotation = lerp_angle(_hero.rotation, 0.0, 0.04 + k * 0.1) if _t > 2.2 else _hero.rotation
	_hero.position = Vector2(240, 140) + Vector2(randf_range(-2, 2), randf_range(-2, 2)) * (1.0 - k) * 1.5
	_eagle.position = Vector2(240 - 40.0 * (1.0 - k), 150 + sin(_t * 1.4) * 8.0)
	_eagle.modulate.a = clampf((_t - 1.2) * 0.25, 0.0, 0.25) + 0.65 * k
	if k >= 1.0 and not _done:
		_done = true
		_flash = 1.0
		_hero.visible = false
		_eagle.modulate = Color.WHITE
		_eagle.sprite_frames.set_animation_speed("fly", 14.0)
		AudioManager.play_sfx("transform_first")
		AudioManager.play_sfx("achievement")
		await get_tree().create_timer(1.6).timeout
		PlayerInput.locked = false
		finished.emit()
		queue_free()

func _paint() -> void:
	var k := clampf(calm / NEED, 0.0, 1.0)
	var top := Color("16213e").lerp(Color("6fb0dc"), k)
	for i in 27:
		_c.draw_rect(Rect2(0, i * 10, 480, 10), top.lerp(Color("4a5f8c").lerp(Color("ffe9c4"), k), i / 26.0))
	for l in _lines:
		var y := fposmod(l[1] - _t * 620.0 * l[3] * (1.0 - 0.6 * k), 340.0) - 40.0
		_c.draw_line(Vector2(l[0], y), Vector2(l[0], y + l[2]), Color(1, 1, 1, 0.16 + 0.2 * (1.0 - k)), 1.0)
	if not _done:
		var w: String = WORDS[mini(WORDS.size() - 1, int(k * WORDS.size()))] if _t > 2.2 else "The ground is far away. Not for long."
		UIStyle.draw_text(_c, Vector2(40, 226), tr(w), 12, Color("fff8e4"), HORIZONTAL_ALIGNMENT_CENTER, 400)
		if _t > 2.2:
			UIStyle.draw_text(_c, Vector2(40, 246), tr("Don't press anything") if not holding_on() else tr("You are still holding on"), 8, Color("bfe4ff") if not holding_on() else Color("ff9a8c"), HORIZONTAL_ALIGNMENT_CENTER, 400)
			_c.draw_arc(Vector2(240, 140), 58.0, 0.0, TAU, 48, Color(1, 1, 1, 0.2), 2.0)
			_c.draw_arc(Vector2(240, 140), 58.0, -PI * 0.5, -PI * 0.5 + TAU * k, 48, Color("7df0ff"), 3.0)
	if _flash > 0.0:
		_c.draw_rect(Rect2(0, 0, 480, 270), Color(1, 1, 1, _flash))
