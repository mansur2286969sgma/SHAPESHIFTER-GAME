class_name LynxSlope
extends StaticBody2D

## A steep slope. Its position is the lower corner; side 1 goes up to the right, -1 to the left.
## The lynx and the claws of the hero run straight up it: SlopeRun.

var size := Vector2(130, 280)
var biome := "forest_night"
var side := 1.0
var pal := {}                      # the open world changes it with the light

static func make(at: Vector2, s: Vector2, b: String, to := 1.0) -> LynxSlope:
	var l := LynxSlope.new()
	l.position = at
	l.size = s
	l.biome = b
	l.side = to
	return l

func dir() -> Vector2:
	return Vector2(size.x * side, -size.y).normalized()

func normal() -> Vector2:
	return Vector2(-size.y * side, -size.x).normalized()

func _ready() -> void:
	add_to_group("lynx_slopes")
	collision_layer = 2
	collision_mask = 0
	z_index = 1
	var c := CollisionPolygon2D.new()
	c.polygon = PackedVector2Array([Vector2.ZERO, Vector2(size.x * side, -size.y), Vector2(size.x * side, 0)])
	add_child(c)

func _draw() -> void:
	if pal.is_empty():
		pal = TerrainArt.palette(biome)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(side, 1.0))      # drawn as if it went right
	var d := Vector2(size.x, -size.y).normalized()
	var n := Vector2(-size.y, -size.x).normalized()
	# the same light as the ground has: bright under the cap, dark inside
	var deep: Color = pal["fill_lo"]
	var solid := PackedVector2Array([Vector2.ZERO, Vector2(size.x, -size.y), Vector2(size.x, 0)])
	draw_colored_polygon(solid, deep)
	# over the edges of the ground beside and below it the dark fades out, so no seam is left
	for i in 14:
		var fade := deep
		fade.a = 1.0 - i / 14.0
		draw_rect(Rect2(size.x + i * 6.0, -size.y + 13.0, 6, size.y - 13.0 + 6.0), fade)
	# into the ground below: faint at the foot of the slope, full under its back
	for i in 14:
		var fade2 := deep
		for q in 6:
			fade2.a = (1.0 - q / 6.0) * smoothstep(0.0, 1.0, i / 13.0) * 0.85
			draw_rect(Rect2(size.x * i / 14.0, q * 9.0, size.x / 14.0 + (0.0 if i < 13 else 24.0), 9), fade2)
	for i in 14:
		var k := 1.0 - i / 13.0                # 1 far inside .. 0 at the surface
		var c: Color = pal["fill_hi"].lerp(pal["fill_mid"], minf(1.0, k * 2.2)).lerp(deep, clampf(k * 1.7 - 0.7, 0.0, 1.0))
		var w := 6.0 + k * 56.0
		var inner := PackedVector2Array([Vector2.ZERO, Vector2(size.x, -size.y), Vector2(size.x, -size.y + w / absf(n.y)), Vector2(minf(size.x, w / absf(n.x)), 0)])
		draw_colored_polygon(inner, c)
	# and the light under the grass of the top goes on over the corner
	for i in 8:
		var t0: Color = pal["fill_hi"].lerp(deep, i / 8.0)
		t0.a = 0.8 - i * 0.09
		draw_rect(Rect2(size.x - 2.0, -size.y + 12.0 + i * 6.0, 70, 6), t0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x)
	var long := size.length()
	# steps and cracks for the claws
	var t := 14.0
	while t < long - 10.0:
		var at := d * t - n * rng.randf_range(8.0, 34.0)
		draw_line(at.round(), (at + Vector2(rng.randf_range(8, 18), rng.randf_range(-3, 3))).round(), pal["rock_lo"], 3.0)
		draw_line((at + Vector2(0, -2)).round(), (at + Vector2(9, -3)).round(), pal["rock_hi"], 1.0)
		t += rng.randf_range(12.0, 26.0)
	# the cap follows the slope in small uneven steps
	t = 0.0
	while t < long:
		var h := rng.randf_range(4.0, 8.0)
		var a := d * t
		var b := d * minf(t + 7.0, long)
		draw_colored_polygon(PackedVector2Array([a + n * h * 0.45, b + n * h * 0.45, b - n * h, a - n * h]), pal["cap_lo"])
		draw_line(a + n * h * 0.3, b + n * h * 0.3, pal["cap_mid"], 4.0)
		draw_line(a + n * (h * 0.45 + 1.0), b + n * (h * 0.45 + 1.0), pal["cap_hi"], 2.0)
		t += 7.0
	# marks of claws: somebody has run up here before
	t = 40.0
	while t < long - 30.0:
		for q in 3:
			var s := d * (t + q * 5.0) - n * 11.0
			draw_line(s, s - d * 13.0 - n * 3.0, pal["edge"], 2.0)
			draw_line(s + Vector2(-1, -1), s - d * 11.0 - n * 3.0 + Vector2(-1, -1), Color("ffd08a"), 1.0)
		t += 62.0
