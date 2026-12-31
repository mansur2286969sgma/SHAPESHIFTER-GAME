class_name SwingVine
extends Node2D

## A vine to swing on. Jump into it: the human catches it. Left / right swing, up / down climb,
## jump lets go and flies on with the speed of the swing. Its position is the hook at the top.

var length := 130.0
var angle := 0.0
var speed := 0.0                  # radians a second
var pump := 0.0
var rider: Node2D = null
var _t := 0.0

## Put a tree under the vine: its bough holds the hook
func grow_tree(look := "", flip := false) -> SwingVine:
	var s := Sprite2D.new()
	s.texture = load("res://scripts/core/sprite_loader.gd").load_texture_safe("res://assets/sprites/objects/vine_tree%s.png" % look)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = false
	s.flip_h = flip
	s.position = Vector2(-(420.0 - 106.0) if flip else -106.0, -126.0)
	s.z_index = -3
	add_child(s)
	# the trunk goes on down, out of sight
	for k in 3:
		var t: Sprite2D = s.duplicate()
		t.region_enabled = true
		t.region_rect = Rect2(0, 500, 420, 150)
		t.position.y += 650.0 + k * 148.0
		t.z_index = -4
		add_child(t)
	return self

static func make(x: float, y: float, long: float) -> SwingVine:
	var v := SwingVine.new()
	v.position = Vector2(x, y)
	v.length = long
	v._t = x
	return v

func _ready() -> void:
	add_to_group("swing_vines")
	z_index = -1

func point(along: float) -> Vector2:
	return global_position + Vector2(sin(angle), cos(angle)) * along

## How far down the vine a body touches it, -1 = not at all
func touch(p: Vector2) -> float:
	var rel := p - global_position
	if rel.y < 20.0 or rel.length() > length + 10.0:
		return -1.0
	var along := rel.dot(Vector2(sin(angle), cos(angle)))
	return clampf(along, 24.0, length) if point(along).distance_to(p) < 13.0 else -1.0

func push(v: Vector2) -> void:
	speed += clampf(v.x / length, -2.6, 2.6)

func speed_at(along: float) -> Vector2:
	return Vector2(cos(angle), -sin(angle)) * speed * along

func _physics_process(delta: float) -> void:
	_t += delta
	var g := -900.0 / length * sin(angle)
	if rider != null:
		g += pump * 3.4
		speed *= exp(-0.35 * delta)
	else:
		pump = 0.0
		g += sin(_t * 1.1) * 0.12
		speed *= exp(-1.6 * delta)
	speed += g * delta
	angle = clampf(angle + speed * delta, -1.25, 1.25)
	if absf(angle) >= 1.25:
		speed = 0.0
	queue_redraw()

func _draw() -> void:
	var dir := Vector2(sin(angle), cos(angle))
	var side := Vector2(dir.y, -dir.x)
	var n := int(length / 6.0)
	var last := Vector2.ZERO
	for i in range(1, n + 1):
		var k := float(i) / n
		# an empty vine hangs in a soft curve, a loaded one is tight
		var bend := sin(k * PI) * (0.0 if rider else speed * -4.0) + sin(k * 9.0) * 1.2
		var p := (dir * length * k + side * bend).round()
		draw_line(last, p, Color("1f3a2c"), 5.0)
		draw_line(last, p, Color("5a8f4a") if i % 3 else Color("7fb45c"), 3.0)
		if i % 3 == 0:
			var s := 1.0 if i % 2 else -1.0
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(s * 7, -3), p + Vector2(s * 9, 2), p + Vector2(s * 3, 4)]), Color("4a9a62"))
			draw_line(p, p + Vector2(s * 7, 0), Color("8fd07a"), 1.0)
		last = p
	draw_rect(Rect2(last - Vector2(3, 2), Vector2(6, 5)), Color("3c6b3c"))
	draw_rect(Rect2(-7, -4, 14, 6), Color("432c24"))
	draw_rect(Rect2(-6, -4, 12, 3), Color("8a5a3a"))
