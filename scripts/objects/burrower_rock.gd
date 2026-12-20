class_name BurrowerRock
extends Node2D

## Rock spat by the Great Burrower. Hurts on touch, shatters on the ground.

const GRAVITY := 650.0
const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

var velocity := Vector2.ZERO
var damage: int = 1
var _life := 4.0

func _ready() -> void:
	add_to_group("boss_projectiles")
	z_index = 5

func _physics_process(delta: float) -> void:
	_life -= delta
	velocity.y += GRAVITY * delta
	var from := global_position
	global_position += velocity * delta
	if not has_meta("bubble"):
		rotation += delta * 6.0
	var ps = get_tree().get_nodes_in_group("player")
	if not ps.is_empty():
		var p = ps[0]
		if is_instance_valid(p) and "current_form" in p and p.current_form:
			var half: Vector2 = p.current_form.collider_size * 0.5 + Vector2(4, 4)
			var d: Vector2 = (p.global_position - global_position).abs()
			if d.x < half.x and d.y < half.y:
				p.take_enemy_hit(damage, global_position, "Rock")
				_burst()
				return
	var q := PhysicsRayQueryParameters2D.create(from, global_position)
	q.collision_mask = 2
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty() or _life <= 0.0:
		_burst()

func _draw() -> void:
	if has_meta("bubble"):
		draw_arc(Vector2.ZERO, 5.0, 0.0, TAU, 12, Color(0.7, 0.95, 1.0, 0.9), 1.5)
		draw_circle(Vector2.ZERO, 4.0, Color(0.4, 0.75, 1.0, 0.35))
		draw_rect(Rect2(-2, -3, 2, 2), Color(1, 1, 1, 0.9))
		return
	if has_meta("thorn"):
		draw_colored_polygon(PackedVector2Array([Vector2(-5, 3), Vector2(5, 3), Vector2(0, -6)]), Color(0.4, 0.65, 0.3))
		draw_line(Vector2(0, -6), Vector2(0, 2), Color(0.7, 0.9, 0.5), 1.0)
		return
	draw_circle(Vector2.ZERO, 5.0, Color(0.45, 0.4, 0.48))
	draw_circle(Vector2(-1, -1), 3.0, Color(0.6, 0.55, 0.62))
	draw_rect(Rect2(1, 1, 2, 2), Color(0.85, 0.7, 1.0))

func _burst() -> void:
	if get_parent():
		var c1 := Color(0.6, 0.9, 1.0) if has_meta("bubble") else Color(0.5, 0.45, 0.52)
		ParticleBurstClass.spawn_at(get_parent(), global_position, 7, c1, Color(0.75, 0.7, 0.8), 30.0, 110.0, 0.35, 2, 300.0)
	queue_free()
