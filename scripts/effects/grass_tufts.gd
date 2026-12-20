class_name GrassTufts
extends Node2D

## Little grass blades along every "GrassTop" strip of a level. They sway in the wind
## and bend away from the hero as they walk through. Only blades near the camera are drawn.

var _blades: PackedVector3Array = PackedVector3Array()   # x, y (root), height
var _seed: PackedFloat32Array = PackedFloat32Array()
var _t := 0.0
var _player: Node2D = null

static func add_to(level: Node) -> GrassTufts:
	var g := GrassTufts.new()
	g.name = "GrassTufts"
	level.add_child(g)
	g.call_deferred("collect", level)
	return g

func collect(level: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for n in level.find_children("GrassTop", "", true, false):
		if not (n is Control):
			continue
		var c := n as Control
		var r := c.get_global_rect()
		var x := r.position.x + 2.0
		while x < r.end.x - 2.0:
			if rng.randf() < 0.7:
				_blades.append(Vector3(x, r.position.y + 1.0, rng.randf_range(3.0, 7.0)))
				_seed.append(rng.randf() * TAU)
			x += rng.randf_range(2.0, 5.0)
	var ps = get_tree().get_nodes_in_group("player")
	if not ps.is_empty():
		_player = ps[0]

func _ready() -> void:
	top_level = true
	z_index = 6

func _process(delta: float) -> void:
	_t += delta
	if _player == null or not is_instance_valid(_player):
		var ps = get_tree().get_nodes_in_group("player")
		_player = ps[0] if not ps.is_empty() else null
	queue_redraw()

func _draw() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null or _blades.is_empty():
		return
	var c := cam.get_screen_center_position()
	var x0 := c.x - 260.0
	var x1 := c.x + 260.0
	var pp := _player.global_position if _player else Vector2(-99999, 0)
	var feet: float = pp.y + (_player.current_form.collider_size.y * 0.5 if _player and "current_form" in _player and _player.current_form else 12.0)
	for i in _blades.size():
		var b := _blades[i]
		if b.x < x0 or b.x > x1:
			continue
		var sway := sin(_t * 1.8 + b.x * 0.05 + _seed[i]) * 1.2
		# bend away from the hero's feet
		var dx := b.x - pp.x
		if absf(dx) < 14.0 and absf(feet - b.y) < 8.0:
			sway += signf(dx + 0.01) * (14.0 - absf(dx)) * 0.35
		var root := Vector2(b.x, b.y)
		var tip := root + Vector2(sway, -b.z)
		var col := Color(0.32, 0.6, 0.32) if _seed[i] < PI else Color(0.4, 0.68, 0.36)
		draw_line(root, root.lerp(tip, 0.5) + Vector2(0, 0), col.darkened(0.15), 1.0)
		draw_line(root.lerp(tip, 0.5), tip, col, 1.0)
