class_name GrappleRing
extends Node2D

## A ring the Human can hook with the grapple (RMB) and zip to, then fling past it.
## Glows when the Human is close enough to use it.

## A knob of rock instead of the iron ring: "" (snow), "_moss", "_bare", "_lair"
var rock := "-"
var _pic: Sprite2D
var _t := 0.0
var _flash := 0.0
var _in_reach := false

func _ready() -> void:
	add_to_group("grapple_rings")
	z_index = 3
	if rock != "-":
		z_index = -1
		_pic = Sprite2D.new()
		_pic.texture = load("res://scripts/core/sprite_loader.gd").load_texture_safe("res://assets/sprites/objects/rock_hook%s.png" % rock)
		_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_pic.position = Vector2(-1, -12)
		add_child(_pic)

func on_grapple() -> void:
	_flash = 1.0

func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 2.5)
	var ps = get_tree().get_nodes_in_group("player")
	_in_reach = false
	if not ps.is_empty():
		var p = ps[0]
		if is_instance_valid(p) and p.current_form and p.current_form.form_id == "human":
			_in_reach = p.global_position.distance_to(global_position) < 150.0
	queue_redraw()

func _draw() -> void:
	if _pic:
		_pic.modulate = Color.WHITE.lerp(Color(1.5, 1.35, 1.05), 1.0 if _in_reach else _flash)
		if _in_reach:
			draw_arc(Vector2(0, 2), 17.0 + sin(_t * 6.0) * 2.0, 0.0, TAU, 20, Color(1.0, 0.85, 0.5, 0.75), 2.0)
		return
	var c := Color(0.75, 0.7, 0.6)
	if _in_reach:
		c = Color(1.0, 0.9, 0.45).lerp(Color.WHITE, 0.5 + 0.5 * sin(_t * 8.0))
	c = c.lerp(Color.WHITE, _flash)
	draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 16, Color(0.15, 0.12, 0.1), 4.0)
	draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 16, c, 2.0)
	draw_line(Vector2(0, -7), Vector2(0, -14), Color(0.4, 0.38, 0.35), 1.0)
	if _in_reach:
		draw_arc(Vector2.ZERO, 11.0 + sin(_t * 6.0), 0.0, TAU, 20, Color(1.0, 0.9, 0.45, 0.35), 1.0)
