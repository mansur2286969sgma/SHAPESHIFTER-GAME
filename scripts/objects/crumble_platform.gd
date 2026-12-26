class_name CrumblePlatform
extends StaticBody2D

## Stone ledge that cracks when you stand on it: it shakes for a moment, falls apart,
## and comes back a few seconds later.

@export var platform_size: Vector2 = Vector2(48, 12)
@export var shake_time: float = 0.45
@export var respawn_time: float = 2.6

## A picture of the place (rock, snow...) instead of the plain slab; its surface is on line 4
@export var skin := ""

var _skin: Sprite2D
var _state := 0   # 0 solid, 1 shaking, 2 gone
var _t := 0.0
var _cs: CollisionShape2D
var _sensor: Area2D

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	_cs = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = platform_size
	_cs.shape = r
	add_child(_cs)
	_sensor = Area2D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 1
	var scs := CollisionShape2D.new()
	var sr := RectangleShape2D.new()
	sr.size = Vector2(platform_size.x - 4, 6)
	scs.shape = sr
	scs.position = Vector2(0, -platform_size.y * 0.5 - 3)
	_sensor.add_child(scs)
	add_child(_sensor)
	add_to_group("crumble_platforms")
	if skin != "":
		_skin = Sprite2D.new()
		_skin.texture = load("res://scripts/core/sprite_loader.gd").load_texture_safe("res://assets/sprites/objects/%s.png" % skin)
		_skin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_skin.position.y = _skin.texture.get_height() * 0.5 - 4.0 - platform_size.y * 0.5
		add_child(_skin)

func _physics_process(delta: float) -> void:
	match _state:
		0:
			for b in _sensor.get_overlapping_bodies():
				if b.is_in_group("player") and b.is_on_floor():
					_state = 1
					_t = shake_time
					_play("ice_break", 1.4)
		1:
			_t -= delta
			if _t <= 0.0:
				_state = 2
				_t = respawn_time
				_cs.set_deferred("disabled", true)
				var pb = load("res://scripts/effects/particle_burst.gd")
				if get_parent():
					pb.spawn_at(get_parent(), global_position, 12, Color(0.55, 0.5, 0.48), Color(0.75, 0.7, 0.65), 30.0, 120.0, 0.5, 3, 400.0)
				_play("ice_break", 0.8)
		2:
			_t -= delta
			if _t <= 0.0 and not _player_inside():
				_state = 0
				_cs.set_deferred("disabled", false)
	queue_redraw()

func _player_inside() -> bool:
	var ps = get_tree().get_nodes_in_group("player")
	if ps.is_empty():
		return false
	var p: Node2D = ps[0]
	var half: Vector2 = platform_size * 0.5 + Vector2(14, 26)
	var d := (p.global_position - global_position).abs()
	return d.x < half.x and d.y < half.y

func _draw() -> void:
	if _skin:
		_skin.position.x = randf_range(-1.5, 1.5) if _state == 1 else 0.0
		_skin.visible = _state != 2 or _t < respawn_time * 0.25
		_skin.modulate.a = 1.0 if _state != 2 else 0.4
		return
	if _state == 2:
		var k := 1.0 - clampf(_t / respawn_time, 0.0, 1.0)
		if k > 0.75:
			draw_rect(Rect2(-platform_size * 0.5, platform_size), Color(0.6, 0.55, 0.5, (k - 0.75) * 1.6), false, 1.0)
		return
	var off := Vector2.ZERO
	if _state == 1:
		off = Vector2(randf_range(-1.5, 1.5), randf_range(-0.5, 0.5))
	var r := Rect2(-platform_size * 0.5 + off, platform_size)
	draw_rect(r, Color(0.46, 0.42, 0.4))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color(0.66, 0.62, 0.58))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 2), Vector2(r.size.x, 2)), Color(0.3, 0.27, 0.27))
	# cracks
	var c := Color(0.2, 0.17, 0.17)
	var n := int(platform_size.x / 14.0)
	for i in n:
		var x := r.position.x + 7.0 + i * 14.0
		draw_line(Vector2(x, r.position.y + 2), Vector2(x + 3, r.position.y + r.size.y * 0.6), c, 1.0)
	if _state == 1:
		draw_line(r.position + Vector2(4, r.size.y * 0.5), r.end - Vector2(4, r.size.y * 0.5), c, 1.0)

func _play(sfx: String, pitch: float) -> void:
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_pitch"):
		am.play_sfx_pitch(sfx, pitch, -4.0)
