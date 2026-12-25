class_name TerrainArt
extends RefCounted

## Terrain v2: turns a level's loose terrain boxes into one solid, consistent landmass.
##  1. Floors with nothing at all beneath them are extended down to the bottom of the world,
##     so they read as ground with real chasms between them instead of slabs in the void.
##  2. Platforms that can't be extended (a path, water or objects below) get a rocky
##     visual-only underside so they don't look like flat cards.
##  3. Every solid box is painted into a 2 px mask and drawn by one shader in chunks, so
##     touching pieces merge seamlessly and all biomes share one art style (only palettes differ).

const SHADER := preload("res://scripts/core/terrain.gdshader")
const CHUNK := 512
const CELL := 2
const PAD := 60   # cells (the shader looks up to ~112 px away)
const FILL_GROUP := "terrain_fill"

const STYLES := {
	"forest": 0, "forest_evening": 0, "forest_night": 0, "forest_dream": 0, "hub": 0, "coast": 1, "peak": 2, "caves": 3, "sky": 4, "heaven": 4, "lair": 3,
}

static func _c(h: String) -> Color:
	return Color.html(h)

## Palettes share structure (cap / fill / rock / edge / deco), tuned per biome.
static func palette(biome: String) -> Dictionary:
	match biome:
		"forest_evening":
			return {"cap_hi": _c("ffd470"), "cap_mid": _c("b0a050"), "cap_lo": _c("445c44"),
				"fill_hi": _c("a87460"), "fill_mid": _c("684454"), "fill_lo": _c("28203c"),
				"rock_hi": _c("a08c94"), "rock_lo": _c("5c5468"), "edge": _c("201830"),
				"deco": _c("4c344c"), "deco2": _c("ffe6a0")}
		"forest_dream":
			return {"cap_hi": _c("ffd6b0"), "cap_mid": _c("d07c94"), "cap_lo": _c("7a3c78"),
				"fill_hi": _c("7c4a86"), "fill_mid": _c("4c2a66"), "fill_lo": _c("221338"),
				"rock_hi": _c("b48ab0"), "rock_lo": _c("6a4478"), "edge": _c("180c2a"),
				"deco": _c("3c2054"), "deco2": _c("ffeec4")}
		"forest_night":
			return {"cap_hi": _c("b4e098"), "cap_mid": _c("4a8c60"), "cap_lo": _c("245850"),
				"fill_hi": _c("6c6c88"), "fill_mid": _c("3e4268"), "fill_lo": _c("181c38"),
				"rock_hi": _c("8c9cb4"), "rock_lo": _c("4c5878"), "edge": _c("10142c"),
				"deco": _c("2c3258"), "deco2": _c("dcecf0")}
		"coast":
			return {"cap_hi": _c("f3e3a8"), "cap_mid": _c("dcc27f"), "cap_lo": _c("b89a5c"),
				"fill_hi": _c("a98a63"), "fill_mid": _c("8f7152"), "fill_lo": _c("5e4a3c"),
				"rock_hi": _c("b7b2a3"), "rock_lo": _c("7d786e"), "edge": _c("3b3030"),
				"deco": _c("3f7a5a"), "deco2": _c("f2a7a0")}
		"peak":
			return {"cap_hi": _c("ffffff"), "cap_mid": _c("dfe8f5"), "cap_lo": _c("a9bad6"),
				"fill_hi": _c("6f7a99"), "fill_mid": _c("5a6483"), "fill_lo": _c("39405a"),
				"rock_hi": _c("97a3bf"), "rock_lo": _c("6b7591"), "edge": _c("252a3d"),
				"deco": _c("cfe9ff"), "deco2": _c("9fe7ff")}
		"lair":             # ash and hot stone
			return {"cap_hi": _c("c07a52"), "cap_mid": _c("8a4a3a"), "cap_lo": _c("5a2c2c"),
				"fill_hi": _c("4a2a30"), "fill_mid": _c("361c24"), "fill_lo": _c("1e0f16"),
				"rock_hi": _c("6e4440"), "rock_lo": _c("4a2c2e"), "edge": _c("12080c"),
				"deco": _c("5a2c2c"), "deco2": _c("ff9a3c")}
		"caves":
			return {"cap_hi": _c("7fd08a"), "cap_mid": _c("4e9a63"), "cap_lo": _c("2f5e45"),
				"fill_hi": _c("4d3f55"), "fill_mid": _c("3c3145"), "fill_lo": _c("251e2c"),
				"rock_hi": _c("6b5d73"), "rock_lo": _c("4a3e52"), "edge": _c("150f1a"),
				"deco": _c("4a3e52"), "deco2": _c("7ee9ff")}
		"heaven":           # pale stone of the winged people
			return {"cap_hi": _c("d2ea9a"), "cap_mid": _c("86bf6e"), "cap_lo": _c("4f8a5c"),
				"fill_hi": _c("e0d6c2"), "fill_mid": _c("b9ab9c"), "fill_lo": _c("7c7084"),
				"rock_hi": _c("efe8d8"), "rock_lo": _c("9a8f98"), "edge": _c("4a4058"),
				"deco": _c("5f9a62"), "deco2": _c("ffe08a")}
		"sky":
			return {"cap_hi": _c("c9f0c8"), "cap_mid": _c("8fcf9a"), "cap_lo": _c("5d9a7a"),
				"fill_hi": _c("b3a3d9"), "fill_mid": _c("9282c2"), "fill_lo": _c("5d5088"),
				"rock_hi": _c("c7b9e8"), "rock_lo": _c("7a6aa8"), "edge": _c("3a2f5c"),
				"deco": _c("6fae7f"), "deco2": _c("ffe08a")}
		"hub":
			return {"cap_hi": _c("a8e06a"), "cap_mid": _c("6fb34a"), "cap_lo": _c("3f7a38"),
				"fill_hi": _c("9b6a45"), "fill_mid": _c("7d5236"), "fill_lo": _c("4e3224"),
				"rock_hi": _c("a7a29a"), "rock_lo": _c("77726c"), "edge": _c("2a1c16"),
				"deco": _c("5b3a26"), "deco2": _c("ffd166")}
		_:
			return {"cap_hi": _c("bfe077"), "cap_mid": _c("5ca044"), "cap_lo": _c("34693a"),
				"fill_hi": _c("8f6847"), "fill_mid": _c("5f4236"), "fill_lo": _c("2a1f24"),
				"rock_hi": _c("a5aeb0"), "rock_lo": _c("565a68"), "edge": _c("21171a"),
				"deco": _c("4a3330"), "deco2": _c("f6e27a")}

