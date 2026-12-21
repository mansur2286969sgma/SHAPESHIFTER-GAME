class_name Spikes
extends Area2D

## A row of spikes. Touching them hurts and puts you back on the last safe ground
## (Hollow Knight style). A downward strike onto them is a pogo bounce instead.

@export var width: float = 48.0
## 0 = pointing up, 180 = pointing down (ceiling), 90 / -90 = walls
@export var angle_deg: float = 0.0

func _ready() -> void:
	collision_layer = 16
	collision_mask = 1
	monitorable = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width - 4.0, 7.0)
	cs.shape = r
	cs.position = Vector2(0, -4)
	add_child(cs)
	rotation_degrees = angle_deg
	add_to_group("pogo")
	add_to_group("hazards")
	z_index = 2
	body_entered.connect(_on_body)
	body_exited.connect(func(b): if "_hazard_touch" in b: b._hazard_touch = maxi(0, b._hazard_touch - 1))

func _on_body(b: Node) -> void:
	if not b.is_in_group("player"):
		return
	if "_hazard_touch" in b:
		b._hazard_touch += 1
	if b.has_method("hazard_hit"):
		b.hazard_hit(1)

func on_pogo(_p: Node) -> void:
	pass

## Still standing in the spikes when the blink ends: hurt again
func _physics_process(_delta: float) -> void:
	for b in get_overlapping_bodies():
		if b.is_in_group("player") and "invuln_timer" in b and b.invuln_timer <= 0.0 and b.has_method("hazard_hit"):
			b.hazard_hit(1)

func _draw() -> void:
	var n := int(width / 8.0)
	var x0 := -width * 0.5
	for i in n:
		var x := x0 + i * 8.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 8, 0), Vector2(x + 4, -9)]), Color(0.72, 0.72, 0.78))
		draw_line(Vector2(x + 4, -9), Vector2(x + 6, -2), Color(0.95, 0.95, 1.0), 1.0)
	draw_rect(Rect2(x0, -1, width, 2), Color(0.3, 0.28, 0.32))
