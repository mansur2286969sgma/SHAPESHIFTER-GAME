class_name Avalanche
extends Node2D

## A river of snow running down a slope, blocks of old snow ride on it. The blocks can be stood
## on: ride one or jump from one to the next. The loose snow itself swallows, that is a fall.

var speed := 120.0
const SPACE := 158.0

var width := 800.0
var drop := 160.0
var kind := "snow"                 # or "lava": crusts of cold stone on a slow river of fire
var failed := Callable()           # what a fall means here; without it PathLevel._slip
var level: StoryLevel
var _t := 0.0
var _blocks: Array = []
var _balls: Array = []
var _rumble := 0.0

func _ready() -> void:
	z_index = -3
	var n := int(ceil((width + 160.0) / SPACE))
	for i in n:
		var b := AnimatableBody2D.new()
		b.collision_layer = 2
		b.collision_mask = 0
		b.sync_to_physics = true
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(104, 12)
		cs.shape = r
		cs.position.y = 6.0
		cs.one_way_collision = true
		b.add_child(cs)
		var s := Sprite2D.new()
		s.texture = StoryLevel.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s_slab_%d.png" % [kind, i % 2])
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position.y = 18.0
		s.z_index = 1
		b.add_child(s)
		b.add_to_group("snow_blocks")
		_blocks.append(b)
		b.position = _place(i)
		add_child(b)
	for i in 26 if kind == "snow" else 0:
		_balls.append([randf() * width, randf_range(-8.0, 16.0), randf_range(2.0, 7.0), randf_range(0.9, 1.5)])

func _line(x: float) -> float:
	return drop * clampf(x / width, 0.0, 1.0)

func _place(i: int) -> Vector2:
	var way := _blocks.size() * SPACE
	var x := fposmod(_t * speed + i * SPACE, maxf(way, width + 160.0)) - 80.0
	return Vector2(x, _line(x) - 2.0)

func _physics_process(delta: float) -> void:
	_t += delta
	for i in _blocks.size():
		_blocks[i].position = _place(i)
	for b in _balls:
		b[0] += speed * b[3] * delta
		if b[0] > width:
			b[0] = 0.0
	queue_redraw()
	var p := level.player
	if p == null:
		return
	var at := p.global_position - global_position
	_rumble -= delta
	if _rumble <= 0.0 and at.x > -420.0 and at.x < width + 200.0:
		_rumble = 0.9
		if kind == "lava":
			return
		if kind == "river":
			return
		AudioManager.play_sfx_pitch("wall_break", 0.45, -9.0)
		p.trigger_screen_shake(1.5, 0.3)
		ParticleBurst.spawn_at(level, global_position + Vector2(10.0, 10.0), 14, Color.WHITE, Color("d4e6f8"), 40.0, 150.0, 1.0, 4, 120.0)
	var foot: float = at.y + p.current_form.collider_size.y * 0.5
	if kind != "lava" and at.x > 0.0 and at.x < width and foot > _line(at.x) + 36.0:
		ParticleBurst.spawn_at(level, p.global_position, 24, Color.WHITE, Color("d4e6f8"), 40.0, 160.0, 0.7, 4, 200.0)
		if kind == "river":
			AudioManager.play_sfx("fish_splash")
		if failed.is_valid():
			failed.call()
		else:
			level._slip(global_position + Vector2(-46.0, -40.0))

func _draw() -> void:
	if kind == "river":
		_draw_river()
		return
	if kind == "lava":
		return                     # the river itself is drawn by Lava
	for q in [[22.0, Color("9cbce0")], [27.0, Color("d4e6f8")], [36.0, Color("b4cfec")], [60.0, Color("8fb0d8")], [110.0, Color("6f93c0")], [190.0, Color("5a80ac")]]:
		var y: float = q[0]
		draw_colored_polygon(PackedVector2Array([Vector2(0, y), Vector2(width, drop + y), Vector2(width, drop + 700.0), Vector2(0, 700)]), q[1])
	# streaks run down with the snow
	for i in 34:
		var x := fposmod(i * 71.0 + _t * speed * (1.0 + (i % 3) * 0.18), width)
		var y := _line(x) + 32.0 + float((i * 37) % 120)
		var w := minf(26.0 + (i % 4) * 9.0, width - x)
		draw_line(Vector2(x, y), Vector2(x + w, y + w * drop / width), Color(1, 1, 1, 0.75 - (i * 37 % 120) * 0.005), 2.0)
	for b in _balls:
		var x: float = b[0]
		var hop := absf(sin(_t * 5.0 * b[3] + b[2])) * 9.0
		var c := Vector2(x, _line(x) + 24.0 + b[1] - hop).round()
		draw_circle(c + Vector2(1, 1), b[2], Color("8fb0d8"))
		draw_circle(c, b[2] - 0.5, Color.WHITE)

func _draw_river() -> void:
	for q in [[14.0, Color("8fd4d8")], [18.0, Color("4aa0b0")], [40.0, Color("3a88a0")], [90.0, Color("2c6c88")], [170.0, Color("20526e")]]:
		var y: float = q[0]
		draw_colored_polygon(PackedVector2Array([Vector2(0, y), Vector2(width, drop + y), Vector2(width, drop + 900.0), Vector2(0, 900)]), q[1])
	var x := 0.0
	while x < width:               # foam runs along the surface
		var h := roundf(sin(x * 0.07 - _t * 5.0) * 2.0)
		draw_rect(Rect2(x, _line(x) + 13.0 + h, minf(6.0, width - x), 3), Color("d8f4f4"))
		x += 6.0
	for i in 30:
		var a := fposmod(i * 83.0 + _t * speed * (0.8 + (i % 3) * 0.2), width)
		var y := _line(a) + 24.0 + float((i * 41) % 110)
		draw_line(Vector2(a, y), Vector2(minf(width, a + 18.0 + (i % 4) * 8.0), y), Color(1, 1, 1, 0.4 - (i * 41 % 110) * 0.003), 2.0)