## level: the level root. biome: palette key. base_y: the world bottom ground is extended to.
## extend: false keeps floating islands (sky).
static func build(level: Node, biome: String, base_y: float, extend: bool = true) -> Node2D:
	var terrain := level.get_node_or_null("Terrain") as Node2D
	if terrain == null:
		return null
	var solids: Array = []   # Array[Rect2]
	var bodies: Array = []
	for body in terrain.get_children():
		if not (body is StaticBody2D) or body.is_in_group(FILL_GROUP):
			continue
		var cs := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs == null or not (cs.shape is RectangleShape2D) or cs.one_way_collision or cs.disabled:
			continue
		var sz: Vector2 = (cs.shape as RectangleShape2D).size
		var c: Vector2 = (body as Node2D).global_position + cs.position
		solids.append(Rect2(c - sz * 0.5, sz))
		bodies.append(body)
	if solids.is_empty():
		return null
	var deco: Array = []   # visual-only rock (G channel)
	var obstacles := _obstacles(level, terrain)
	for i in solids.size():
		var r: Rect2 = solids[i]
		var trial := r.end.y < -1500.0
		if r.size.x < 20.0 or trial:
			continue   # tiny bits and the trial rooms high above stay as they are
		var below_free := _free_below(r, i, solids, obstacles, base_y)
		if extend and below_free >= base_y - r.end.y - 0.5 and base_y - r.end.y > 8.0:
			var ext := Rect2(r.position.x, r.end.y - 1.0, r.size.x, base_y - r.end.y + 1.0)
			_add_fill_body(terrain, ext)
			solids.append(ext)
		else:
			_add_underside(r, solids, obstacles, deco, 40.0 if not extend else 22.0)
	# hide the old box art
	for b in bodies:
		for ch in b.get_children():
			if ch is CanvasItem and not (ch is CollisionShape2D):
				(ch as CanvasItem).visible = false
	return _paint(level, solids, deco, biome)

