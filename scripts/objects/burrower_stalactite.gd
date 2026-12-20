class_name BurrowerStalactite
extends Node2D

## Falls from the cave ceiling when the enraged Burrower crashes into the ground.
## A glowing shadow on the floor shows where it will land.

const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

var floor_y: float = 200.0
var delay: float = 0.8
var damage: int = 1
var _vy := 0.0
var _falling := false
var _t := 0.0

func _ready() -> void:
	add_to_group("boss_projectiles")
	z_index = 4

func _physics_process(delta: float) -> void:
	_t += delta
	if not _falling:
		if _t >= delay:
			_falling = true
	else:
		_vy += 900.0 * delta
		global_position.y += _vy * delta
		var ps = get_tree().get_nodes_in_group("player")
		if not ps.is_empty():
			var p = ps[0]
			if is_instance_valid(p) and "current_form" in p and p.current_form:
				var half: Vector2 = p.current_form.collider_size * 0.5 + Vector2(4, 8)
				var d: Vector2 = (p.global_position - global_position).abs()
				if d.x < half.x and d.y < half.y:
					p.take_enemy_hit(damage, global_position, "Stalactite")
					_burst()
					return
		if global_position.y >= floor_y - 6.0:
			_burst()
			return
	queue_redraw()

func _draw() -> void:
	# icicle of stone
	var pts := PackedVector2Array([Vector2(-6, -8), Vector2(6, -8), Vector2(0, 10)])
	draw_colored_polygon(pts, Color(0.55, 0.5, 0.62))
	draw_line(Vector2(-3, -6), Vector2(0, 6), Color(0.75, 0.7, 0.85), 1.0)
	if not _falling:
		# warning shadow on the floor
		var k := clampf(_t / delay, 0.0, 1.0)
		var fy := floor_y - global_position.y - 1.0
		draw_rect(Rect2(-8 - 4 * k, fy, 16 + 8 * k, 2), Color(1.0, 0.4, 0.25, 0.3 + 0.5 * k))
		if fmod(_t, 0.2) < 0.1:
			draw_line(Vector2(-6, -9), Vector2(6, -9), Color(1, 1, 1, 0.6), 1.0)

func _burst() -> void:
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position, 9, Color(0.55, 0.5, 0.62), Color(0.8, 0.75, 0.9), 40.0, 140.0, 0.4, 2, 320.0)
	var am = get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ice_break", 0.1)
	queue_free()
