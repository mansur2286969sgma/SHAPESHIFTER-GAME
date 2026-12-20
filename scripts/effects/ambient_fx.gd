class_name AmbientFX
extends Node2D

## Screen-wide ambient particles that follow the camera:
##   "fireflies" - slow glowing dots (forest / village at night)
##   "snow"      - falling snowflakes (peak)
##   "spray"     - drifting sea-spray specks (coast)
##   "spores"    - glowing cave spores (caves)
##   "leaves"    - tumbling leaves (forest / village)
##   "wisps"     - small cloud wisps drifting past (sky ruins)
## Particles live in a box around the camera and wrap around, so the effect is endless and cheap.

@export var kind: String = "fireflies"
@export var count: int = 40

const BOX := Vector2(560, 340)

var _parts: Array = []
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()
var _center := Vector2.ZERO

static func add_to(level: Node, fx_kind: String, n: int = 40) -> AmbientFX:
	var fx := AmbientFX.new()
	fx.kind = fx_kind
	fx.count = n
	fx.name = "AmbientFX"
	level.add_child(fx)
	return fx

func _ready() -> void:
	top_level = true
	z_index = 30 if kind in ["snow", "leaves"] else 3
	_rng.randomize()
	for i in count:
		var p0 := Vector2(_rng.randf_range(0.0, BOX.x), _rng.randf_range(0.0, BOX.y))
		_parts.append({
			"p": p0,
			"w": p0,
			"s": _rng.randf_range(0.6, 1.4),
			"ph": _rng.randf() * TAU,
		})

func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_2d()
	if cam:
		_center = cam.get_screen_center_position()
	else:
		_center = get_viewport_rect().size * 0.5 # menus without a camera
	global_position = _center - BOX * 0.5
	var origin: Vector2 = global_position
	for q in _parts:
		var s: float = q["s"]
		var ph: float = q["ph"]
		var vel := Vector2.ZERO
		match kind:
			"snow":
				vel = Vector2(sin(_t * 0.8 + ph) * 10.0 - 6.0, 22.0 * s)
			"spray":
				vel = Vector2(-12.0 * s, sin(_t + ph) * 4.0)
			"spores":
				vel = Vector2(sin(_t * 0.5 + ph) * 5.0, -6.0 * s)
			"leaves":
				vel = Vector2(sin(_t * 1.3 + ph) * 18.0 + 8.0, 14.0 * s + cos(_t * 2.1 + ph) * 6.0)
			"wisps":
				vel = Vector2(-10.0 * s - 4.0, sin(_t * 0.3 + ph) * 2.0)
			_:
				vel = Vector2(sin(_t * 0.7 + ph) * 8.0, cos(_t * 0.5 + ph * 1.7) * 6.0)
		# Particles live in world space (so they don't slide with the camera) and wrap around the box
		var wp: Vector2 = q["w"] + vel * delta
		var rel: Vector2 = wp - origin
		rel = Vector2(fposmod(rel.x, BOX.x), fposmod(rel.y, BOX.y))
		q["w"] = origin + rel
		q["p"] = rel
	queue_redraw()

func _draw() -> void:
	for q in _parts:
		var p: Vector2 = q["p"]
		var s: float = q["s"]
		match kind:
			"snow":
				var c := Color(0.95, 0.97, 1.0, 0.55 + 0.25 * s)
				var sz := 1.0 if s < 1.0 else 2.0
				draw_rect(Rect2(p, Vector2(sz, sz)), c)
			"spray":
				draw_rect(Rect2(p, Vector2(1, 1)), Color(0.8, 0.9, 1.0, 0.35))
			"spores":
				var a2 := 0.3 + 0.7 * absf(sin(_t * 1.2 + float(q["ph"])))
				var col := Color(0.4, 0.9, 1.0, a2) if s < 1.0 else Color(0.75, 0.55, 1.0, a2)
				draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(col.r, col.g, col.b, a2 * 0.2))
				draw_rect(Rect2(p, Vector2(1, 1)), col)
			"leaves":
				# a 3px leaf that tumbles (flips between wide and thin)
				var ph2: float = float(q["ph"])
				var flip := absf(sin(_t * 3.0 + ph2 * 2.0))
				var cols := [Color(0.55, 0.72, 0.3, 0.85), Color(0.82, 0.62, 0.25, 0.85), Color(0.7, 0.4, 0.2, 0.85)]
				var lc: Color = cols[int(ph2 * 10.0) % 3]
				var w: float = 1.0 + round(flip * 2.0)
				draw_rect(Rect2(p, Vector2(w, 2)), lc)
				draw_rect(Rect2(p + Vector2(w, 0), Vector2(1, 1)), lc.darkened(0.3))
			"wisps":
				var wa := 0.10 + 0.08 * s
				var wl := 18.0 * s + 10.0
				draw_rect(Rect2(p, Vector2(wl, 2)), Color(0.9, 0.88, 1.0, wa))
				draw_rect(Rect2(p + Vector2(wl * 0.2, -1), Vector2(wl * 0.5, 1)), Color(0.95, 0.94, 1.0, wa * 0.8))
			_:
				var a := 0.35 + 0.65 * absf(sin(_t * 1.6 + float(q["ph"])))
				draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(0.85, 1.0, 0.5, a * 0.25))
				draw_rect(Rect2(p, Vector2(1, 1)), Color(0.95, 1.0, 0.65, a))
