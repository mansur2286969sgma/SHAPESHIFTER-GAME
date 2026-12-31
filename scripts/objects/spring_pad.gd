class_name SpringPad
extends Area2D

## Metal spring: touch it from any side to get launched along `launch_dir`
## (straight up by default; diagonal springs push sideways too). Refreshes air moves.

const SFX := "bounce"

@export var launch_velocity: float = 640.0
## Direction in degrees: 0 = up, 45 = up-right, -45 = up-left
@export var angle_deg: float = 0.0

## "" a metal spring, "mushroom", "steam" (hot air out of a crack in the rock)
@export var look := ""
var _pic: Sprite2D
var _puff := 0.0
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
	if look != "":
		_dress(delta)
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

func _dress(delta: float) -> void:
	if look == "mushroom":
		if _pic == null:
			_pic = Sprite2D.new()
			_pic.texture = load("res://scripts/core/sprite_loader.gd").load_texture_safe("res://assets/sprites/objects/bounce_mushroom.png")
			_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(_pic)
		_pic.scale = Vector2(1.0 + _squash * 0.25, 1.0 - _squash * 0.4)
		_pic.position.y = -_pic.texture.get_height() * 0.5 * _pic.scale.y + 2.0
	else:
		_puff -= delta
		if _puff <= 0.0 and get_parent():
			_puff = 0.12
			ParticleBurst.spawn_at(get_parent(), global_position + Vector2(randf_range(-7, 7), -4), 3, Color(1, 1, 1, 0.8), Color(0.8, 0.9, 1.0, 0.6), 60.0, 190.0, 0.8, 4, -60.0, Vector2.UP, 16.0)

func _draw() -> void:
	if look == "steam":
		draw_colored_polygon(PackedVector2Array([Vector2(-20, 1), Vector2(-15, -6), Vector2(-7, -7), Vector2(-5, -2), Vector2(5, -2), Vector2(8, -8), Vector2(16, -5), Vector2(21, 1)]), Color("2a3048"))
		draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-14, -5), Vector2(-8, -5), Vector2(-6, 0)]), Color("7a84a4"))
		draw_colored_polygon(PackedVector2Array([Vector2(6, 0), Vector2(9, -6), Vector2(15, -4), Vector2(18, 0)]), Color("5a6484"))
		draw_rect(Rect2(-5, -2, 10, 3), Color("ffcf8a"))
		return
	if look != "":
		return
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
