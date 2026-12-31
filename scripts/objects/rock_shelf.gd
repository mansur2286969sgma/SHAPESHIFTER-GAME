class_name RockShelf
extends StaticBody2D

## A shelf of rock to stand on instead of a plank: its top is at y, it is drawn in the colours of
## the place. side: -1 grows out of the wall on its left, 1 out of the wall on its right,
## 0 stands free; `foot` = a pillar goes down to that height.
## look "bough": the bough of a big tree with leaves; side says where its trunk is.

var size := 60.0
var side := 0
var foot := 0.0
var look := "caves"
var pal := {}
var only_pillar := false

## Only the pillar, behind a ledge that is drawn by somebody else
static func column(level: Node, x0: float, x1: float, y: float, to: float, palette_of: String) -> void:
	var s := RockShelf.new()
	s.size = (x1 - x0) * 0.62
	s.foot = to - y
	s.look = palette_of
	s.only_pillar = true
	s.position = Vector2((x0 + x1) * 0.5, y)
	level.add_child(s)
	s.z_index = -4

static func add(level: Node, x0: float, x1: float, y: float, at_side := 0, pillar := 0.0, palette_of := "caves") -> RockShelf:
	var s := RockShelf.new()
	s.size = x1 - x0
	s.side = at_side
	s.foot = pillar - y if pillar != 0.0 else 0.0
	s.look = palette_of
	s.position = Vector2((x0 + x1) * 0.5, y)
	level.add_child(s)
	return s

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	z_index = -2
	if only_pillar:
		collision_layer = 0
		return
	add_to_group("rock_shelves")
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(size, 10)
	cs.shape = r
	cs.position.y = 5.0
	cs.one_way_collision = true
	add_child(cs)

func _draw() -> void:
	if look == "bough":
		_bough()
		return
	if pal.is_empty():
		pal = TerrainArt.palette(look)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x * 7.0 + global_position.y)
	var h := size * 0.5
	var edge: Color = pal["edge"]
	var hi: Color = (pal["rock_hi"] as Color)
	var mid: Color = hi.lerp(pal["rock_lo"], 0.55)
	var lo: Color = (pal["rock_lo"] as Color).lerp(pal["fill_lo"], 0.45)
	if foot > 0.0:
		_pillar(rng, h, hi.lerp(lo, 0.35), mid.lerp(lo, 0.5), lo)
		if only_pillar:
			return
	# the lower edge: deepest at the wall, or in the middle when it stands free
	var low := PackedVector2Array()
	var n := maxi(4, int(size / 10.0))
	for i in n + 1:
		var t := float(i) / n
		var d := 10.0 + 17.0 * pow(sin(PI * t), 0.8) if side == 0 else 9.0 + 24.0 * pow(1.0 - t if side < 0 else t, 1.3)
		if i > 0 and i < n:
			d += rng.randf_range(-3.0, 4.0)
		low.append(Vector2(-h + size * t, d).round())
	var body := PackedVector2Array([Vector2(-h, 1), Vector2(h, 1)])
	for i in range(n, -1, -1):
		body.append(low[i])
	draw_polyline(body + PackedVector2Array([body[0]]), edge, 4.0)
	draw_colored_polygon(body, mid)
	# facets: light on the left, dark on the right
	for i in range(1, n):
		var p: Vector2 = low[i]
		var c := hi if i % 3 == 1 else lo
		if p.y > 13.0:
			draw_colored_polygon(PackedVector2Array([Vector2(p.x - 6, 5), Vector2(p.x + 3, 5), Vector2(p.x + 1, p.y - 4), Vector2(p.x - 3, p.y - 7)]), c)
	draw_rect(Rect2(-h, 0, size, 3), pal["cap_hi"])
	draw_rect(Rect2(-h, 3, size, 2), pal["cap_mid"])
	var x := -h
	while x < h - 3.0:
		var k := float(rng.randi_range(0, 5))
		draw_rect(Rect2(x, 5, 3, k), pal["cap_mid"] if k > 2.0 else pal["cap_lo"])
		x += 4.0

