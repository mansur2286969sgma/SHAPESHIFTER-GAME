class_name UpdraftZone
extends Area2D

## Rising warm air: a gliding Squirrel inside is lifted up (to the top of the zone).
## Other forms just feel a gentle push. Leaves drift upward so you can see it.

@export var zone_size: Vector2 = Vector2(80, 400)
@export var rise_speed: float = 170.0

var _bodies: Array = []
var _leaves: Array = []
var _t := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = zone_size
	cs.shape = r
	add_child(cs)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	z_index = -1
	for i in int(zone_size.y / 26.0):
		_leaves.append(Vector3(randf_range(-zone_size.x * 0.45, zone_size.x * 0.45), randf_range(-zone_size.y * 0.5, zone_size.y * 0.5), randf()))

func _on_enter(b: Node2D) -> void:
	if b.is_in_group("player"):
		_bodies.append(b)
		if "in_updraft" in b:
			b.in_updraft = true

func _on_exit(b: Node2D) -> void:
	_bodies.erase(b)
	if "in_updraft" in b:
		b.in_updraft = false

func _physics_process(delta: float) -> void:
	_t += delta
	for b in _bodies:
		if not is_instance_valid(b):
			continue
		var top := global_position.y - zone_size.y * 0.5
		if "is_gliding" in b and b.is_gliding:
			if b.global_position.y > top + 8.0:
				b.velocity.y = move_toward(b.velocity.y, -rise_speed, 1400.0 * delta)
			else:
				b.velocity.y = minf(b.velocity.y, 0.0)
		elif b.velocity.y > 0.0:
			b.velocity.y = maxf(b.velocity.y - 600.0 * delta, 0.0) if b.velocity.y < 120.0 else b.velocity.y * 0.985
	for i in _leaves.size():
		var l: Vector3 = _leaves[i]
		l.y -= (40.0 + l.z * 30.0) * delta
		if l.y < -zone_size.y * 0.5:
			l.y = zone_size.y * 0.5
			l.x = randf_range(-zone_size.x * 0.45, zone_size.x * 0.45)
		_leaves[i] = l
	queue_redraw()

func _draw() -> void:
	var h := zone_size * 0.5
	draw_rect(Rect2(-h, zone_size), Color(0.75, 1.0, 0.85, 0.06))
	for k in 3:
		var x := -h.x + zone_size.x * (0.25 + 0.25 * k) + sin(_t * 2.0 + k) * 4.0
		draw_line(Vector2(x, h.y), Vector2(x, -h.y), Color(0.8, 1.0, 0.9, 0.08), 2.0)
	for l in _leaves:
		var c := Color(0.55, 0.85, 0.45, 0.7) if l.z > 0.5 else Color(0.85, 0.7, 0.35, 0.7)
		var p := Vector2(l.x + sin(_t * 3.0 + l.z * 6.0) * 5.0, l.y)
		draw_rect(Rect2(p, Vector2(2, 2)), c)
