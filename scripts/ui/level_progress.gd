class_name LevelProgress
extends Control

## Thin bar at the bottom of the HUD: start -> goal, checkpoint ticks (lit once reached),
## crystals found, and a marker for where you are now.

var level: Node = null
var player: Node2D = null
var _x0 := 0.0
var _x1 := 1.0
var _cps: Array = []
var _goal: Node2D = null

const W := 180.0

func setup(lvl: Node, p: Node2D) -> void:
	level = lvl
	player = p
	var spawn := lvl.get_node_or_null("StartSpawn") as Node2D
	_goal = lvl.get_node_or_null("GoalFlag") as Node2D
	if spawn == null or _goal == null:
		visible = false
		return
	_x0 = spawn.global_position.x
	_x1 = _goal.global_position.x
	for n in lvl.find_children("*", "Area2D", true, false):
		if n.get_script() and str(n.get_script().resource_path).ends_with("checkpoint.gd"):
			_cps.append(n)
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -W * 0.5
	offset_right = W * 0.5
	offset_top = -9
	offset_bottom = -3
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _t(x: float) -> float:
	return clampf((x - _x0) / maxf(1.0, _x1 - _x0), 0.0, 1.0)

func _process(_d: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	if level == null or not is_instance_valid(level) or player == null or not is_instance_valid(player):
		return
	var y := 3.0
	draw_line(Vector2(0, y), Vector2(W, y), Color(0, 0, 0, 0.55), 3.0)
	draw_line(Vector2(0, y), Vector2(W, y), Color(0.75, 0.78, 0.9, 0.5), 1.0)
	var pt := _t(player.global_position.x)
	draw_line(Vector2(0, y), Vector2(W * pt, y), Color(1.0, 0.85, 0.4, 0.8), 1.0)
	for c in _cps:
		if not is_instance_valid(c):
			continue
		var x := W * _t(c.global_position.x)
		var lit: bool = "is_active" in c and c.is_active
		draw_rect(Rect2(x - 1, y - 2, 2, 4), Color(1.0, 0.8, 0.35, 0.95) if lit else Color(0.55, 0.58, 0.68, 0.8))
	# goal flag
	draw_rect(Rect2(W - 1, y - 4, 1, 6), Color(0.9, 0.9, 0.95, 0.9))
	draw_rect(Rect2(W, y - 4, 4, 3), Color(0.4, 0.9, 0.5, 0.9))
	# player marker
	var px := W * pt
	draw_circle(Vector2(px, y), 2.5, Color(0, 0, 0, 0.7))
	draw_circle(Vector2(px, y), 1.8, Color(1.0, 0.95, 0.8))
