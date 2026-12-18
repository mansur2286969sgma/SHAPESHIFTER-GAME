class_name DummyTarget
extends StaticBody2D

## Training dummy for testing melee combat and weapon strikes.
## Shows floating damage numbers and respawns when defeated.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

signal took_damage(amount: int, source: String)

@export_group("Stats")
@export var max_health: int = 10
@export var dummy_color: Color = Color(0.7, 0.3, 0.3)
@export var dummy_size: Vector2 = Vector2(28, 48)

var current_health: int = 10
var is_dead: bool = false

@onready var color_rect: ColorRect = $ColorRect
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hp_bar: ProgressBar = $HPBar
@onready var hp_label: Label = $HPLabel
@onready var feedback_label: Label = $FeedbackLabel
@onready var respawn_timer: Timer = $RespawnTimer

func _ready() -> void:
	add_to_group("enemies")
	current_health = max_health
	if color_rect:
		color_rect.color = dummy_color
		color_rect.size = dummy_size
		color_rect.position = -dummy_size / 2.0
	if collision_shape and collision_shape.shape is RectangleShape2D:
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect: RectangleShape2D = collision_shape.shape
		rect.size = dummy_size
	
	if hp_bar:
		hp_bar.max_value = max_health
		hp_bar.value = current_health
	if hp_label:
		hp_label.text = "%d / %d" % [current_health, max_health]
	if feedback_label:
		feedback_label.visible = false
	
	var sf = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/dummy_target", Vector2i(28, 48), {
		"idle": {"frames": 4, "fps": 5.0, "loop": true},
		"hurt": {"frames": 3, "fps": 10.0, "loop": false},
	})
	if sf != null:
		var aspr = AnimatedSprite2D.new()
		aspr.name = "AnimSprite"
		aspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		aspr.sprite_frames = sf
		add_child(aspr)
		aspr.play("idle")
		if color_rect:
			color_rect.visible = false
	
	respawn_timer.timeout.connect(_on_respawn)

func take_damage(amount: int, source: String) -> void:
	if is_dead:
		return
	
	current_health = max(0, current_health - amount)
	if hp_bar:
		hp_bar.value = current_health
	if hp_label:
		hp_label.text = "%d / %d" % [current_health, max_health]
	
	took_damage.emit(amount, source)
	
	# Visual hit flash and floating combat text
	_show_feedback("-%d (%s)" % [amount, tr(source)])
	_flash_hit()
	
	if current_health <= 0:
		_die()

func _flash_hit() -> void:
	var original_color = dummy_color
	color_rect.color = Color.WHITE
	var tween = create_tween()
	tween.tween_property(color_rect, "color", original_color, 0.15)

func _show_feedback(text: String) -> void:
	if not feedback_label:
		return
	feedback_label.text = text
	feedback_label.visible = true
	feedback_label.position = Vector2(-dummy_size.x, -dummy_size.y - 20)
	var tween = create_tween()
	tween.tween_property(feedback_label, "position", Vector2(-dummy_size.x, -dummy_size.y - 40), 0.5)
	tween.parallel().tween_property(feedback_label, "modulate:a", 0.0, 0.5).from(1.0)
	tween.tween_callback(func(): feedback_label.visible = false)

func _die() -> void:
	is_dead = true
	color_rect.color = Color(0.3, 0.3, 0.3, 0.5)
	if hp_label:
		hp_label.text = "DEFEATED"
	respawn_timer.start(1.5)

func _on_respawn() -> void:
	is_dead = false
	current_health = max_health
	color_rect.color = dummy_color
	if hp_bar:
		hp_bar.value = current_health
	if hp_label:
		hp_label.text = "%d / %d" % [current_health, max_health]
