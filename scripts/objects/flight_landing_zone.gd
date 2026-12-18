class_name FlightLandingZone
extends Area2D

## Trigger zone on ledges/platforms unreachable without flight.
## Emits situation_changed("bird_flight_ledge") when the Bird lands here.

@export var zone_size: Vector2 = Vector2(120, 32)
@export var source_name: String = "bird_flight_ledge"

var triggered_for_visit: bool = false
var player_inside: Node2D = null

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect

func _ready() -> void:
	if color_rect:
		color_rect.visible = false # invisible trigger
		color_rect.size = zone_size
		color_rect.position = -zone_size / 2.0
	if collision_shape and collision_shape.shape is RectangleShape2D:
		# Sub-resources are shared between scene instances: give this instance its own shape
		collision_shape.shape = collision_shape.shape.duplicate()
		var rect := collision_shape.shape as RectangleShape2D
		rect.size = zone_size
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(_delta: float) -> void:
	if player_inside and not triggered_for_visit:
		if "current_form" in player_inside and player_inside.current_form != null:
			if player_inside.current_form.form_id == "bird" and player_inside.is_on_floor():
				triggered_for_visit = true
				if player_inside.has_signal("situation_changed"):
					player_inside.situation_changed.emit(source_name)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = body
		triggered_for_visit = false

func _on_body_exited(body: Node2D) -> void:
	if body == player_inside:
		player_inside = null
		triggered_for_visit = false
