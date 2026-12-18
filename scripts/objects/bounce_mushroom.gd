class_name BounceMushroom
extends Area2D

## Springy mushroom: land on it (or walk onto it) to get launched high.
## Holding Jump while bouncing goes a bit higher.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export var bounce_velocity: float = 620.0
@export var boosted_velocity: float = 720.0

var _cooldown: float = 0.0
var _spr: Sprite2D = null

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, 10)
	cs.shape = r
	cs.position = Vector2(0, -5)
	add_child(cs)
	_spr = SpriteLoaderClass.apply_object_sprite(self, "bounce_mushroom", [], Vector2(28, 20))
	if _spr:
		_spr.centered = true
		_spr.position = Vector2(0, -10)

func _physics_process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta
		return
	for body in get_overlapping_bodies():
		if body.is_in_group("player") and "velocity" in body and body.velocity.y >= -10.0:
			_bounce(body)
			return

func _bounce(body: Node2D) -> void:
	_cooldown = 0.25
	var v := boosted_velocity if Input.is_action_pressed("jump") else bounce_velocity
	body.velocity.y = -v
	if "coyote_timer" in body:
		body.coyote_timer = 0.0
	if "_sprite_squash" in body:
		body._sprite_squash = Vector2(0.75, 1.35)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_pitch"):
		am.play_sfx_pitch("bounce", 1.0, 0.0)
	if _spr:
		var tw = create_tween()
		_spr.scale = Vector2(1.3, 0.6)
		tw.tween_property(_spr, "scale", Vector2(0.9, 1.15), 0.08)
		tw.tween_property(_spr, "scale", Vector2.ONE, 0.12)
