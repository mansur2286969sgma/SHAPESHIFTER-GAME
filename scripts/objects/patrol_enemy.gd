class_name PatrolEnemy
extends CharacterBody2D

## Simple patrolling square enemy with HP.
## Can be damaged by Human punch, Bear smash, or Fox dash.

signal defeated(enemy: Node2D)

@export_group("Enemy Stats")
@export var max_health: int = 4
@export var move_speed: float = 65.0
@export var patrol_distance: float = 90.0
@export var enemy_size: Vector2 = Vector2(28, 28)
@export var enemy_color: Color = Color(0.85, 0.22, 0.38)
@export var gravity: float = 1200.0

var current_health: int = 4
var start_x: float = 0.0
var direction: float = 1.0
var is_dead: bool = false

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect
@onready var hp_bar: ProgressBar = $HPBar
@onready var hp_label: Label = $HPLabel
@onready var feedback_label: Label = $FeedbackLabel
@onready var ledge_ray: RayCast2D = $LedgeRay

func _ready() -> void:
	add_to_group("enemies")
	start_x = global_position.x
	current_health = max_health
	
	if color_rect:
		color_rect.color = enemy_color
		color_rect.size = enemy_size
		color_rect.position = -enemy_size / 2.0
	if collision_shape and collision_shape.shape is RectangleShape2D:
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = enemy_size
	if hp_bar:
		hp_bar.max_value = max_health
		hp_bar.value = current_health
	if hp_label:
		hp_label.text = "%d/%d" % [current_health, max_health]
	if feedback_label:
		feedback_label.visible = false
	
	_update_ledge_ray()

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	
	if not is_on_floor():
		velocity.y += gravity * delta
	
	velocity.x = direction * move_speed
	move_and_slide()
	
	# Reverse direction at walls, ledges, or patrol bounds
	var hit_wall = is_on_wall()
	var at_ledge = is_on_floor() and ledge_ray and not ledge_ray.is_colliding()
	var past_bounds = (direction > 0.0 and global_position.x >= start_x + patrol_distance) or \
					  (direction < 0.0 and global_position.x <= start_x - patrol_distance)
	
	if hit_wall or at_ledge or past_bounds:
		direction *= -1.0
		_update_ledge_ray()

func _update_ledge_ray() -> void:
	if ledge_ray:
		ledge_ray.position.x = direction * (enemy_size.x * 0.6)

func take_damage(amount: int, source: String) -> void:
	if is_dead:
		return
	
	current_health = maxi(0, current_health - amount)
	if hp_bar:
		hp_bar.value = current_health
	if hp_label:
		hp_label.text = "%d/%d" % [current_health, max_health]
	
	_flash_hit()
	_show_feedback("-%d (%s)" % [amount, source])
	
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
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	defeated.emit(self)
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)
