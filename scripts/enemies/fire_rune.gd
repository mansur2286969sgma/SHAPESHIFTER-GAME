class_name FireRune
extends Node2D

## A sign on the ground glows, then a pillar of fire bursts out of it. Step aside!

var delay := 0.8
var _t := 0.0
var _fire: FireFX
var _hit := false

func _ready() -> void:
	z_index = 4
	add_to_group("boss_projectiles")

func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t >= delay and _fire == null:
		_fire = FireFX.make(28.0, 88.0)
		add_child(_fire)
		AudioManager.play_sfx("fox_dash", 0.1)
	if _fire and _t < delay + 0.4 and not _hit:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p and absf(p.global_position.x - global_position.x) < 22.0 and p.global_position.y > global_position.y - 90.0 and p.global_position.y < global_position.y + 10.0 and not p.is_dashing:
			_hit = true
			p.take_enemy_hit(1, global_position, "Wizard")
	if _fire and _t > delay + 0.4:
		_fire.height = move_toward(_fire.height, 0.0, 300.0 * delta)
		if _fire.height <= 1.0:
			queue_free()

func _draw() -> void:
	if _fire == null:
		var k := _t / delay
		var c := Color(1.0, 0.45, 0.3, 0.35 + 0.5 * k)
		draw_rect(Rect2(-16, -2, 32, 2), c)
		draw_rect(Rect2(-16 * k, -4, 32 * k, 2), Color(1.0, 0.85, 0.5, 0.9))
