class_name FireFX
extends Node2D

## Pixel fire: columns of flame that flicker, embers, a warm light. Origin = middle of the base.

@export var width := 24.0
@export var height := 26.0
@export var light := true
var _t := randf() * 10.0
var _glow: PointLight2D

static func make(w: float, h: float, with_light := true) -> FireFX:
	var f := FireFX.new()
	f.width = w
	f.height = h
	f.light = with_light
	return f

func _ready() -> void:
	z_index = 3
	if light and Settings.lighting:
		_glow = Lighting.add_light(self, Color(1.0, 0.55, 0.25), 0.8, clampf(height / 38.0, 0.35, 1.3), Vector2(0, -height * 0.4))

func _process(delta: float) -> void:
	_t += delta
	if _glow:
		_glow.energy = 0.75 + 0.15 * sin(_t * 11.0) + 0.1 * sin(_t * 17.3)
	queue_redraw()

func _draw() -> void:
	var step := 3.0
	var n := int(width / step)
	for layer in 3:
		var col: Color = [Color(0.86, 0.25, 0.12, 0.9), Color(1.0, 0.55, 0.15, 0.95), Color(1.0, 0.9, 0.5)][layer]
		var k: float = [1.0, 0.66, 0.36][layer]
		for i in n:
			var u := (i + 0.5) / n * 2.0 - 1.0
			if absf(u) > 0.4 + k * 0.6:
				continue
			var wob := 0.62 + 0.24 * sin(_t * 9.0 + i * 1.9 + layer) + 0.2 * sin(_t * 14.3 + i * 0.8)
			var h := snappedf(height * k * wob * (1.0 - u * u * 0.8), 3.0)
			if h > 0.0:
				draw_rect(Rect2(-width * 0.5 + i * step, -h, step, h), col)
	for e in 5:
		var life := fmod(_t * 0.7 + e * 0.37, 1.0)
		var x := sin(e * 12.9 + floorf(_t * 0.7 + e * 0.37) * 4.1) * width * 0.5 + sin(_t * 3.0 + e) * 4.0
		draw_rect(Rect2(snappedf(x, 1.0), -height * (0.6 + life * 1.5), 2, 2), Color(1.0, 0.7, 0.3, 1.0 - life))
