class_name PatrolEnemy
extends CharacterBody2D

## Simple patrolling square enemy with HP.
## Can be damaged by Human punch, Bear smash, or Fox dash.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

signal defeated(enemy: Node2D)

@export_group("Enemy Stats")
@export var max_health: int = 4
@export var move_speed: float = 65.0
@export var patrol_distance: float = 90.0
@export var enemy_size: Vector2 = Vector2(28, 28)
@export var enemy_color: Color = Color(0.85, 0.22, 0.38)
@export var gravity: float = 1200.0
@export var combat_detection_range: float = 130.0
## Damage dealt to the player on touch (0 = harmless)
@export var contact_damage: int = 1

var current_health: int = 4
var start_x: float = 0.0
var direction: float = 1.0
var is_dead: bool = false
var anim_sprite: AnimatedSprite2D = null
var hurt_anim_timer: float = 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect
@onready var hp_bar: ProgressBar = $HPBar
@onready var hp_label: Label = $HPLabel
@onready var feedback_label: Label = $FeedbackLabel
@onready var ledge_ray: RayCast2D = $LedgeRay

func _ready() -> void:
	add_to_group("enemies")
	start_x = global_position.x
	_apply_difficulty()
	current_health = max_health
	
	if color_rect:
		color_rect.color = enemy_color
		color_rect.size = enemy_size
		color_rect.position = -enemy_size / 2.0
	if collision_shape and collision_shape.shape is RectangleShape2D:
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = enemy_size
	if hp_bar:
		hp_bar.max_value = max_health
		hp_bar.value = current_health
	if hp_label:
		hp_label.visible = false # numbers are noise; the small bar is enough
	if hp_bar:
		hp_bar.visible = false # appears after the first hit
	if feedback_label:
		feedback_label.visible = false
	
	_setup_sprites()
	_update_ledge_ray()

func _setup_sprites() -> void:
	var anim_defs = {
		"idle": {"frames": 4, "fps": 6.0, "loop": true},
		"run": {"frames": 4, "fps": 9.0, "loop": true},
		"hurt": {"frames": 3, "fps": 10.0, "loop": false},
	}
	var sf = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/patrol_enemy", Vector2i(28, 28), anim_defs)
	if sf != null:
		anim_sprite = AnimatedSprite2D.new()
		anim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		anim_sprite.sprite_frames = sf
		add_child(anim_sprite)
		anim_sprite.play("run")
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
	
	if not is_on_floor():
		velocity.y += gravity * delta
	
	velocity.x = direction * move_speed
	if _kb != Vector2.ZERO:
		velocity.x = _kb.x
		if _kb.y < 0.0 and is_on_floor():
			velocity.y = _kb.y
			_kb.y = 0.0
		_kb.x = move_toward(_kb.x, 0.0, 900.0 * delta)
		if absf(_kb.x) < 5.0:
			_kb = Vector2.ZERO
	move_and_slide()
	
	# Reverse direction at walls, ledges, or patrol bounds
	var hit_wall = is_on_wall()
	var at_ledge = is_on_floor() and ledge_ray and not ledge_ray.is_colliding()
	var past_bounds = (direction > 0.0 and global_position.x >= start_x + patrol_distance) or \
					  (direction < 0.0 and global_position.x <= start_x - patrol_distance)
	
	if hit_wall or at_ledge or past_bounds:
		direction *= -1.0
		_update_ledge_ray()
	
	if hurt_anim_timer > 0.0:
		hurt_anim_timer -= delta
	if anim_sprite and anim_sprite.sprite_frames:
		anim_sprite.flip_h = (direction < 0.0)
		var target_anim = "hurt" if hurt_anim_timer > 0.0 else "run"
		if anim_sprite.sprite_frames.has_animation(target_anim) and anim_sprite.animation != target_anim:
			anim_sprite.play(target_anim)
	
	# Adaptive combat music notification when player is nearby
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and is_instance_valid(players[0]):
		var p: Node2D = players[0]
		_check_contact_damage(p)
		if global_position.distance_to(p.global_position) <= combat_detection_range:
			var am = get_node_or_null("/root/AudioManager")
			if am and am.has_method("notify_combat"):
				am.notify_combat()

func _update_ledge_ray() -> void:
	if ledge_ray:
		ledge_ray.position.x = direction * (enemy_size.x * 0.6)

func take_damage(amount: int, source: String) -> void:
	if is_dead:
		return
	
	current_health = maxi(0, current_health - amount)
	if hp_bar:
		hp_bar.visible = true
		hp_bar.value = current_health
	if hp_label:
		hp_label.text = "%d/%d" % [current_health, max_health]
	
	hurt_anim_timer = 0.22
	_flash_hit()
	_show_feedback("-%d (%s)" % [amount, tr(source)])
	
	if current_health <= 0:
		_die()

func _flash_hit() -> void:
	if not color_rect:
		return
	color_rect.color = Color.WHITE
	var tween = create_tween()
	tween.tween_property(color_rect, "color", enemy_color, 0.15)

func _show_feedback(text: String) -> void:
	if not feedback_label:
		return
	feedback_label.text = text
	feedback_label.visible = true
	feedback_label.position = Vector2(-55.0, -enemy_size.y - 24.0)
	var tween = create_tween()
	tween.tween_property(feedback_label, "position:y", feedback_label.position.y - 18.0, 0.45)
	tween.parallel().tween_property(feedback_label, "modulate:a", 0.0, 0.45).from(1.0)
	tween.tween_callback(func(): feedback_label.visible = false)

func _die() -> void:
	is_dead = true
	GameState.stat_add("enemies")
	if get_parent():
		preload("res://scripts/effects/particle_burst.gd").spawn_at(get_parent(), global_position, 14, Color(0.85, 0.3, 0.4), Color(1.0, 0.95, 0.7), 50.0, 150.0, 0.45, 3, 260.0)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("enemy_die", 0.1)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	defeated.emit(self)
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)

## Touching the enemy hurts the player (the player handles i-frames, dash/dive immunity and knockback)
func _check_contact_damage(p: Node2D) -> void:
	if contact_damage <= 0 or not p.has_method("take_enemy_hit") or not ("current_form" in p) or p.current_form == null:
		return
	var p_half: Vector2 = p.current_form.collider_size * 0.5
	var e_half: Vector2 = enemy_size * 0.5
	var d: Vector2 = (p.global_position - global_position).abs()
	if d.x < p_half.x + e_half.x - 2.0 and d.y < p_half.y + e_half.y - 2.0:
		if p.take_enemy_hit(contact_damage, global_position, "Enemy", self):
			# Turn around after a hit so the enemy doesn't chase-pin the player
			direction = signf(global_position.x - p.global_position.x) if global_position.x != p.global_position.x else -direction
			_update_ledge_ray()

## Later levels make enemies tougher, faster and hit harder (see GameState.LEVEL_DIFFICULTY).
func _apply_difficulty() -> void:
	var d: Dictionary = GameState.difficulty_for(self)
	max_health = ceili(max_health * float(d.get("hp", 1.0)))
	if contact_damage > 0:
		contact_damage = maxi(contact_damage, int(d.get("dmg", 1)))
	move_speed *= float(d.get("speed", 1.0))
