class_name FoeArrow
extends Node2D

## Arrow of the bandit archer: flies almost straight, can be blocked, sticks in walls.

var velocity := Vector2(300, 0)
var damage := 1
var shooter: Node = null
var _life := 3.0
var _stuck := false

func _ready() -> void:
	z_index = 5

func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if _stuck:
		modulate.a = minf(1.0, _life)
		return
	velocity.y += 60.0 * delta
	rotation = velocity.angle()
	var from := global_position
	global_position += velocity * delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and p.current_form:
		var half: Vector2 = p.current_form.collider_size * 0.5 + Vector2(4, 0)
		var d := (p.global_position - global_position).abs()
		if d.x < half.x and d.y < half.y:
			p.take_enemy_hit(damage, global_position - velocity.normalized() * 24.0, "Arrow")
			queue_free()
			return
	var q := PhysicsRayQueryParameters2D.create(from, global_position, 2)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		global_position = hit["position"]
		_stuck = true
		_life = 1.5

func _draw() -> void:
	draw_line(Vector2(-14, 0), Vector2(0, 0), Color(0.55, 0.38, 0.24), 2.0)
	draw_line(Vector2(0, 0), Vector2(5, 0), Color(0.9, 0.93, 1.0), 2.0)
	draw_line(Vector2(-14, -2), Vector2(-10, 0), Color(0.9, 0.85, 0.75), 1.0)
	draw_line(Vector2(-14, 2), Vector2(-10, 0), Color(0.9, 0.85, 0.75), 1.0)
