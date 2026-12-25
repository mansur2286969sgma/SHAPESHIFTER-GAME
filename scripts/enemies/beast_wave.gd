class_name BeastWave
extends Node2D

## A dark flame that runs along the ground. Jump over it, block it or stand on a ledge.

var dir := 1.0
var speed := 250.0
var edge := 1000.0
var boss: Node2D
var _t := 0.0
var _hit := false

func _ready() -> void:
	z_index = 2

func _physics_process(delta: float) -> void:
	_t += delta
	position.x += dir * speed * delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and p.current_form and not _hit and absf(p.global_position.x - global_position.x) < 11.0 + p.current_form.collider_size.x * 0.4:
		if p.global_position.y + p.current_form.collider_size.y * 0.5 > global_position.y - 18.0:
			_hit = true
			p.take_enemy_hit(1, global_position - Vector2(dir * 8.0, 0), "The Beast Inside")
	if (edge - position.x) * dir < 12.0 or _t > 6.0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	for i in 7:
		var x := (i - 3) * 4.0
		var h := roundf((26.0 - absf(i - 3) * 5.5) * (0.8 + 0.25 * sin(_t * 22.0 + i * 1.7)) / 2.0) * 2.0
		draw_rect(Rect2(x - 2.0, -h, 4, h), Color(0.2, 0.08, 0.32))
		draw_rect(Rect2(x - 2.0, -h * 0.6, 4, h * 0.6), Color(0.72, 0.22, 0.45))
		draw_rect(Rect2(x - 2.0, -h * 0.28, 4, h * 0.28), Color(1.0, 0.7, 0.5))
