class_name YetiShockwave
extends Node2D

## Ground shockwave from the Yeti's slam: travels along the floor, hurts a player standing on the ground.
## Jump over it (or be flying)!

var direction := 1.0
var speed := 230.0
var damage := 2
var left_limit := -INF
var right_limit := INF
var _life := 2.5
var _t := 0.0

func _ready() -> void:
	add_to_group("yeti_projectiles")
	z_index = 5

func _physics_process(delta: float) -> void:
	_t += delta
	_life -= delta
	global_position.x += direction * speed * delta
	if _life <= 0.0 or global_position.x < left_limit or global_position.x > right_limit:
		queue_free()
		return
	var ps = get_tree().get_nodes_in_group("player")
	if not ps.is_empty():
		var p = ps[0]
		if is_instance_valid(p) and "current_form" in p and p.current_form:
			var feet: float = p.global_position.y + p.current_form.collider_size.y * 0.5
			if absf(p.global_position.x - global_position.x) < 12.0 + p.current_form.collider_size.x * 0.5 and absf(feet - (global_position.y + 6.0)) < 8.0:
				p.take_enemy_hit(damage, global_position - Vector2(direction * 20.0, 0.0), "Shockwave")
	queue_redraw()

func _draw() -> void:
	var h := 10.0 + 3.0 * sin(_t * 30.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 6), Vector2(0, 6 - h), Vector2(10, 6)]), Color(0.75, 0.9, 1.0, 0.85))
	draw_colored_polygon(PackedVector2Array([Vector2(-5, 6), Vector2(0, 6 - h * 0.6), Vector2(5, 6)]), Color(1, 1, 1, 0.9))
