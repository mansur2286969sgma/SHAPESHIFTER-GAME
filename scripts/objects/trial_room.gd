class_name TrialRoom
extends Node2D

## A closed platforming room far above the level. While the hero is inside, the camera is
## limited to the room; leaving (portal, death, respawn) restores the level's camera limits.

@export var bounds: Rect2 = Rect2(0, -3200, 900, 320)

var _inside := false
var _saved: Array = []

func _ready() -> void:
	add_to_group("trial_rooms")

func _process(_delta: float) -> void:
	var ps = get_tree().get_nodes_in_group("player")
	if ps.is_empty():
		return
	var p = ps[0]
	if not is_instance_valid(p) or not ("camera" in p) or p.camera == null:
		return
	var now := bounds.grow(40.0).has_point(p.global_position)
	if now == _inside:
		return
	_inside = now
	var cam: Camera2D = p.camera
	if now:
		_saved = [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom]
		cam.limit_left = int(bounds.position.x - 20)
		cam.limit_top = int(bounds.position.y - 20)
		cam.limit_right = int(bounds.end.x + 20)
		cam.limit_bottom = int(bounds.end.y + 20)
		cam.reset_smoothing()
	elif _saved.size() == 4:
		cam.limit_left = _saved[0]
		cam.limit_top = _saved[1]
		cam.limit_right = _saved[2]
		cam.limit_bottom = _saved[3]
		cam.reset_smoothing()
