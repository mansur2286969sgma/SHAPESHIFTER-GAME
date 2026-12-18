class_name Spark
extends Area2D

## Small glowing pickup scattered along the levels.
## Restores a little stamina; grabbing several in a row builds a streak (rising pitch + bonus).
## Not saved: sparks come back every time you enter a level.

const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

@export var stamina_amount: float = 6.0

var _t: float = 0.0
var _base_y: float = 0.0
var _taken: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 8.0
	cs.shape = c
	add_child(cs)
	_base_y = position.y
	_t = randf() * TAU
	z_index = 2
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_t += delta * 3.0
	position.y = _base_y + sin(_t) * 2.0
	queue_redraw()

func _draw() -> void:
	var pulse := 0.75 + 0.25 * sin(_t * 1.7)
	draw_circle(Vector2.ZERO, 5.0, Color(1.0, 0.85, 0.35, 0.18 * pulse))
	draw_rect(Rect2(-2, -2, 4, 4), Color(1.0, 0.82, 0.3))
	draw_rect(Rect2(-1, -3, 2, 6), Color(1.0, 0.95, 0.6))
	draw_rect(Rect2(-3, -1, 6, 2), Color(1.0, 0.95, 0.6))
	draw_rect(Rect2(-1, -1, 2, 2), Color(1, 1, 1, pulse))

func _on_body_entered(body: Node2D) -> void:
	if _taken or not body.is_in_group("player") or not body.has_method("collect_spark"):
		return
	_taken = true
	body.collect_spark(stamina_amount)
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position, 6, Color(1.0, 0.85, 0.35), Color.WHITE, 25.0, 70.0, 0.25, 2, -40.0)
	queue_free()

## Scatters short arcs of sparks over the tops of a level's terrain blocks.
## Deterministic (based on block names), skips spots inside solid geometry.
static func populate(level: Node2D, terrain_path: String = "Terrain", every_nth: int = 2, max_total: int = 90) -> int:
	var terrain := level.get_node_or_null(terrain_path)
	if terrain == null:
		return 0
	var space := level.get_world_2d().direct_space_state
	var placed := 0
	var idx := 0
	for body in terrain.get_children():
		if not (body is StaticBody2D):
			continue
		var cs := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs == null or not (cs.shape is RectangleShape2D):
			continue
		var size: Vector2 = (cs.shape as RectangleShape2D).size
		if size.x < 110.0 or size.x < size.y * 0.8:
			continue # skip walls and tiny ledges
		idx += 1
		if (abs(hash(body.name)) + idx) % every_nth != 0:
			continue
		var top: float = body.global_position.y + cs.position.y - size.y * 0.5
		var cx: float = body.global_position.x + cs.position.x
		var count: int = clampi(int(size.x / 90.0), 3, 6)
		for k in count:
			var u: float = (float(k) - (count - 1) * 0.5)
			var p := Vector2(cx + u * 20.0, top - 22.0 - (1.0 - pow(u / maxf(1.0, count * 0.5), 2.0)) * 14.0)
			# must be in open air
			var q := PhysicsPointQueryParameters2D.new()
			q.position = p
			q.collision_mask = 2 | 16
			if not space.intersect_point(q, 1).is_empty():
				continue
			var s := Spark.new()
			s.position = level.to_local(p)
			level.add_child(s)
			placed += 1
			if placed >= max_total:
				return placed
	return placed
