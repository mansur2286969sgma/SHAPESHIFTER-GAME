class_name MovingPlatform
extends AnimatableBody2D

## Platform that glides back and forth between its start position and start + travel.
## The player rides it automatically (CharacterBody2D platform handling).

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export var size: Vector2 = Vector2(64, 12)
@export var travel: Vector2 = Vector2(200, 0)
@export var period: float = 4.0 ## seconds for a full there-and-back trip
@export var pause_at_ends: float = 0.4

var _start: Vector2
var _t: float = 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	sync_to_physics = true
	_start = position
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.one_way_collision = true # you can jump up through it
	add_child(cs)
	var spr = SpriteLoaderClass.apply_object_sprite(self, "moving_platform", [], size, true)
	if spr == null:
		var rect := ColorRect.new()
		rect.color = Color(0.47, 0.33, 0.2)
		rect.size = size
		rect.position = -size / 2.0
		add_child(rect)

func _physics_process(delta: float) -> void:
	_t += delta
	var half := period * 0.5
	var move_time := maxf(0.1, half - pause_at_ends)
	var ph := fmod(_t, period)
	var u: float
	if ph < half:
		u = clampf(ph / move_time, 0.0, 1.0)
	else:
		u = 1.0 - clampf((ph - half) / move_time, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u) # smoothstep
	position = _start + travel * u
