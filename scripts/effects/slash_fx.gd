class_name SlashFX
extends Node2D

## Smooth attack trails that replace the old flat hitbox rectangle.
## The arc sweeps through its angle, a bright leading edge with a fading tail,
## then thins out. Kinds:
##   "arc"    light swing in front
##   "heavy"  wide, thick swing (heavy hits / finishers)
##   "upper"  rising arc (launchers / uppercuts)
##   "spin"   full circle around the hero
##   "ground" shockwave along the floor, both sides
##   "thrust" a long streak forward (pounces)
##   "bite"   two closing jaws
##   "claws"  three parallel claw marks ("claws_up" = rising)
##   "down"   swipe under the feet (pogo strike)

var kind := "arc"
var facing := 1.0
var radius := 24.0
var color := Color(1, 1, 1)
var life := 0.18
var thickness := 7.0
var _t := 0.0

static func spawn(parent: Node, pos: Vector2, dir: float, r: float, col: Color, k: String = "arc", dur: float = 0.18) -> SlashFX:
	if parent == null:
		return null
	var s := SlashFX.new()
	s.kind = k
	s.facing = 1.0 if dir >= 0.0 else -1.0
	s.radius = r
	s.color = col
	s.life = dur
	s.thickness = clampf(r * 0.42, 5.0, 16.0) * (1.5 if k == "heavy" else 1.0)
	s.global_position = pos
	s.z_index = 8
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(s)
	return s

func _ready() -> void:
	top_level = true

func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()

func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)

## A crescent from angle a0 to a1 (sweeping), with the head at 'head' (0..1 along it).
func _crescent(center: Vector2, r: float, a0: float, a1: float, head: float, tail_len: float, thick: float, alpha: float, squash: float = 1.0) -> void:
	var seg := 18
	var tail := maxf(0.0, head - tail_len)
	if head - tail < 0.03 or thick < 0.8 or alpha < 0.03:
		return   # too thin to be a polygon
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var cols_o := PackedColorArray()
	var cols_i := PackedColorArray()
	for i in seg + 1:
		var u := lerpf(tail, head, float(i) / float(seg))
		var a := lerpf(a0, a1, u)
		var k := float(i) / float(seg)                 # 0 at the tail, 1 at the head
		var th := thick * (0.15 + 0.85 * sin(k * PI * 0.5 + 0.05))
		var dir := Vector2(cos(a), sin(a) * squash)
		outer.append(center + dir * r)
		inner.append(center + dir * (r - th))
		var c := color.lerp(Color(1, 1, 1), k * k * 0.65)
		c.a = minf(1.0, alpha * (0.25 + 0.95 * k))
		cols_o.append(c)
		var ci := c
		ci.a *= 0.55
		cols_i.append(ci)
	var pts := PackedVector2Array()
	var cs := PackedColorArray()
	for i in outer.size():
		pts.append(outer[i])
		cs.append(cols_o[i])
	for i in range(inner.size() - 1, -1, -1):
		pts.append(inner[i])
		cs.append(cols_i[i])
	draw_polygon(pts, cs)
	# bright rim on the outside
	var rim := color.lightened(0.6)
	rim.a = alpha
	for i in range(outer.size() - 1):
		var c2 := rim
		c2.a = alpha * float(i) / float(outer.size())
		draw_line(outer[i], outer[i + 1], c2, 1.0)

func _draw() -> void:
	var p := clampf(_t / life, 0.0, 1.0)
	var sweep := _ease_out(minf(1.0, p / 0.55))     # the swing itself
	var fade := 1.0 - maxf(0.0, (p - 0.45) / 0.55)   # then it dissolves
	var f := facing
	match kind:
		"arc", "heavy":
			# from above-behind, over the top, down in front
			var a0 := -PI * 0.62
			var a1 := PI * 0.42
			if f < 0.0:
				a0 = -PI - a0
				a1 = -PI - a1
			_crescent(Vector2.ZERO, radius, a0, a1, sweep, 0.75, thickness * fade, fade)
			if kind == "heavy" and p > 0.08:
				_crescent(Vector2.ZERO, radius * 0.72, a0 + 0.3 * f, a1, _ease_out(minf(1.0, (p - 0.08) / 0.55)), 0.6, thickness * 0.5 * fade, fade * 0.6)
		"upper":
			var a0 := PI * 0.55
			var a1 := -PI * 0.55
			if f < 0.0:
				a0 = PI - a0
				a1 = PI - a1
			_crescent(Vector2(0, 4), radius, a0, a1, sweep, 0.8, thickness * fade, fade)
		"claws", "claws_up":
			var up := kind == "claws_up"
			for k in 3:
				var a0 := PI * 0.5 if up else -PI * 0.55
				var a1 := -PI * 0.5 if up else PI * 0.38
				if f < 0.0:
					a0 = PI - a0
					a1 = PI - a1
				var s := _ease_out(clampf((p - 0.05 * k) / 0.5, 0.0, 1.0))
				_crescent(Vector2(-2.0 * f, -3.0 + 3.0 * k), radius * (1.0 - 0.24 * k), a0, a1, s, 0.7, maxf(2.0, thickness * 0.34) * fade, fade)
		"down":
			_crescent(Vector2.ZERO, radius, PI * (0.0 if f > 0.0 else 1.0), PI * (1.0 if f > 0.0 else 0.0), sweep, 0.8, thickness * fade, fade)
		"spin":
			var a0 := -PI * 0.5
			var a1 := a0 + TAU * 1.1 * f
			_crescent(Vector2.ZERO, radius, a0, a1, sweep, 0.55, thickness * fade, fade, 0.7)
		"ground":
			var w := radius * (0.4 + 0.6 * sweep)
			var h := 6.0 * fade
			for s: float in [-1.0, 1.0]:
				var pts := PackedVector2Array([Vector2(0, 0), Vector2(s * w, -h * 0.3), Vector2(s * w * 1.05, 0), Vector2(s * w * 0.2, 2)])
				var c := color
				c.a = fade * 0.85
				draw_colored_polygon(pts, c)
				# rocks kicked up
				for k in 4:
					var x := s * w * (0.25 + 0.2 * k)
					var y := -h * (1.4 + 0.6 * sin(float(k) * 2.1 + p * 8.0)) * (1.0 - p)
					draw_rect(Rect2(x - 1, y - 1, 2, 2), Color(c.r * 0.7, c.g * 0.7, c.b * 0.7, fade))
		"thrust":
			var len := radius * 2.2 * sweep
			var th := thickness * 0.8 * fade
			var pts := PackedVector2Array([Vector2(0, -th * 0.5), Vector2(len * f, 0), Vector2(0, th * 0.5), Vector2(-6 * f, 0)])
			var cs := PackedColorArray([Color(color, 0.0), Color(Color(1, 1, 1), fade), Color(color, 0.0), Color(color, fade * 0.3)])
			draw_polygon(pts, cs)
			draw_line(Vector2(0, 0), Vector2(len * f, 0), Color(color.lightened(0.5), fade), 1.0)
		"bite":
			var close := sweep
			for s: float in [-1.0, 1.0]:
				var a0 := (-0.9 * s) * PI * 0.5
				var a1 := a0 + (0.8 * s) * PI * 0.5 * close
				var c0 := a0
				var c1 := a1
				if f < 0.0:
					c0 = PI - a0
					c1 = PI - a1
				_crescent(Vector2(radius * 0.2 * f, 0), radius * 0.8, c0, c1, 1.0, 1.0, thickness * 0.7 * fade, fade)
