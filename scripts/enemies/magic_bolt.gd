class_name MagicBolt
extends Node2D

## The wizard's bolt: flies straight, can be blocked or dashed through, bursts on the ground.

var velocity := Vector2.ZERO
var damage := 1
var _life := 3.2
var _t := randf() * 5.0

func _ready() -> void:
	z_index = 6
	add_to_group("boss_projectiles")

func _physics_process(delta: float) -> void:
	_t += delta
	_life -= delta
	var from := global_position
	global_position += velocity * delta
	queue_redraw()
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and p.current_form:
		var half: Vector2 = p.current_form.collider_size * 0.5 + Vector2(3, 3)
		var d := (p.global_position - global_position).abs()
		if d.x < half.x and d.y < half.y and not p.is_dashing:
			p.take_enemy_hit(damage, global_position - velocity.normalized() * 24.0, "Wizard")
			_burst()
			return
	var q := PhysicsRayQueryParameters2D.create(from, global_position, 2)
	if _life <= 0.0 or not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		_burst()

func _burst() -> void:
	ParticleBurst.spawn_at(get_parent(), global_position, 7, Color(1.0, 0.35, 0.5), Color(1.0, 0.85, 0.7), 30.0, 110.0, 0.3, 2, 100.0)
	queue_free()

func _draw() -> void:
	var back := -velocity.normalized()
	for i in 5:
		var s := 8.0 - i * 1.5
		draw_rect(Rect2((back * i * 5.0 + Vector2(0, sin(_t * 20.0 + i) * i * 0.6)).snapped(Vector2.ONE) - Vector2(s, s) * 0.5, Vector2(s, s)), Color(1.0, 0.3 + 0.08 * i, 0.5, 0.9 - i * 0.17))
	draw_rect(Rect2(-2, -2, 4, 4), Color(1.0, 0.95, 0.85))
