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
var is_thrown: bool = false
var throw_velocity: Vector2 = Vector2.ZERO
var thrower: Node2D = null

@onready var color_rect: ColorRect = $ColorRect
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var prompt_label: Label = $PromptLabel

func _ready() -> void:
	update_visuals()
	prompt_label.visible = false
	prompt_label.text = tr("[E] Pick up %s") % tr(item_name)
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
	if is_thrown:
		_process_thrown(delta)
		return
	
	# Simple floor raycast check to settle on platforms (terrain only: layer 2)
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 8))
	query.collision_mask = 2
	var result = space_state.intersect_ray(query)
	
	if result.is_empty():
		vertical_velocity += fall_gravity * delta
		global_position.y += vertical_velocity * delta
	else:
		vertical_velocity = 0.0
		global_position.y = result.position.y - (item_size.y / 2.0)

func on_pickup(holder: Node2D) -> void:
	is_held = true
	is_thrown = false
	visible = false # the player draws the held item itself
	prompt_label.visible = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	picked_up.emit(holder)

func on_drop(drop_pos: Vector2) -> void:
	is_held = false
	visible = true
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

## Thrown by the Human ("Throw Item" upgrade): flies in an arc, damages the first enemy it hits
func throw_item(start_pos: Vector2, vel: Vector2, by: Node2D) -> void:
	on_drop(start_pos)
	is_thrown = true
	throw_velocity = vel
	thrower = by
	prompt_label.visible = false

func _process_thrown(delta: float) -> void:
	throw_velocity.y += fall_gravity * delta
	var from = global_position
	var to = from + throw_velocity * delta
	var space_state = get_world_2d().direct_space_state
	# Enemies (layer 8) and breakables/cuttables (16) take the hit
	var q = PhysicsShapeQueryParameters2D.new()
	var sh = RectangleShape2D.new()
	sh.size = item_size + Vector2(4, 4)
	q.shape = sh
	q.transform = Transform2D(0.0, to)
	q.collision_mask = 8
	for hit in space_state.intersect_shape(q, 2):
		var body = hit.get("collider")
		if body and body.has_method("take_damage") and not ("is_dead" in body and body.is_dead):
			body.take_damage(1 + damage_bonus, item_name + " Throw")
			if thrower and is_instance_valid(thrower) and thrower.has_signal("situation_changed"):
				thrower.situation_changed.emit("damaged_enemy")
			_stop_throw(Vector2(-signf(throw_velocity.x) * 30.0, -120.0))
			return
	# Terrain stops the throw
	var rq = PhysicsRayQueryParameters2D.create(from, to)
	rq.collision_mask = 2
	var res = space_state.intersect_ray(rq)
	if not res.is_empty():
		global_position = res.position - throw_velocity.normalized() * 4.0
		_stop_throw(Vector2.ZERO)
		return
	global_position = to

func _stop_throw(_bounce: Vector2) -> void:
	is_thrown = false
	throw_velocity = Vector2.ZERO
	vertical_velocity = _bounce.y
