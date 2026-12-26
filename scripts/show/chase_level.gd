class_name ChaseLevel
extends StoryLevel

## A scene of the presentation: a girl with the legs of a hare runs from the dark. Nothing here
## touches the main story or its save (GameState.show_mode).
## The way is laid piece by piece in _setup: ground(), gap(), wall()... each moves the cursor right.

const RUN_SPEED := 340.0
const JUMP := -480.0
const HER := Color(1.0, 0.88, 0.7)
const VOICE := Color(0.92, 0.8, 1.0)
const WallScene = preload("res://scenes/objects/climbable_wall.tscn")

var cx := 0.0                      # the cursor: end of the way laid so far
var cy := 300.0
var things: Array = []             # Callables that build the objects once the ground is there
var dark: ChaseDark
var pits: Array = []               # [x from, x to, y]: a fall here costs a heart, not the way
var gates: Array = []
var _sub: Label
var _sub_tween: Tween

# ------------------------------------------------------------------ laying the way

func ground(length: float, dy := 0.0) -> void:
	cy += dy
	solids.append([Vector2(cx, cy), Vector2(cx + length, world_bottom), false])
	cx += length

func gap(width: float) -> void:
	pits.append([cx, cx + width, cy + 150.0])
	cx += width

## A block on the ground, `back` pixels before the cursor
func block(back: float, w: float, h: float) -> void:
	solids.append([Vector2(cx - back, cy - h), Vector2(cx - back + w, cy + 4.0), false])

func ledge(x: float, y: float, w: float) -> void:
	solids.append([Vector2(x, y), Vector2(x + w, y + 14.0), true])

## A cliff only the lynx can climb; the way goes on from its top
func wall(h: float) -> void:
	var at := Vector2(cx + 14.0, cy - h * 0.5)
	things.append(func():
		var w: ClimbableWall = WallScene.instantiate()
		w.wall_size = Vector2(28, h)
		w.position = at
		add_child(w))
	solids.append([Vector2(cx + 28.0, cy - h), Vector2(cx + 60.0, world_bottom), false])
	solids.append([Vector2(cx, cy), Vector2(cx + 28.0, world_bottom), false])
	cx += 60.0
	cy -= h

func checkpoint(back := 60.0) -> void:
	spawns.append(Vector2(cx - back, cy - 30.0))

func add_at(n: Node2D, x: float, y: float) -> void:
	things.append(func():
		n.position = Vector2(x, y)
		add_child(n))

func crumbs(list: Array) -> void:       # [x from the cursor, y from the ground]
	for q in list:
		var c := CrumblePlatform.new()
		c.platform_size = Vector2(62, 12)
		c.shake_time = 0.32
		add_at(c, cx + q[0], cy + q[1])

func ring(dx: float, dy: float) -> void:
	add_at(GrappleRing.new(), cx + dx, cy + dy)

func vine(dx: float, dy: float, long: float) -> void:
	var x := cx + dx
	var y := cy + dy
	things.append(func(): add_child(SwingVine.make(x, y, long)))

func spring(back: float, force: float) -> void:
	var s := SpringPad.new()
	s.launch_velocity = force
	add_at(s, cx - back, cy)

func roots(back: float) -> void:
	var r := RootsGate.new()
	gates.append(r)
	add_at(r, cx - back, cy)

func falling(dx: float, top := 260.0) -> void:
	var f := FallingRock.new()
	f.ground = cy
	add_at(f, cx + dx, cy - top)

# ------------------------------------------------------------------ life

func _decorate() -> void:
	for t in things:
		t.call()

func _begin() -> void:
	# the girl: her own look, the legs of a hare, the lynx in the place of the tiger
	var girl: Resource = player.available_forms["human"]
	girl.sprite_folder = "runner"
	girl.move_speed = RUN_SPEED
	girl.jump_velocity = JUMP
	girl.acceleration *= 1.25
	var lynx := LynxForm.new()
	lynx.unlocked = true
	player.available_forms["tiger"] = lynx
	player.apply_form(girl, false)
	GameState.quick_slots_changed.emit(GameState.quick_slots)
	_build_subtitles()
	dark = ChaseDark.new()
	dark.player = player
	add_child(dark)
	dark.place(player.global_position.x - 560.0)
	dark.caught.connect(_caught)

func _caught() -> void:
	AudioManager.play_sfx("shadow_shift")
	player.trigger_screen_shake(8.0, 0.3)
	_fall_back()

func _after_fall() -> void:
	dark.place(player.global_position.x - 520.0)

func _tick(_delta: float) -> void:
	var at := player.global_position
	for q in pits:
		if at.x > q[0] and at.x < q[1] and at.y > q[2]:
			player.hazard_hit(1)
			if player.current_hp > 0:
				# always on the near bank: the stones may be gone already
				player.global_position = Vector2(q[0] - 46.0, q[2] - 150.0 - 40.0)
				player.velocity = Vector2.ZERO
				dark.place(minf(dark.edge, player.global_position.x - 300.0))
			break

