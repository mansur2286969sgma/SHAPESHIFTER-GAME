class_name SpringPad
extends Area2D

## Metal spring: touch it from any side to get launched along `launch_dir`
## (straight up by default; diagonal springs push sideways too). Refreshes air moves.

const SFX := "bounce"

@export var launch_velocity: float = 640.0
## Direction in degrees: 0 = up, 45 = up-right, -45 = up-left
@export var angle_deg: float = 0.0

var _cooldown := 0.0
var _squash := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22, 12)
	cs.shape = r
	cs.position = Vector2(0, -6)
	add_child(cs)
	rotation_degrees = angle_deg
	z_index = 3
	add_to_group("springs")

func _physics_process(delta: float) -> void:
	_squash = maxf(0.0, _squash - delta * 5.0)
	if _cooldown > 0.0:
		_cooldown -= delta
	else:
		for b in get_overlapping_bodies():
			if b.is_in_group("player") and b.has_method("launch"):
				_fire(b)
				break
	queue_redraw()

func _fire(p: Node2D) -> void:
	_cooldown = 0.2
	_squash = 1.0
	var dir := Vector2.UP.rotated(deg_to_rad(angle_deg))
	var v := dir * launch_velocity
	if absf(angle_deg) > 1.0:
		v.x *= 1.1
	p.launch(v)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_pitch"):
		am.play_sfx_pitch(SFX, 1.25, 0.0)

func _draw() -> void:
	var s := 1.0 - _squash * 0.5
	var base := Color(0.32, 0.3, 0.36)
	var coil := Color(0.75, 0.75, 0.82)
	var plate := Color(0.95, 0.55, 0.25)
	draw_rect(Rect2(-12, -3, 24, 3), base)
	var h := 9.0 * s
	for i in 3:
		var y := -3.0 - (i + 0.5) * h / 3.0
		draw_line(Vector2(-7, y + 1.5), Vector2(7, y - 1.5), coil, 2.0)
	draw_rect(Rect2(-11, -3.0 - h - 3.0, 22, 3), plate)
	draw_rect(Rect2(-11, -3.0 - h - 3.0, 22, 1), plate.lightened(0.4))
