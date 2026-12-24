class_name DeepDark
extends Area2D

## A place with no light at all. Without the cat's eyes the hero takes a few steps and turns back.

var size := Vector2(100, 200)
## Where he is led back: -1 = to the left, 1 = to the right
var back := 1.0
var darkness: Darkness = null
var _busy := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	add_child(cs)

func _physics_process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or GameState.has_ability("cat_eyes"):
		if darkness:
			darkness.depth = 0.0
		return
	var edge := global_position.x + back * size.x * 0.5
	var inside := (edge - p.global_position.x) * back if absf(p.global_position.y - global_position.y) < size.y * 0.5 else -1.0
	if darkness:
		darkness.depth = clampf(inside / 40.0, 0.0, 1.0)
	if inside > 46.0 and not _busy:
		_turn_back(p)

func _turn_back(p: Player) -> void:
	_busy = true
	PlayerInput.locked = true
	p.velocity.x = 0.0
	p._show_feedback(tr("I can't see a thing..."), Color(0.75, 0.78, 0.95))
	await get_tree().create_timer(0.7, false).timeout
	var n := 0
	while is_instance_valid(p) and absf(global_position.x + back * size.x * 0.5 - p.global_position.x) < 60.0 and n < 90:
		if (p.global_position.x - (global_position.x + back * size.x * 0.5)) * back > 14.0:
			break
		p.facing_direction = back
		p.update_facing_visuals()
		p.velocity.x = back * 90.0
		n += 1
		await get_tree().physics_frame
	PlayerInput.locked = false
	_busy = false
