class_name ChaseDark
extends Node2D

## The dark behind the girl. It is never seen what is inside. It keeps close when she is far
## ahead and only walks when it is right behind her, so it is always near and rarely unfair.

signal caught()

var player: Player
var edge := -600.0                 # everything left of this is dark
var on := false
var pace := 225.0
var far := 400.0                   # never further behind than this
var _t := 0.0
var _beat := 0.0

func _ready() -> void:
	z_index = 26
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m

func place(x: float) -> void:
	edge = x

func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if player == null or not on or player.current_hp <= 0:
		return
	var dist := player.global_position.x - edge
	var v := pace
	if dist > far:
		v += (dist - far) * 3.0
	elif dist < 170.0:
		v *= 0.72
	edge += v * delta
	_beat -= delta
	if dist < 260.0 and _beat <= 0.0:
		_beat = lerpf(0.35, 0.9, clampf(dist / 260.0, 0.0, 1.0))
		AudioManager.play_sfx_pitch("step_heavy", 0.55, lerpf(2.0, -8.0, clampf(dist / 260.0, 0.0, 1.0)))
		player.trigger_screen_shake(2.0, 0.12)
	if dist < 14.0:
		caught.emit()

func _draw() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var c := cam.get_screen_center_position()
	var left := c.x - 340.0
	if edge + 70.0 < left:
		return
	for layer in 4:
		var col: Color = [Color(0.36, 0.16, 0.5, 0.22), Color(0.2, 0.09, 0.32, 0.5), Color(0.09, 0.04, 0.15, 0.86), Color(0.03, 0.015, 0.06, 1.0)][layer]
		var shift := 46.0 - layer * 22.0
		var y := c.y - 200.0
		while y < c.y + 200.0:
			var w := sin(y * 0.031 + _t * 2.3 + layer) * 14.0 + sin(y * 0.083 - _t * 3.7 + layer * 2.0) * 9.0
			var claw := maxf(0.0, sin(y * 0.052 + _t * 1.1 + layer * 1.3)) ** 6.0 * 40.0      # long fingers now and then
			var x := roundf((edge + shift + w + claw) / 4.0) * 4.0
			draw_rect(Rect2(left, y, maxf(0.0, x - left), 6.0), col)
			y += 6.0
