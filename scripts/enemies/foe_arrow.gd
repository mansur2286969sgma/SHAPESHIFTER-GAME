class_name FoeArrow
extends Node2D

## Arrow of the bandit archer: flies almost straight, can be blocked, sticks in walls.

var velocity := Vector2(300, 0)
var damage := 1
var shooter: Node = null
var _life := 3.0
var _stuck := false
var _mine := false                 # parried: it flies for the hero now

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
	if _mine:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Node2D and e.has_method("take_damage") and not ("is_dead" in e and e.is_dead):
				var size: Vector2 = e.enemy_size if "enemy_size" in e else Vector2(20, 40)
				var off: Vector2 = (e.global_position - global_position).abs()
				if off.x < size.x * 0.5 + 8.0 and off.y < size.y * 0.5 + 10.0:
					e.take_damage(4, "Parry")
					AudioManager.play_sfx("attack_hit")
					queue_free()
					return
	elif p and p.current_form:
		var half: Vector2 = p.current_form.collider_size * 0.5 + Vector2(4, 0)
		var d := (p.global_position - global_position).abs()
		if d.x < half.x and d.y < half.y:
			p.take_enemy_hit(damage, global_position - velocity.normalized() * 24.0, "Arrow")
			if p.guard.just_parried():          # back to where it came from
				_mine = true
				velocity = -velocity * 1.5
				global_position += velocity * delta
				_life = 2.5
				return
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
