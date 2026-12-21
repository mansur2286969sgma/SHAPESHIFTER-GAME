class_name PogoLantern
extends Area2D

## A floating glow-lantern you can bounce on with a downward strike (Down + Attack in the air),
## Hollow Knight style. It flickers when struck.

var _t := 0.0
var _hit := 0.0

func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	monitorable = true
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 8.0
	cs.shape = c
	add_child(cs)
	add_to_group("pogo")
	z_index = 3
	if Settings.lighting:
		Lighting.add_light(self, Color(1.0, 0.8, 0.4), 0.55, 0.9)

func on_pogo(_p: Node) -> void:
	_hit = 1.0
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_pitch"):
		am.play_sfx_pitch("refund", 1.6, -6.0)

func _process(delta: float) -> void:
	_t += delta
	_hit = maxf(0.0, _hit - delta * 3.0)
	queue_redraw()

func _draw() -> void:
	var y := sin(_t * 2.2) * 1.5
	# chain up
	draw_line(Vector2(0, -9 + y), Vector2(0, -16 + y), Color(0.4, 0.38, 0.35), 1.0)
	var glow := Color(1.0, 0.82, 0.4).lerp(Color.WHITE, _hit)
	draw_rect(Rect2(-6, -8 + y, 12, 14), Color(0.35, 0.28, 0.2))
	draw_rect(Rect2(-4, -6 + y, 8, 10), glow)
	draw_rect(Rect2(-7, -9 + y, 14, 2), Color(0.25, 0.2, 0.15))
	draw_rect(Rect2(-7, 5 + y, 14, 2), Color(0.25, 0.2, 0.15))
	# little down-arrow hint
	if fmod(_t, 1.2) < 0.6:
		draw_rect(Rect2(-1, 10 + y, 2, 3), Color(1, 1, 1, 0.35))
