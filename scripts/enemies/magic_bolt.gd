class_name MagicBolt
extends Node2D

## The wizard's bolt: flies straight, can be blocked or dashed through, bursts on the ground.

var velocity := Vector2.ZERO
var damage := 1
var _life := 3.2
var _mine := false                 # parried: it flies for the hero now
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
	if _mine:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Node2D and e.has_method("take_damage") and not ("is_dead" in e and e.is_dead):
				var size: Vector2 = e.enemy_size if "enemy_size" in e else Vector2(20, 40)
				var off: Vector2 = (e.global_position - global_position).abs()
				if off.x < size.x * 0.5 + 8.0 and off.y < size.y * 0.5 + 10.0:
					e.take_damage(4, "Parry")
					AudioManager.play_sfx("attack_hit")
					_burst()
					return
	elif p and p.current_form:
		var half: Vector2 = p.current_form.collider_size * 0.5 + Vector2(3, 3)
		var d := (p.global_position - global_position).abs()
		if d.x < half.x and d.y < half.y and not p.is_dashing:
			p.take_enemy_hit(damage, global_position - velocity.normalized() * 24.0, "Wizard")
			if p.guard.just_parried():          # back to where it came from
				_mine = true
				velocity = -velocity * 1.5
				global_position += velocity * delta
				_life = 2.5
				return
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