# ------------------------------------------------------------------ short lines at the bottom, the game goes on

func _build_subtitles() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	_sub = GamePopup.label("", 12, HER)
	_sub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_sub.offset_top = -40.0
	_sub.offset_bottom = -22.0
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	_sub.add_theme_constant_override("outline_size", 6)
	_sub.modulate.a = 0.0
	layer.add_child(_sub)

func line(text: String, col := HER, time := 2.4) -> void:
	if _sub_tween:
		_sub_tween.kill()
	_sub.text = text
	_sub.add_theme_color_override("font_color", col)
	_sub_tween = create_tween()
	_sub_tween.tween_property(_sub, "modulate:a", 1.0, 0.2)
	_sub_tween.tween_interval(time)
	_sub_tween.tween_property(_sub, "modulate:a", 0.0, 0.4)

var _said := {}

## True only the first time
func once(id: String) -> bool:
	if _said.has(id):
		return false
	_said[id] = true
	return true


## Roots grown across the way: claws open them
class RootsGate extends StaticBody2D:
	var hp := 3
	var _shake := 0.0
	var enemy_size := Vector2(34, 150)
	var is_dead := false

	func _ready() -> void:
		collision_layer = 2 | 8
		collision_mask = 0
		add_to_group("enemies")
		z_index = 1
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = enemy_size
		cs.shape = r
		cs.position.y = -enemy_size.y * 0.5
		add_child(cs)

	func take_damage(_amount: int, _source: String) -> void:
		var p := get_tree().get_first_node_in_group("player") as Player
		_shake = 0.2
		if p and p.current_form.form_id != "tiger":
			AudioManager.play_sfx("worm_clang", 0.1)
			p._show_feedback(tr("Fists won't do. Claws!"), Color(1.0, 0.85, 0.5))
			return
		hp -= 1
		AudioManager.play_sfx("tiger_cut")
		ParticleBurst.spawn_at(get_parent(), global_position + Vector2(0, -50), 14, Color("6a4a34"), Color("5f8a4a"), 40.0, 170.0, 0.6, 3, 300.0)
		if hp <= 0:
			is_dead = true
			AudioManager.play_sfx("wall_break")
			ParticleBurst.spawn_at(get_parent(), global_position + Vector2(0, -60), 40, Color("6a4a34"), Color("5f8a4a"), 60.0, 260.0, 0.9, 4, 300.0)
			queue_free()

	func _process(delta: float) -> void:
		_shake = maxf(0.0, _shake - delta)
		queue_redraw()

	func _draw() -> void:
		var o := randf_range(-2, 2) if _shake > 0.0 else 0.0
		for i in 7:
			var x := -15.0 + i * 5.0 + o
			var pts := PackedVector2Array()
			for k in 11:
				pts.append(Vector2(x + sin(k * 0.9 + i * 1.7) * 6.0, -k * 15.5).round())
			var c: Color = [Color("3a2620"), Color("5a3e2e"), Color("4a3226")][i % 3]
			draw_polyline(pts, Color("1a1014"), 7.0)
			draw_polyline(pts, c, 4.0)
			for k in range(1, 10, 2):
				draw_line(pts[k], pts[k] + Vector2(6 if i % 2 else -6, -4), Color("8a6a4c"), 2.0)


## A stone (or ice) over the way: it trembles when somebody runs under it, then falls
class FallingRock extends Node2D:
	var ground := 300.0
	var _home := Vector2.ZERO
	var _st := 0
	var _t := 0.0
	var _v := 0.0
	var _s: Sprite2D

	func _ready() -> void:
		_home = position
		z_index = 2
		_s = Sprite2D.new()
		_s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/golem_rock.png")
		_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_s)

	func _physics_process(delta: float) -> void:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p == null:
			return
		match _st:
			0:
				var d := position.x - p.global_position.x
				if d > -30.0 and d < 150.0 and p.global_position.y > position.y:
					_st = 1
					_t = 0.28
					AudioManager.play_sfx("ice_break")
			1:
				_t -= delta
				_s.position.x = randf_range(-2, 2)
				if _t <= 0.0:
					_st = 2
					_v = 80.0
			2:
				_v += 1100.0 * delta
				position.y += _v * delta
				var q := (p.global_position - position).abs()
				if q.x < 26.0 and q.y < 34.0:
					p.take_enemy_hit(1, position, "Falling rock", null)
				if position.y > ground - 14.0:
					ParticleBurst.spawn_at(get_parent(), position, 22, Color("6a6678"), Color("9c98ab"), 50.0, 200.0, 0.7, 4, 400.0)
					AudioManager.play_sfx("wall_break")
					_s.visible = false
					_st = 3
					_t = 4.0
			3:
				_t -= delta
				if _t <= 0.0 and absf(p.global_position.x - _home.x) > 380.0:
					position = _home
					_s.position.x = 0.0
					_s.visible = true
					_st = 0
