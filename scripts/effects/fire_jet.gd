class_name FireJet
extends Node2D

## Stream of dragon fire from this node's position to "target" (both in parent space).

var target := Vector2.ZERO
var power := 0.0          # 0..1, eased by the owner
var _t := 0.0

func _ready() -> void:
	z_index = 13

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	if power <= 0.02:
		return
	var to := (target - position) * power
	var side := to.normalized().orthogonal()
	for layer in 3:
		var col: Color = [Color(0.88, 0.24, 0.1, 0.85), Color(1.0, 0.56, 0.14, 0.95), Color(1.0, 0.93, 0.6)][layer]
		var k: float = [1.0, 0.68, 0.36][layer]
		for i in 26:
			var u := fmod(i / 26.0 + _t * 1.9, 1.0)
			var r := (3.0 + 19.0 * u) * k * (0.8 + 0.3 * sin(i * 2.7 + _t * 20.0))
			var c := to * u + side * sin(i * 1.7 + _t * 13.0) * 7.0 * u
			var s := snappedf(r, 2.0)
			draw_rect(Rect2((c - Vector2(s, s) * 0.5).snapped(Vector2(2, 2)), Vector2(s, s)), col)
