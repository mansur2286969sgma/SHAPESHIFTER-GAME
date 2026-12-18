class_name HeavyBox
extends CharacterBody2D

## A heavy crate that only the Bear form can push.
## Emits situation_changed("pushed_box") on the pusher once moved past a threshold.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export_group("Box Properties")
@export var box_size: Vector2 = Vector2(44, 44)
@export var box_color: Color = Color(0.42, 0.34, 0.24)
@export var gravity: float = 1200.0
@export var push_threshold_for_refund: float = 24.0
@export var is_hanging: bool = false
## Extra-heavy crate: the Bear needs the "Strong Push" upgrade to move it
@export var extra_heavy: bool = false

var push_anchor_x: float = 0.0
var is_being_pushed: bool = false
var last_pusher: Node2D = null

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect
@onready var inner_rect: ColorRect = $InnerRect
@onready var hint_label: Label = $HintLabel

func _ready() -> void:
	push_anchor_x = global_position.x
	if extra_heavy:
		modulate = Color(0.6, 0.62, 0.7) # iron-bound crate
	if color_rect:
		color_rect.color = box_color
		color_rect.size = box_size
		color_rect.position = -box_size / 2.0
	if inner_rect:
		var inner_size = box_size - Vector2(10, 10)
		inner_rect.size = inner_size
		inner_rect.position = -inner_size / 2.0
	if collision_shape and collision_shape.shape is RectangleShape2D:
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = box_size
	if hint_label:
		hint_label.visible = false
	SpriteLoaderClass.apply_object_sprite(self, "heavy_box", [color_rect, inner_rect], box_size)

func _physics_process(delta: float) -> void:
	if is_hanging:
		velocity = Vector2.ZERO
		return
	
	if not is_on_floor():
		velocity.y += gravity * delta
	
	if not is_being_pushed:
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	is_being_pushed = false
	
	move_and_slide()
	
	if last_pusher and absf(global_position.x - push_anchor_x) >= push_threshold_for_refund:
		push_anchor_x = global_position.x
		var am = get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_sfx"):
			am.play_sfx("bear_push")
		if last_pusher.has_signal("situation_changed"):
			last_pusher.situation_changed.emit("pushed_box")

func release_from_rope() -> void:
	is_hanging = false

## Called by Player when pushing horizontally against this box.
func try_push(push_dir: float, push_force: float, pusher: Node2D) -> bool:
	var needed: float = 300.0 if extra_heavy else 150.0
	if push_force < needed:
		_show_heavy_hint("Too heavy! (Need Strong Push)" if (extra_heavy and push_force >= 150.0) else "Heavy! (Need Bear)")
		return false
	
	is_being_pushed = true
	last_pusher = pusher
	velocity.x = push_dir * (push_force * 0.45)
	return true

func _show_heavy_hint(text: String = "Heavy! (Need Bear)") -> void:
	if not hint_label or hint_label.visible:
		return
	hint_label.text = text
	hint_label.visible = true
	hint_label.modulate.a = 1.0
	var tween = create_tween()
	tween.tween_interval(0.7)
	tween.tween_property(hint_label, "modulate:a", 0.0, 0.25)
	tween.tween_callback(func(): hint_label.visible = false)
