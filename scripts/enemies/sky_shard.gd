class_name SkyShard
extends Node2D

## A piece of the sky: first the ground glows where it will land, then it falls.

const WARN := 0.95
var floor_y := 300.0
var _t := 0.0
var _y := -260.0
var _done := false

func _physics_process(delta: float) -> void:
	_t += delta
	if _t > WARN and not _done:
		_y += 780.0 * delta
		var p := get_tree().get_first_node_in_group("player") as Player
		if p and absf(p.global_position.x - global_position.x) < 17.0 and absf(p.global_position.y - (floor_y + _y)) < 30.0:
			p.take_enemy_hit(1, global_position, "The Beast Inside")
			_burst()
		elif _y > -6.0:
			_burst()
	queue_redraw()

func _burst() -> void:
	_done = true
	AudioManager.play_sfx("ice_break", 0.15)
	ParticleBurst.spawn_at(get_parent(), Vector2(position.x, floor_y + minf(_y, -4.0)), 12, Color(0.85, 0.45, 0.6), Color(1.0, 0.9, 0.75), 50.0, 170.0, 0.45, 3, 320.0, Vector2.UP, 80.0)
	queue_free()

func _draw() -> void:
	var o := floor_y - position.y
	var k := clampf(_t / WARN, 0.0, 1.0)
	var w := roundf(8.0 + 10.0 * k)
	draw_rect(Rect2(-w, o - 2.0, w * 2.0, 3), Color(1.0, 0.85, 0.6, 0.4 + 0.5 * k))
	draw_rect(Rect2(-w * 0.5, o - 260.0, w, 258), Color(1.0, 0.8, 0.65, 0.07 + 0.1 * k * (0.5 + 0.5 * sin(_t * 26.0))))
	if _t > WARN:
		for i in 9:
			var h: float = [2, 5, 7, 8, 8, 7, 5, 3, 1][i]
			draw_rect(Rect2(-h, o + _y - 36.0 + i * 4.0, h * 2.0, 4), Color(0.36, 0.16, 0.48))
			draw_rect(Rect2(-h, o + _y - 36.0 + i * 4.0, maxf(2.0, h * 0.7), 4), Color(0.95, 0.6, 0.65))
