class_name PathLevel
extends StoryLevel

## A level whose way is laid piece by piece in _setup: ground(), gap(), wall(), vine()... each
## moves the cursor right. Used by the presentation (ChaseLevel), the runs of the campaign and
## the trials. A fall costs only time: the hero stands on the near bank again.

const HER := Color(1.0, 0.88, 0.7)
const VOICE := Color(0.92, 0.8, 1.0)

var cx := 0.0                      # the cursor: end of the way laid so far
var cy := 300.0
var things: Array = []             # Callables that build the objects once the ground is there
var pits: Array = []               # [x from, x to, y]
var gates: Array = []
var highs: Array = []              # where the mountains stand behind the way
var falls := 0
var _last_flow: Avalanche
var _far: Backdrop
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

## A steep slope only the lynx can run up; the way goes on from its top
func wall(h: float, steep := 0.78) -> void:
	var dx := roundf(h * steep)
	var at := Vector2(cx, cy)
	things.append(func(): add_child(LynxSlope.make(at, Vector2(dx, h), biome)))
	solids.append([Vector2(cx, cy), Vector2(cx + dx, world_bottom), false])
	cx += dx
	cy -= h

## Two walls close together: jump from one to the other. The way goes on at the top.
func shaft(h: float, width := 128.0) -> void:
	var x0 := cx - width - 64.0
	solids.append([Vector2(x0, cy - h), Vector2(cx - width, cy - 100.0), false])
	var top := cy - h
	var foot := cy - 100.0
	var mid := cx - width * 0.5
	var id := time if time in ["day", "night"] else "evening"
	things.append(func():
		# the whole mountain is behind it, the wall is only its nearest rib
		for q in [[-390.0, -250.0, 0, false], [-60.0, -210.0, 0, true], [-235.0, -300.0, 1, false]]:
			var s := Sprite2D.new()
			s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/cliff_%s_%d.png" % [id, q[2]])
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.centered = false
			s.flip_h = q[3]
			s.position = Vector2(mid + q[0], top + q[1])
			s.z_index = -6
			s.light_mask = 0
			add_child(s)
		var under := Sprite2D.new()       # broken rock instead of a flat lower edge
		under.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/shelf_%s_62.png" % look())
		under.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		under.position = Vector2(x0 + 32.0, foot + 12.0)
		under.z_index = -5
		add_child(under))
	cy -= h

## A knob of rock for the rope. It is the head of a pillar that comes up behind the way.
func hook(dx: float, dy := -190.0) -> void:
	var h := RockHook.new()
	h.look = "" if biome == "peak" else ("_lair" if biome == "lair" else ("_bare" if biome == "caves" else "_moss"))
	add_at(h, cx + dx, cy + dy)
	if not biome in ["caves", "lair"]:
		_needle(cx + dx, cy + dy)

func crystal(dx: float, dy: float) -> void:
	# big ones, a pair one over the other: hard to miss
	for y in [dy + 32.0, dy - 32.0]:
		var c := DashCrystal.new()
		c.scale = Vector2(1.7, 1.7)
		c.regrow_time = 1.2
		add_at(c, cx + dx, cy + y)

func avalanche(width: float, drop: float, kind := "snow") -> void:
	var a := Avalanche.new()
	a.kind = kind
	a.width = width
	a.drop = drop
	a.level = self
	_last_flow = a
	add_at(a, cx, cy)
	cx += width
	cy += drop

## Which rock this place is made of
func look() -> String:
	match biome:
		"caves": return "cave"
		"lair", "heaven": return biome
	if time == "day":
		return "day"
	if biome.begins_with("forest"):
		return "forest" if time == "night" else "gold"
	return "night" if time == "night" else "evening"

## The rock under a shelf: it stands far below and stays when the shelf breaks
func _pillar(x: float, y: float) -> void:
	var id := "pillar_" + look()
	things.append(func():
		var s := Sprite2D.new()
		s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s.png" % id)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = Vector2(x, y + s.texture.get_height() * 0.5)
		s.z_index = -4
		s.light_mask = 0
		add_child(s))

## A needle of rock behind a knob, so that it does not float
func _needle(x: float, y: float) -> void:
	var id := time if time in ["day", "night"] else "evening"
	things.append(func():
		var s := Sprite2D.new()
		s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/needle_%s.png" % id)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = Vector2(x, y - 46.0 + s.texture.get_height() * 0.5)
		s.z_index = -5
		s.light_mask = 0
		add_child(s))

