class_name WaterSurfaceFX
extends Node2D

## Animated water: a wavy light line along the surface, glints that drift along it,
## and (deep water only) bubbles rising from the bottom. Added by WaterZone.

var size := Vector2(300, 120)
var deep := true
var _t := 0.0
var _bubbles: Array = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	z_index = 6
	_rng.randomize()
	if deep:
		for i in int(clampf(size.x * size.y / 6000.0, 2.0, 14.0)):
			_bubbles.append(_new_bubble(true))

func _new_bubble(anywhere: bool) -> Vector3:
	var x := _rng.randf_range(-size.x * 0.5 + 4.0, size.x * 0.5 - 4.0)
	var y := _rng.randf_range(-size.y * 0.5 + 6.0, size.y * 0.5) if anywhere else size.y * 0.5 - 2.0
	return Vector3(x, y, _rng.randf_range(12.0, 26.0))

func _process(delta: float) -> void:
	_t += delta
	for i in _bubbles.size():
		var b: Vector3 = _bubbles[i]
		b.y -= b.z * delta
		b.x += sin(_t * 3.0 + b.z) * 6.0 * delta
		if b.y < -size.y * 0.5 + 3.0:
			b = _new_bubble(false)
		_bubbles[i] = b
	# only redraw when on screen
	var cam := get_viewport().get_camera_2d()
	if cam and absf(cam.get_screen_center_position().x - global_position.x) > size.x * 0.5 + 300.0:
		return
	queue_redraw()

func _draw() -> void:
	var top := -size.y * 0.5
	var x := -size.x * 0.5
	var prev := Vector2(x, top + sin(_t * 2.0 + x * 0.08) * 1.0)
	var step := 4.0
	while x < size.x * 0.5:
		x = minf(x + step, size.x * 0.5)
		var y := top + sin(_t * 2.0 + x * 0.08) * 1.0 + sin(_t * 1.3 + x * 0.03) * 0.6
		draw_line(prev, Vector2(x, y), Color(0.75, 0.92, 1.0, 0.55), 1.0)
		prev = Vector2(x, y)
	# glints sliding along the surface
	var n := int(size.x / 40.0) + 1
	for k in n:
		var gx := fposmod(k * 40.0 + _t * 14.0 * (1.0 if k % 2 == 0 else -0.7), size.x) - size.x * 0.5
		var a := 0.4 + 0.4 * sin(_t * 3.0 + k)
		draw_rect(Rect2(gx, top + 2.0, 3, 1), Color(1, 1, 1, a * 0.6))
	for b in _bubbles:
		draw_rect(Rect2(b.x, b.y, 1, 1), Color(0.8, 0.95, 1.0, 0.7))
		if b.z > 20.0:
			draw_rect(Rect2(b.x - 1, b.y + 1, 3, 1), Color(0.8, 0.95, 1.0, 0.25))
