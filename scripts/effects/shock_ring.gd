class_name ShockRing
extends Node2D

## An expanding, fading pixel ring (transformations, heavy landings).

var color := Color.WHITE
var radius_from := 4.0
var radius_to := 28.0
var life := 0.28
var width := 2.0
var _t := 0.0

static func spawn(parent: Node, pos: Vector2, col: Color, r_to: float = 28.0, dur: float = 0.28, w: float = 2.0) -> void:
	if parent == null:
		return
	var r := ShockRing.new()
	r.color = col
	r.radius_to = r_to
	r.life = dur
	r.width = w
	r.z_index = 15
	parent.add_child(r)
	r.global_position = pos

func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var k := _t / life
	var e := 1.0 - pow(1.0 - k, 3.0)
	var r := lerpf(radius_from, radius_to, e)
	var c := color
	c.a = (1.0 - k) * 0.9
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, c, maxf(1.0, width * (1.0 - k * 0.5)))