static func _obstacles(level: Node, terrain: Node) -> Array:
	var out: Array = []
	for n in level.find_children("*", "CollisionObject2D", true, false):
		if n.get_parent() == terrain or n.is_in_group("player"):
			continue
		var path := str(n.get_script().resource_path) if n.get_script() else ""
		if path.ends_with("no_fly_zone.gd") or path.ends_with("trial_room.gd") or path.ends_with("boss_arena.gd"):
			continue
		for cs in n.find_children("*", "CollisionShape2D", false, false):
			var s := (cs as CollisionShape2D).shape
			if s == null:
				continue
			var rr := s.get_rect()
			var gr := Rect2((cs as Node2D).global_position + rr.position, rr.size)
			if gr.size.x > 1500.0:
				continue
			out.append(gr)
		if n is CollisionObject2D and n.find_children("*", "CollisionShape2D", false, false).is_empty():
			out.append(Rect2((n as Node2D).global_position - Vector2(12, 12), Vector2(24, 24)))
	# things without collision that still mark playable space below (markers, signs, spawns)
	for n in level.find_children("*", "Marker2D", true, false):
		out.append(Rect2((n as Node2D).global_position - Vector2(16, 16), Vector2(32, 32)))
	return out

## How far down from the bottom of r the column under it is empty.
static func _free_below(r: Rect2, idx: int, solids: Array, obstacles: Array, base_y: float) -> float:
	var col := Rect2(r.position.x + 1.0, r.end.y + 1.0, r.size.x - 2.0, maxf(1.0, base_y - r.end.y + 400.0))
	var free := base_y - r.end.y + 400.0
	for j in solids.size():
		if j == idx:
			continue
		var s: Rect2 = solids[j]
		if s.position.y < r.end.y - 0.5:
			continue   # a neighbour beside it (a wall running past), not something below
		if col.intersects(s):
			free = minf(free, s.position.y - r.end.y)
	for o in obstacles:
		if col.intersects(o):
			free = minf(free, (o as Rect2).position.y - r.end.y)
	return free

static func _add_fill_body(terrain: Node, r: Rect2) -> void:
	var b := StaticBody2D.new()
	b.name = "Fill_%d_%d" % [int(r.position.x), int(r.position.y)]
	b.add_to_group(FILL_GROUP)
	b.position = r.get_center()
	b.collision_layer = 1
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	b.add_child(cs)
	terrain.add_child(b)

## A tapered rock underside (visual only) that never reaches into space something uses.
static func _add_underside(r: Rect2, solids: Array, obstacles: Array, deco: Array, max_depth: float) -> void:
	if r.size.x > 420.0 or r.size.y > 70.0:
		return   # ceilings and big masses look fine as they are
	var free := 9999.0
	var col := Rect2(r.position.x, r.end.y + 1.0, r.size.x, max_depth + 80.0)
	for s in solids:
		if s != r and col.intersects(s):
			free = minf(free, (s as Rect2).position.y - r.end.y)
	for o in obstacles:
		if col.intersects(o):
			free = minf(free, (o as Rect2).position.y - r.end.y)
	var depth := minf(minf(max_depth, r.size.x * 0.45), free - 56.0)
	if depth < 6.0:
		return
	var rows := int(depth / CELL)
	for k in rows:
		var t := float(k + 1) / float(rows)
		var inset := r.size.x * 0.5 * pow(t, 1.6) * 0.92
		var w := r.size.x - inset * 2.0
		if w < 4.0:
			break
		deco.append(Rect2(r.position.x + inset, r.end.y + k * CELL, w, CELL))

