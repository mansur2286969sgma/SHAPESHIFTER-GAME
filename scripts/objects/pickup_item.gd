class_name PickupItem
extends Area2D

## Pickup item (Stick or Stone) for Human form.
## Increases punch damage and changes melee reach.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

signal picked_up(by_player)
signal dropped()

@export_group("Item Properties")
@export var item_type: String = "stick" # "stick" or "stone"
@export var item_name: String = "Stick"
@export var damage_bonus: int = 1
@export var reach_bonus: float = 14.0
@export var item_color: Color = Color(0.65, 0.42, 0.22) # Brown
@export var item_size: Vector2 = Vector2(20, 6)
@export var fall_gravity: float = 980.0

var is_held: bool = false
var vertical_velocity: float = 0.0

@onready var color_rect: ColorRect = $ColorRect
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var prompt_label: Label = $PromptLabel

func _ready() -> void:
	update_visuals()
	prompt_label.visible = false
	prompt_label.text = "[E] Pick up " + item_name
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	print("[PickupItem] Ready: ", item_name, " at ", global_position)

func update_visuals() -> void:
	if color_rect:
		color_rect.color = item_color
		color_rect.size = item_size
		color_rect.position = -item_size / 2.0
	if collision_shape and collision_shape.shape is RectangleShape2D:
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect_shape: RectangleShape2D = collision_shape.shape
		rect_shape.size = item_size + Vector2(16, 16) # generous pickup trigger area
	SpriteLoaderClass.apply_object_sprite(self, "pickup_" + item_type, [color_rect], item_size)

func _physics_process(delta: float) -> void:
	if is_held:
		return
	
	# Simple floor raycast check to settle on platforms
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 8))
	query.exclude = [self]
	var result = space_state.intersect_ray(query)
	
	if result.is_empty():
		vertical_velocity += fall_gravity * delta
		global_position.y += vertical_velocity * delta
	else:
		vertical_velocity = 0.0
		global_position.y = result.position.y - (item_size.y / 2.0)

func on_pickup(holder: Node2D) -> void:
	is_held = true
	prompt_label.visible = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	picked_up.emit(holder)

func on_drop(drop_pos: Vector2) -> void:
	is_held = false
	global_position = drop_pos
	vertical_velocity = 0.0
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	dropped.emit()

func _on_body_entered(body: Node2D) -> void:
	if not is_held and body.is_in_group("player"):
		prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		prompt_label.visible = false
