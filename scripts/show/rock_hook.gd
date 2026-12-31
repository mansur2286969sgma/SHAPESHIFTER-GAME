class_name RockHook
extends SwingVine

## A knob of rock to throw the rope over ([dash] in the air, like every hook). First the rope
## catches, then the girl swings on it like a pendulum: forward pumps, jump lets go.

const REACH := 235.0
const WANT := 108.0                # the rope is pulled to this length

var look := ""                     # "" snow, "_moss", "_bare", "_lair"
var _lit := 0.0
var _s: Sprite2D

func _ready() -> void:
	add_to_group("rock_hooks")
	z_index = -1
	_s = Sprite2D.new()
	_s.texture = load("res://scripts/core/sprite_loader.gd").load_texture_safe("res://assets/sprites/objects/rock_hook%s.png" % look)
	_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_s.position = Vector2(-1, -12)
	add_child(_s)
	length = WANT

func touch(_p: Vector2) -> float:
	return -1.0                    # only the rope, not the hand

## The rope is thrown from here with this speed
func catch(from: Vector2, v: Vector2, dir: float) -> void:
	var rel := from - global_position
	length = clampf(rel.length(), 60.0, REACH)
	angle = clampf(atan2(rel.x, rel.y), -1.2, 1.2)
	speed = clampf((v.x * cos(angle) - v.y * sin(angle)) / length, -3.0, 3.0)
	if absf(speed) < 1.2:
		speed = 1.2 * dir

func _physics_process(delta: float) -> void:
	if rider != null:
		length = move_toward(length, WANT, 190.0 * delta)
		pump *= 1.5
	super._physics_process(delta)
	var p := get_tree().get_first_node_in_group("player") as Player
	var near: bool = p != null and rider == null and p.current_form.form_id == "human" and p.global_position.distance_to(global_position) < REACH and p.global_position.y > global_position.y
	_lit = move_toward(_lit, 1.0 if near else 0.0, delta * 6.0)
	_s.modulate = Color.WHITE.lerp(Color(1.55, 1.4, 1.05), _lit)

func _draw() -> void:
	if rider != null:
		var to := Vector2(sin(angle), cos(angle)) * length
		draw_line(Vector2.ZERO, to, Color("2a1c18"), 4.0)
		draw_line(Vector2.ZERO, to, Color("e0b878"), 2.0)
	elif _lit > 0.05:
		draw_arc(Vector2(0, 2), 17.0 + sin(_t * 6.0) * 2.0, 0, TAU, 20, Color(1.0, 0.85, 0.5, 0.75 * _lit), 2.0)
