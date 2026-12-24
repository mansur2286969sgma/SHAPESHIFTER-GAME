class_name SmokeFX
extends Node2D

## A tall pixel column of smoke, drifting with the wind. Origin = the bottom.

var height := 190.0
var width := 16.0
var tone := Color(0.42, 0.42, 0.48)
var _t := randf() * 20.0

func _ready() -> void:
	z_index = -6

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	for i in 26:
		var u := fmod(i / 26.0 + _t * 0.055, 1.0)
		var s := snappedf(width * (0.5 + u * 1.7), 2.0)
		var x := sin(i * 2.4 + _t * 0.7) * 5.0 * (0.4 + u) + u * u * 60.0
		draw_rect(Rect2((Vector2(x, -u * height) - Vector2(s, s) * 0.5).snapped(Vector2(2, 2)), Vector2(s, s)), Color(tone.r, tone.g, tone.b, 0.34 * (1.0 - u) * minf(1.0, u * 6.0)))
