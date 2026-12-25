class_name CampProps

## Things the bandits build: plank floors, crates, watchtowers, lanterns, sleepers.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

static func picture(id: String, pos: Vector2, z := -5) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s.png" % id)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = pos
	s.z_index = z
	return s

static func _body(size: Vector2, one_way: bool) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.one_way_collision = one_way
	b.add_child(cs)
	return b

## A plank floor from x0 to x1, its top at y. legs: posts down to that height (0 = none)
static func planks(level: Node, x0: float, x1: float, y: float, legs := 0.0) -> void:
	var b := _body(Vector2(x1 - x0, 10), true)
	b.position = Vector2((x0 + x1) * 0.5, y + 5.0)
	b.z_index = -2
	var s := picture("plank", Vector2.ZERO, 0)
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, x1 - x0, 12)
	b.add_child(s)
	if legs != 0.0 and legs > y:
		for x in [-(x1 - x0) * 0.5 + 6.0, (x1 - x0) * 0.5 - 11.0]:
			var p := ColorRect.new()
			p.color = Color("6b4a36")
			p.size = Vector2(5, legs - y - 5.0)
			p.position = Vector2(x, 5)
			p.show_behind_parent = true
			var dark := ColorRect.new()
			dark.color = Color("432c24")
			dark.size = Vector2(2, p.size.y)
			dark.position.x = 3
			p.add_child(dark)
			b.add_child(p)
	level.add_child(b)

## Stacks of crates: [x, how many]. Two are higher than a man's eyes.
static func crates(level: Node, list: Array, ground := 300.0) -> void:
	for spec in list:
		for i in spec[1]:
			var b := _body(Vector2(32, 28), false)
			b.position = Vector2(spec[0], ground - 14.0 - i * 28.0)
			b.add_child(picture("crate", Vector2.ZERO, 0))
			b.z_index = -1
			level.add_child(b)

## Wall behind a room: a repeated tile
static func wall(level: Node, tile: String, r: Rect2, z := -6) -> void:
	var w := picture(tile, r.position, z)
	w.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	w.region_enabled = true
	w.region_rect = Rect2(Vector2.ZERO, r.size)
	w.centered = false
	level.add_child(w)

static func lantern(level: Node, x: float, ground: float) -> void:
	var s := picture("lantern_post", Vector2(x, ground - 27.0))
	level.add_child(s)
	if Settings.lighting:
		Lighting.add_light(s, Color(1.0, 0.75, 0.4), 0.8, 0.7, Vector2(5, -13))

static func sleeper(level: Node, x: float, ground: float, flip := false) -> void:
	var s := _Sleeper.new()
	s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/sleeper.png")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.hframes = 2
	s.position = Vector2(x, ground - 9.0)
	s.flip_h = flip
	s.z_index = -4
	level.add_child(s)

class _Sleeper extends Sprite2D:
	var _t := randf() * 4.0
	func _process(delta: float) -> void:
		_t += delta
		frame = 1 if fmod(_t, 2.6) > 1.3 else 0
		queue_redraw()
	func _draw() -> void:
		var k := fmod(_t, 2.6) / 2.6
		UIStyle.draw_text(self, Vector2((14.0 if flip_h else -22.0) + k * 5.0, -10.0 - k * 12.0).round(), "z", 8, Color(0.85, 0.92, 1.0, 1.0 - k))
