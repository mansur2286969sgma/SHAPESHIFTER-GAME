class_name FlyingEnemy
extends CharacterBody2D

## Bat: flies back and forth on a wavy path, swoops at the player when close.
## Ignores terrain (it flies). Hurts on touch. Good target for the Bird dive or a thrown Stick/Stone.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

signal defeated(enemy: Node2D)

@export_group("Bat Stats")
@export var max_health: int = 2
@export var fly_speed: float = 55.0
@export var patrol_distance: float = 110.0
@export var bob_amplitude: float = 14.0
@export var bob_speed: float = 3.0
@export var enemy_size: Vector2 = Vector2(22, 14)
@export var enemy_color: Color = Color(0.66, 0.33, 0.97)
@export var contact_damage: int = 1
## Swoop toward the player when they are within this distance (0 = never swoop)
@export var swoop_range: float = 110.0
@export var swoop_speed: float = 120.0

var current_health: int = 2
var is_dead: bool = false
var home: Vector2 = Vector2.ZERO
var direction: float = 1.0
var _t: float = 0.0
var _offset_x: float = 0.0
var _swoop: Vector2 = Vector2.ZERO
var anim_sprite: AnimatedSprite2D = null
var hurt_anim_timer: float = 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect
@onready var feedback_label: Label = $FeedbackLabel

func _ready() -> void:
	add_to_group("enemies")
	home = global_position
	_apply_difficulty()
	current_health = max_health
	_t = randf() * TAU
	if collision_shape and collision_shape.shape is RectangleShape2D:
		collision_shape.shape = collision_shape.shape.duplicate()
		(collision_shape.shape as RectangleShape2D).size = enemy_size
	if color_rect:
		color_rect.color = enemy_color
		color_rect.size = enemy_size
		color_rect.position = -enemy_size / 2.0
	if feedback_label:
		feedback_label.visible = false
	var sf = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/bat", Vector2i(28, 20), {
		"fly": {"frames": 4, "fps": 10.0, "loop": true},
		"hurt": {"frames": 3, "fps": 10.0, "loop": false},
	})
	if sf != null:
		anim_sprite = AnimatedSprite2D.new()
		anim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		anim_sprite.sprite_frames = sf
		add_child(anim_sprite)
		anim_sprite.play("fly")
		if color_rect:
			color_rect.visible = false

## Knockback from the hero's combo hits (decays quickly)
var _kb: Vector2 = Vector2.ZERO

func apply_knockback(v: Vector2) -> void:
	if is_dead:
		return
	_kb = v

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_t += delta * bob_speed
	_offset_x += direction * fly_speed * delta
	if absf(_offset_x) >= patrol_distance:
		_offset_x = clampf(_offset_x, -patrol_distance, patrol_distance)
		direction *= -1.0
	
	var p: Node2D = null
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and is_instance_valid(players[0]):
		p = players[0]
	
	# Swoop: drift toward the player while they're close, drift back home otherwise
	var target_swoop := Vector2.ZERO
	if p and swoop_range > 0.0 and global_position.distance_to(p.global_position) < swoop_range:
		target_swoop = (p.global_position - (home + Vector2(_offset_x, 0.0))).limit_length(70.0)
	_swoop = _swoop.move_toward(target_swoop, swoop_speed * delta)
	
	if _kb != Vector2.ZERO:
		_swoop += _kb * delta
		_kb = _kb.move_toward(Vector2.ZERO, 900.0 * delta)
		_swoop = _swoop.limit_length(110.0)
	global_position = home + Vector2(_offset_x, sin(_t) * bob_amplitude) + _swoop
	
	if hurt_anim_timer > 0.0:
		hurt_anim_timer -= delta
	if anim_sprite:
		anim_sprite.flip_h = direction < 0.0
		var want = "hurt" if hurt_anim_timer > 0.0 else "fly"
		if anim_sprite.animation != want:
			anim_sprite.play(want)
	
	if p:
		_check_contact_damage(p)
		if global_position.distance_to(p.global_position) <= 130.0:
			var am = get_node_or_null("/root/AudioManager")
			if am and am.has_method("notify_combat"):
				am.notify_combat()

func _check_contact_damage(p: Node2D) -> void:
	if contact_damage <= 0 or not p.has_method("take_enemy_hit") or not ("current_form" in p) or p.current_form == null:
		return
	var p_half: Vector2 = p.current_form.collider_size * 0.5
	var e_half: Vector2 = enemy_size * 0.5
	var d: Vector2 = (p.global_position - global_position).abs()
	if d.x < p_half.x + e_half.x - 2.0 and d.y < p_half.y + e_half.y - 2.0:
		if p.take_enemy_hit(contact_damage, global_position, "Bat", self):
			# Back off after a hit
			_swoop = (global_position - p.global_position).normalized() * 40.0

func take_damage(amount: int, source: String) -> void:
	if is_dead:
		return
	current_health = maxi(0, current_health - amount)
	hurt_anim_timer = 0.22
	_swoop = Vector2(0.0, -30.0)
	var tw = create_tween()
	tw.tween_property(self, "modulate", Color(2.0, 2.0, 2.0), 0.05)
	tw.tween_property(self, "modulate", Color.WHITE, 0.12)
	_show_feedback("-%d (%s)" % [amount, tr(source)])
	if current_health <= 0:
		_die()

func _show_feedback(text: String) -> void:
	if not feedback_label:
		return
	feedback_label.text = text
	feedback_label.visible = true
	feedback_label.position = Vector2(-55.0, -enemy_size.y - 22.0)
	var tween = create_tween()
	tween.tween_property(feedback_label, "position:y", feedback_label.position.y - 18.0, 0.45)
	tween.parallel().tween_property(feedback_label, "modulate:a", 0.0, 0.45).from(1.0)
	tween.tween_callback(func(): feedback_label.visible = false)

func _die() -> void:
	is_dead = true
	GameState.stat_add("enemies")
	if get_parent():
		preload("res://scripts/effects/particle_burst.gd").spawn_at(get_parent(), global_position, 14, Color(0.6, 0.45, 0.85), Color(1.0, 0.95, 0.7), 50.0, 150.0, 0.45, 3, 260.0)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("enemy_die", 0.1)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	defeated.emit(self)
	var tween = create_tween()
	tween.tween_property(self, "position:y", position.y + 30.0, 0.35)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback(queue_free)

## Later levels make enemies tougher, faster and hit harder (see GameState.LEVEL_DIFFICULTY).
func _apply_difficulty() -> void:
	var d: Dictionary = GameState.difficulty_for(self)
	max_health = ceili(max_health * float(d.get("hp", 1.0)))
	if contact_damage > 0:
		contact_damage = maxi(contact_damage, int(d.get("dmg", 1)))
	fly_speed *= float(d.get("speed", 1.0))
