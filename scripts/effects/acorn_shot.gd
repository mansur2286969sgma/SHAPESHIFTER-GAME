class_name AcornShot
extends Node2D

## A small acorn the Squirrel throws (skill "Acorn Toss"). Falls in an arc, hurts the first enemy it hits.

var velocity := Vector2.ZERO
var damage := 2
var _life := 1.6
var _spin := 0.0

func _ready() -> void:
	z_index = 7

func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	velocity.y += 700.0 * delta
	var from := global_position
	var to := from + velocity * delta
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(from, to)
	q.collision_mask = 0xFFFF
	var players := get_tree().get_nodes_in_group("player")
	var ex: Array[RID] = []
	for p in players:
		if p is CollisionObject2D:
			ex.append(p.get_rid())
	q.exclude = ex
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var c = hit.collider
		if c and c.has_method("take_damage"):
			c.take_damage(damage, "Acorn")
			if c.has_method("apply_knockback") and not c.is_in_group("boss"):
				c.apply_knockback(Vector2(signf(velocity.x) * 120.0, -100.0))
		ParticleBurst.spawn_at(get_parent(), hit.position, 5, Color(0.6, 0.4, 0.2), Color(0.9, 0.75, 0.5), 30.0, 80.0, 0.3, 2)
		queue_free()
		return
	global_position = to
	_spin += delta * 18.0
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _spin, Vector2.ONE)
	draw_rect(Rect2(-2, -1, 4, 4), Color(0.55, 0.35, 0.18))
	draw_rect(Rect2(-2, -3, 4, 2), Color(0.35, 0.22, 0.12))
	draw_rect(Rect2(-1, -2, 1, 1), Color(0.85, 0.65, 0.4))
