class_name ZoneFX
extends Node2D

## Lightweight animated effect that marks a gameplay zone without a flat colour overlay.
##   "wind"     - pale streaks blowing sideways (No-Fly zones)
##   "sparkle"  - small rising sparkles + faint dotted outline (Free-Switch zones)
## Only animates while the zone is near the camera.

@export var kind: String = "wind"
@export var zone_size: Vector2 = Vector2(200, 140)
@export var color: Color = Color(0.85, 0.92, 1.0, 0.35)
@export var density: float = 1.0 # particles per 1000 px²

var _parts: Array = []
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	z_index = 4
	_rng.seed = int(global_position.x * 13.0 + global_position.y * 7.0)
	var n := clampi(int(zone_size.x * zone_size.y / 1000.0 * density), 4, 160)
	for i in n:
		_parts.append(_new_part(true))

func _new_part(anywhere: bool) -> Dictionary:
	var half := zone_size * 0.5
	var p := Vector2(_rng.randf_range(-half.x, half.x), _rng.randf_range(-half.y, half.y))
	if kind == "wind" and not anywhere:
		p.x = -half.x
	if kind == "sparkle" and not anywhere:
		p.y = half.y
	return {"p": p, "v": _rng.randf_range(0.6, 1.4), "ph": _rng.randf() * TAU, "len": _rng.randf_range(6.0, 16.0)}

func _process(delta: float) -> void:
	if not _near_camera():
		return
	_t += delta
	var half := zone_size * 0.5
	for i in _parts.size():
		var q: Dictionary = _parts[i]
		var p: Vector2 = q["p"]
		var v: float = q["v"]
		var ph: float = q["ph"]
		if kind == "wind":
			p += Vector2(140.0 * v, sin(_t * 2.0 + ph) * 6.0) * delta
		else:
			p += Vector2(sin(_t * 1.5 + ph) * 4.0, -14.0 * v) * delta
		q["p"] = p
		if (kind == "wind" and p.x > half.x) or (kind != "wind" and p.y < -half.y):
			_parts[i] = _new_part(false)
	queue_redraw()

func _near_camera() -> bool:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return true
	var d := (cam.get_screen_center_position() - global_position).abs()
	return d.x < zone_size.x * 0.5 + 320.0 and d.y < zone_size.y * 0.5 + 200.0

func _draw() -> void:
	var half := zone_size * 0.5
	if kind == "wind":
		for q in _parts:
			var a := color
			a.a *= 0.5 + 0.5 * sin(_t * 3.0 + float(q["ph"]))
			var p: Vector2 = q["p"]
			draw_line(p, p + Vector2(float(q["len"]), 0.0), a, 1.0)
	else:
		for q in _parts:
			var a := color
			a.a *= 0.4 + 0.6 * absf(sin(_t * 4.0 + float(q["ph"])))
			var p: Vector2 = q["p"]
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), a)
		# faint dotted outline so the player can see the zone edges
		var c := color
		c.a *= 0.5
		var step := 8.0
		var x := -half.x
		while x < half.x:
			draw_rect(Rect2(Vector2(x, -half.y), Vector2(3, 1)), c)
			draw_rect(Rect2(Vector2(x, half.y - 1), Vector2(3, 1)), c)
			x += step
		var y := -half.y
		while y < half.y:
			draw_rect(Rect2(Vector2(-half.x, y), Vector2(1, 3)), c)
			draw_rect(Rect2(Vector2(half.x - 1, y), Vector2(1, 3)), c)
			y += step