## Rock pillars behind this part of the way; the mountains rise over the trees there
func cliffs(from: float, to: float, top := -300.0) -> void:
	var a := cx + from
	var b := cx + to
	var y := cy + top
	highs.append([a, b])
	things.append(func():
		var x := a
		var i := 0
		while x < b + 120.0:
			var s := Sprite2D.new()
			s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/cliff_%s_%d.png" % [time if time in ["day", "night"] else "evening", i % 2])
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.centered = false
			s.position = Vector2(x - 150.0, y + float((i * 53) % 90))
			s.flip_h = i % 3 == 1
			s.z_index = -7
			s.light_mask = 0         # lamps and crystals are far in front of them
			add_child(s)
			x += 270.0
			i += 1)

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
		c.skin = "shelf_%s_62" % look()
		c.shake_time = 0.32
		add_at(c, cx + q[0], cy + q[1])
		_pillar(cx + q[0], cy + q[1] + 8.0)

func ring(dx: float, dy: float) -> void:
	add_at(GrappleRing.new(), cx + dx, cy + dy)

func vine(dx: float, dy: float, long: float) -> void:
	var x := cx + dx
	var y := cy + dy
	things.append(func(): add_child(SwingVine.make(x, y, long).grow_tree("_" + time if time in ["day", "evening"] else "")))

func spring(back: float, force: float) -> void:
	var s := SpringPad.new()
	s.launch_velocity = force
	s.look = "steam" if biome in ["peak", "lair"] else "mushroom"
	add_at(s, cx - back, cy)

## The bough of a big tree to stand on: x and y from the cursor. trunk: -1 left, 1 right
func bough(dx: float, dy: float, w := 74.0, trunk := 1) -> void:
	var x := cx + dx
	var y := cy + dy
	things.append(func():
		var s := RockShelf.add(self, x, x + w, y, trunk, 0.0, "bough")
		s.set_phase(time)
		var t := Sprite2D.new()
		t.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/big_tree_%s.png" % time)
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.region_enabled = true
		t.region_rect = Rect2(0, 8, t.texture.get_width(), 150)
		t.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		for k in 13:
			var c: Sprite2D = t.duplicate()
			c.position = Vector2(x + (w + 40.0 if trunk > 0 else -40.0), y - 750.0 + k * 150.0)
			c.z_index = -7
			add_child(c)
		t.free())

## A tree so high that its crown is out of sight
func tall_tree(x: float, ground_at: float) -> void:
	var t := _prop("big_tree_%s" % time, x, ground_at + 4.0)
	t.z_index = -7
	for k in 5:
		var up: Sprite2D = t.duplicate()
		up.region_enabled = true
		up.region_rect = Rect2(0, 8, t.texture.get_width(), 150)
		up.position.y = t.position.y - t.texture.get_height() * 0.5 - 71.0 - k * 150.0
		up.z_index = -8
		add_child(up)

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
	if background == "forest" and not highs.is_empty():
		_far = Backdrop.apply(self, "mountains", time, ground_y)
		_far.set_alpha(0.0)

func _tick(_delta: float) -> void:
	var at := player.global_position
	if _far:
		var k := 0.0
		for h in highs:
			k = maxf(k, 1.0 - clampf(maxf(h[0] - 260.0 - at.x, at.x - h[1] - 160.0) / 260.0, 0.0, 1.0))
		_far.set_alpha(move_toward(_far.alpha, k, _delta * 1.5))
	for q in pits:
		if at.x > q[0] and at.x < q[1] and at.y > q[2]:
			_slip(Vector2(q[0] - 46.0, q[2] - 190.0))
			break

## A fall costs only time: back to the edge at once
func _slip(to: Vector2) -> void:
	if player.holds.busy():
		player.holds._let_go(0.2)
	if player.is_dashing:
		player._end_dash()
	player.global_position = to
	player.velocity = Vector2.ZERO
	player.invuln_timer = 0.8
	player._wall_jump_lock = 0.2
	player.refill_air_actions()
	# everything is ready for the next try
	for c in get_tree().get_nodes_in_group("dash_crystals"):
		c._gone = 0.0
	AudioManager.play_sfx("bounce")
	ShockRing.spawn(self, to, Color(1.0, 0.8, 0.5), 40.0, 0.3, 3.0)
	falls += 1
	_slipped(to)

func _slipped(_to: Vector2) -> void: pass

# ------------------------------------------------------------------ short lines at the bottom, the game goes on

func _build_subtitles() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	_sub = GamePopup.label("", 12, HER)
	_sub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_sub.offset_top = -66.0
	_sub.offset_bottom = -48.0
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
