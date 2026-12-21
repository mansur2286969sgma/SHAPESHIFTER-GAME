class_name FrogEnemy
extends CharacterBody2D

## Hopping frog: sits for a moment, then leaps toward the player when they are close
## (or hops back and forth around its home spot). Hurts on touch, can be stomped.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

signal defeated(enemy: Node2D)

@export var max_health: int = 2
@export var gravity: float = 1100.0
@export var hop_velocity: Vector2 = Vector2(130.0, -330.0)
@export var wait_time: float = 1.1
@export var notice_range: float = 180.0
@export var home_range: float = 90.0
@export var enemy_size: Vector2 = Vector2(20, 14)
@export var contact_damage: int = 1

var current_health: int = 2
var is_dead: bool = false
var home_x: float = 0.0
var _wait: float = 0.0
var _dir: float = -1.0
var _hurt_t: float = 0.0
var anim_sprite: AnimatedSprite2D = null

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect

func _ready() -> void:
	add_to_group("enemies")
	_apply_difficulty()
	current_health = max_health
	home_x = global_position.x
	_wait = randf_range(0.2, wait_time)
	if collision_shape and collision_shape.shape is RectangleShape2D:
		collision_shape.shape = collision_shape.shape.duplicate()
		(collision_shape.shape as RectangleShape2D).size = enemy_size
	var sf = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/frog", Vector2i(24, 20), {
		"idle": {"frames": 2, "fps": 3.0, "loop": true},
		"jump": {"frames": 2, "fps": 8.0, "loop": true},
		"hurt": {"frames": 3, "fps": 10.0, "loop": false},
	})
	if sf != null:
		anim_sprite = AnimatedSprite2D.new()
		anim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		anim_sprite.sprite_frames = sf
		anim_sprite.position = Vector2(0, -3)
		add_child(anim_sprite)
		anim_sprite.play("idle")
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
	if _kb != Vector2.ZERO:
		velocity = _kb
		_kb = Vector2.ZERO
		_wait = maxf(_wait, 0.5)
	var p: Node2D = null
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and is_instance_valid(players[0]):
		p = players[0]
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_wait -= delta
		if _wait <= 0.0:
			_wait = wait_time + randf_range(-0.2, 0.3)
			if p and absf(p.global_position.x - global_position.x) < notice_range and absf(p.global_position.y - global_position.y) < 120.0:
				_dir = signf(p.global_position.x - global_position.x)
			else:
				# wander back and forth around home
				if absf(global_position.x - home_x) > home_range:
					_dir = signf(home_x - global_position.x)
				else:
					_dir = -_dir
			if _dir == 0.0:
				_dir = 1.0
			velocity = Vector2(_dir * hop_velocity.x, hop_velocity.y)
			if p and global_position.distance_to(p.global_position) < 260.0:
				var am = get_node_or_null("/root/AudioManager")
				if am and am.has_method("play_sfx_pitch"):
					am.play_sfx_pitch("frog_hop", randf_range(0.9, 1.15), -8.0)
	move_and_slide()
	if is_on_wall():
		_dir = -_dir
		velocity.x = _dir * absf(velocity.x)
	
	if _hurt_t > 0.0:
		_hurt_t -= delta
	if anim_sprite:
		anim_sprite.flip_h = _dir < 0.0
		var want = "hurt" if _hurt_t > 0.0 else ("jump" if not is_on_floor() else "idle")
		if anim_sprite.animation != want:
			anim_sprite.play(want)
	if p:
		_check_contact(p)
		if global_position.distance_to(p.global_position) <= 130.0:
			var am = get_node_or_null("/root/AudioManager")
			if am and am.has_method("notify_combat"):
				am.notify_combat()

func _check_contact(p: Node2D) -> void:
	if contact_damage <= 0 or not p.has_method("take_enemy_hit") or not ("current_form" in p) or p.current_form == null:
		return
	var ph: Vector2 = p.current_form.collider_size * 0.5
	var eh: Vector2 = enemy_size * 0.5
	var d: Vector2 = (p.global_position - global_position).abs()
	if d.x < ph.x + eh.x - 2.0 and d.y < ph.y + eh.y - 2.0:
		p.take_enemy_hit(contact_damage, global_position, "Frog", self)

func take_damage(amount: int, _source: String) -> void:
	if is_dead:
		return
	current_health -= amount
	_hurt_t = 0.25
	var tw = create_tween()
	tw.tween_property(self, "modulate", Color(2, 2, 2), 0.05)
	tw.tween_property(self, "modulate", Color.WHITE, 0.12)
	if current_health <= 0:
		_die()

func _die() -> void:
	is_dead = true
	GameState.stat_add("enemies")
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position, 12, Color(0.35, 0.75, 0.35), Color(0.85, 1.0, 0.6), 50.0, 140.0, 0.4, 3, 260.0)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("enemy_die", 0.1)
	defeated.emit(self)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)

## Later levels make enemies tougher, faster and hit harder (see GameState.LEVEL_DIFFICULTY).
func _apply_difficulty() -> void:
	var d: Dictionary = GameState.difficulty_for(self)
	max_health = ceili(max_health * float(d.get("hp", 1.0)))
	if contact_damage > 0:
		contact_damage = maxi(contact_damage, int(d.get("dmg", 1)))
	wait_time /= float(d.get("speed", 1.0))
