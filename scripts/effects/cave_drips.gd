class_name CaveDrips
extends Node2D

## Water drips from cave ceilings near the camera: a drop forms under the rock, falls,
## and splashes on the floor with a tiny ring. Finds ceilings and floors with raycasts,
## so it works in any level without placing anything by hand.

const MAX_DROPS := 10

var _drops: Array = []   # {p: Vector2, vy, floor_y, form (0..1 growing), state}
var _rings: Array = []   # {p, t}
var _spawn_t := 0.0
var _rng := RandomNumberGenerator.new()

static func add_to(level: Node) -> CaveDrips:
	var d := CaveDrips.new()
	d.name = "CaveDrips"
	level.add_child(d)
	return d

func _ready() -> void:
	top_level = true
	z_index = 4
	_rng.randomize()

func _physics_process(delta: float) -> void:
	_spawn_t -= delta
	if _spawn_t <= 0.0 and _drops.size() < MAX_DROPS:
		_spawn_t = _rng.randf_range(0.25, 0.6)
		_try_spawn()
	for d in _drops:
		if d["state"] == 0:
			d["form"] += delta * 1.2
			if d["form"] >= 1.0:
				d["state"] = 1
		else:
			d["vy"] += 700.0 * delta
			d["p"].y += d["vy"] * delta
	for i in range(_drops.size() - 1, -1, -1):
		var d = _drops[i]
		if d["state"] == 1 and d["p"].y >= d["floor_y"]:
			_rings.append({"p": Vector2(d["p"].x, d["floor_y"]), "t": 0.0})
			_drops.remove_at(i)
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i]["t"] += delta
		if _rings[i]["t"] > 0.4:
			_rings.remove_at(i)
	queue_redraw()

func _try_spawn() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var c := cam.get_screen_center_position()
	var x := c.x + _rng.randf_range(-230.0, 230.0)
	var space := get_world_2d().direct_space_state
	var from := Vector2(x, c.y + _rng.randf_range(-60.0, 60.0))
	var up := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, -260))
	up.collision_mask = 2
	var hit_up := space.intersect_ray(up)
	if hit_up.is_empty():
		return
	var top: Vector2 = hit_up["position"]
	var down := PhysicsRayQueryParameters2D.create(top + Vector2(0, 2), top + Vector2(0, 400))
	down.collision_mask = 2
	var hit_dn := space.intersect_ray(down)
	if hit_dn.is_empty():
		return
	var fy: float = hit_dn["position"].y
	if fy - top.y < 24.0:
		return
	_drops.append({"p": top + Vector2(0, 1), "vy": 0.0, "floor_y": fy - 1.0, "form": 0.0, "state": 0})

func _draw() -> void:
	var col := Color(0.55, 0.8, 1.0, 0.75)
	for d in _drops:
		var p: Vector2 = d["p"]
		if d["state"] == 0:
			var h: float = 1.0 + float(d["form"]) * 2.0
			draw_rect(Rect2(p - Vector2(0.5, 0), Vector2(1, h)), col)
		else:
			draw_rect(Rect2(p, Vector2(1, 3)), col)
	for r in _rings:
		var t: float = r["t"] / 0.4
		var w := 2.0 + t * 8.0
		var a := 0.6 * (1.0 - t)
		var p2: Vector2 = r["p"]
		draw_rect(Rect2(p2 + Vector2(-w, -1), Vector2(2, 1)), Color(0.6, 0.85, 1.0, a))
		draw_rect(Rect2(p2 + Vector2(w - 2, -1), Vector2(2, 1)), Color(0.6, 0.85, 1.0, a))
		if t < 0.4:
			draw_rect(Rect2(p2 + Vector2(-1, -3 - t * 6.0), Vector2(1, 1)), Color(0.7, 0.9, 1.0, a))
			draw_rect(Rect2(p2 + Vector2(1, -3 - t * 5.0), Vector2(1, 1)), Color(0.7, 0.9, 1.0, a))
