class_name DashCrystal
extends Area2D

## Celeste-style refill crystal: touch it in the air to get your air dash and
## double jump back. It shatters and regrows after a moment.

@export var regrow_time: float = 2.5

var _t := 0.0
var _gone := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 9.0
	cs.shape = c
	add_child(cs)
	z_index = 4
	add_to_group("dash_crystals")
	if Settings.lighting:
		Lighting.add_light(self, Color(0.5, 1.0, 0.9), 0.5, 0.8)

func _physics_process(delta: float) -> void:
	_t += delta
	if _gone > 0.0:
		_gone -= delta
	else:
		for b in get_overlapping_bodies():
			if b.is_in_group("player") and b.has_method("refill_air_actions") and not b.is_on_floor():
				b.refill_air_actions()
				_gone = regrow_time
				var pb = load("res://scripts/effects/particle_burst.gd")
				if get_parent():
					pb.spawn_at(get_parent(), global_position, 10, Color(0.5, 1.0, 0.9), Color.WHITE, 40.0, 130.0, 0.4, 2, 0.0)
				var am = get_node_or_null("/root/AudioManager")
				if am and am.has_method("play_sfx_pitch"):
					am.play_sfx_pitch("spark", 1.4, 0.0)
				break
	queue_redraw()

func _draw() -> void:
	var y := sin(_t * 3.0) * 2.0
	if _gone > 0.0:
		var k := 1.0 - _gone / regrow_time
		draw_arc(Vector2(0, y), 7.0, 0.0, TAU * k, 16, Color(0.5, 1.0, 0.9, 0.4), 1.0)
		return
	var pts := PackedVector2Array([Vector2(0, -9 + y), Vector2(6, y), Vector2(0, 9 + y), Vector2(-6, y)])
	draw_colored_polygon(pts, Color(0.35, 0.95, 0.85))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -9 + y), Vector2(3, y - 1), Vector2(0, 3 + y), Vector2(-3, y - 1)]), Color(0.8, 1.0, 0.98))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.1, 0.3, 0.3), 1.0)