func _pillar(rng: RandomNumberGenerator, h: float, a: Color, b: Color, c: Color) -> void:
	var l := PackedVector2Array()
	var m := PackedVector2Array()
	var r := PackedVector2Array()
	var y := 6.0
	while true:
		var w := h * 0.55 + minf(26.0, y * 0.06)
		l.append(Vector2(-w + rng.randf_range(-4, 4), y).round())
		m.append(Vector2(rng.randf_range(-6, 7), y).round())
		r.append(Vector2(w + rng.randf_range(-4, 4), y).round())
		if y >= foot:
			break
		y = minf(foot, y + rng.randf_range(16, 34))
	var lb := l.duplicate()
	for i in range(m.size() - 1, -1, -1):
		lb.append(m[i])
	var rb := m.duplicate()
	for i in range(r.size() - 1, -1, -1):
		rb.append(r[i])
	draw_colored_polygon(lb, a.darkened(0.12))
	draw_colored_polygon(rb, b.darkened(0.15))
	draw_polyline(l, pal["edge"], 2.0)
	draw_polyline(r, pal["edge"], 2.0)
	for i in range(1, m.size()):
		if rng.randf() < 0.7:
			draw_line(m[i], m[i] + Vector2(rng.randf_range(-7, 3), 11), c, 1.0)
		if rng.randf() < 0.6:
			draw_colored_polygon(PackedVector2Array([r[i] + Vector2(-3, 0), r[i] + Vector2(-13, 3), r[i] + Vector2(-8, 18)]), c)

const LEAVES := {"day": ["24583f", "3a7d49", "66ab52", "b4d968"], "evening": ["4a3a48", "74505a", "b07a5a", "f0b86c"], "night": ["1c4450", "2c6460", "438a72", "8cc890"]}
var phase := "day"

func _bough() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x * 3.0 + global_position.y)
	var h := size * 0.5
	var bark: Array = {"day": [Color("4f3434"), Color("74503e"), Color("9a7048")], "evening": [Color("3a2438"), Color("5c3a44"), Color("8c5c50")], "night": [Color("241c34"), Color("3c3048"), Color("584660")]}[phase]
	var leaf: Array = LEAVES[phase]
	var tuft := func(x: float, y: float, r: float, count: int) -> void:
		for i in count:
			var a := rng.randf_range(0.0, TAU)
			var k := sqrt(rng.randf())
			var p := Vector2(x + cos(a) * r * k * 1.4, y + sin(a) * r * k * 0.7).round()
			var c := 0 if p.y > y + r * 0.2 else (1 if p.y > y - r * 0.15 else (2 if rng.randf() < 0.7 else 3))
			draw_circle(p, rng.randf_range(4.0, 7.0), Color(leaf[c]))
	tuft.call(-h * 0.6, 12.0, 15.0, 22)
	tuft.call(h * 0.6, 12.0, 15.0, 22)
	# the bough: thick at the trunk
	var from := -h - 26.0 if side < 0 else (-h if side > 0 else -h)
	var to := h + 26.0 if side > 0 else h
	var x := from
	while x < to:
		var t := inverse_lerp(from, to, x)
		var w := lerpf(15.0, 7.0, t) if side < 0 else (lerpf(7.0, 15.0, t) if side > 0 else 10.0)
		var y := roundf(sin(x * 0.05) * 1.5)
		draw_rect(Rect2(x, 0, 2, w + y), bark[1])
		draw_rect(Rect2(x, 0, 2, 3), bark[2])
		draw_rect(Rect2(x, w + y - 3.0, 2, 3), bark[0])
		x += 2.0
	for i in 5:
		var q := rng.randf_range(-h, h - 10.0)
		draw_line(Vector2(q, 5), Vector2(q + 9, 6), bark[0], 1.0)
	tuft.call(-h + 6.0 if side >= 0 else h - 6.0, 3.0, 8.0, 9)

func set_phase(p: String) -> void:
	phase = p
	queue_redraw()