static func _paint(level: Node, solids: Array, deco: Array, biome: String) -> Node2D:
	var root := Node2D.new()
	root.name = "TerrainArt"
	root.z_index = -1
	var all: Array = solids + deco
	var bounds: Rect2 = all[0]
	for r in all:
		bounds = bounds.merge(r)
	var pal := palette(biome)
	var style: int = STYLES.get(biome, 0)
	var x0 := int(floor(bounds.position.x / CHUNK))
	var x1 := int(floor(bounds.end.x / CHUNK))
	var y0 := int(floor(bounds.position.y / CHUNK))
	var y1 := int(floor(bounds.end.y / CHUNK))
	var cells := CHUNK / CELL + PAD * 2
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var org := Vector2(cx * CHUNK, cy * CHUNK)
			var area := Rect2(org - Vector2.ONE * PAD * CELL, Vector2.ONE * (CHUNK + PAD * CELL * 2))
			var img: Image = null
			for pass_i in 2:
				var list: Array = solids if pass_i == 0 else deco
				for r in list:
					var rr := r as Rect2
					if not area.intersects(rr):
						continue
					if img == null:
						img = Image.create(cells, cells, false, Image.FORMAT_RG8)
					var a := ((rr.position - org) / CELL).floor() + Vector2.ONE * PAD
					var b := ((rr.end - org) / CELL).ceil() + Vector2.ONE * PAD
					a = a.clamp(Vector2.ZERO, Vector2.ONE * cells)
					b = b.clamp(Vector2.ZERO, Vector2.ONE * cells)
					if b.x <= a.x or b.y <= a.y:
						continue
					var rect := Rect2i(Vector2i(a), Vector2i(b - a))
					if pass_i == 0:
						img.fill_rect(rect, Color(1, 0, 0))
					else:
						# visual rock never overwrites real ground
						for yy in range(rect.position.y, rect.end.y):
							for xx in range(rect.position.x, rect.end.x):
								if img.get_pixel(xx, yy).r < 0.5:
									img.set_pixel(xx, yy, Color(0, 1, 0))
			if img == null:
				continue
			# skip chunks whose own area (without padding) has nothing to draw
			var cr := ColorRect.new()
			cr.name = "Chunk_%d_%d" % [cx, cy]
			cr.position = org - Vector2(0, 24)
			cr.size = Vector2(CHUNK, CHUNK + 24)
			cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var mat := ShaderMaterial.new()
			mat.shader = SHADER
			mat.set_shader_parameter("mask", ImageTexture.create_from_image(img))
			mat.set_shader_parameter("depth_map", _depth_map(img))
			mat.set_shader_parameter("origin", org)
			mat.set_shader_parameter("draw_origin", org - Vector2(0, 24))
			mat.set_shader_parameter("pad", PAD)
			mat.set_shader_parameter("style", style)
			for k in pal:
				mat.set_shader_parameter(k, pal[k])
			cr.material = mat
			root.add_child(cr)
	level.add_child(root)
	if biome.begins_with("forest"):
		GroundDeco.grow(level, solids, {"forest": "day", "forest_evening": "evening", "forest_night": "night", "forest_dream": "dream"}[biome])
	# draw right under the terrain bodies so props and actors stay in front
	var terrain := level.get_node_or_null("Terrain")
	if terrain:
		level.move_child(root, terrain.get_index())
	return root

## Distance to the nearest open air for a chunk, on a coarse 16 px grid (blurred by the
## linear filter): soil gets darker away from every surface, not only below the top one.
static func _depth_map(mask: Image) -> ImageTexture:
	const K := 8                          # mask cells per depth cell
	var n := int(ceil(mask.get_width() / float(K)))
	var d := PackedFloat32Array()
	d.resize(n * n)
	for y in n:
		for x in n:
			var c := mask.get_pixel(mini(x * K + 4, mask.get_width() - 1), mini(y * K + 4, mask.get_height() - 1))
			d[y * n + x] = 128.0 if c.r > 0.5 or c.g > 0.5 else 0.0
	for y in n:
		for x in n:
			var i := y * n + x
			if x > 0: d[i] = minf(d[i], d[i - 1] + 16.0)
			if y > 0: d[i] = minf(d[i], d[i - n] + 16.0)
			if x > 0 and y > 0: d[i] = minf(d[i], d[i - n - 1] + 22.6)
			if x < n - 1 and y > 0: d[i] = minf(d[i], d[i - n + 1] + 22.6)
	var img := Image.create(n, n, false, Image.FORMAT_R8)
	for y in range(n - 1, -1, -1):
		for x in range(n - 1, -1, -1):
			var i := y * n + x
			if x < n - 1: d[i] = minf(d[i], d[i + 1] + 16.0)
			if y < n - 1: d[i] = minf(d[i], d[i + n] + 16.0)
			if x < n - 1 and y < n - 1: d[i] = minf(d[i], d[i + n + 1] + 22.6)
			if x > 0 and y < n - 1: d[i] = minf(d[i], d[i + n - 1] + 22.6)
			img.set_pixel(x, y, Color(d[i] / 128.0, 0, 0))
	return ImageTexture.create_from_image(img)

## Small one-way ledges (hub playground, boss rush) drawn as little islands in the same style.
static func skin_ledges(level: Node, container: Node, biome: String) -> Node2D:
	if container == null:
		return null
	var rects: Array = []
	var deco: Array = []
	for body in container.get_children():
		if not (body is StaticBody2D):
			continue
		var cs := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs == null or not (cs.shape is RectangleShape2D) or not cs.one_way_collision:
			continue
		var sz: Vector2 = (cs.shape as RectangleShape2D).size
		var c: Vector2 = (body as Node2D).global_position + cs.position
		var r := Rect2(c - sz * 0.5, sz)
		rects.append(r)
		for ch in body.get_children():
			if ch is CanvasItem and not (ch is CollisionShape2D):
				(ch as CanvasItem).visible = false
	for r in rects:
		_add_underside(r, [], [], deco, 14.0)
	if rects.is_empty():
		return null
	var n := _paint(level, rects, deco, biome)
	n.name = "LedgeArt"
	return n
