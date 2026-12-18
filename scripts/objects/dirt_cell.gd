class_name DirtCell
extends StaticBody2D

## One 24x24 block of soft dirt (see DirtField). Only the Mole can dig it.

const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

var texture: Texture2D = null
var variant: int = 0

func _ready() -> void:
	add_to_group("diggable")
	collision_layer = 2
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(24, 24)
	cs.shape = r
	add_child(cs)
	if texture:
		var s := Sprite2D.new()
		s.texture = texture
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.region_enabled = true
		s.region_rect = Rect2(24 * variant, 0, 24, 24)
		add_child(s)
	else:
		var c := ColorRect.new()
		c.color = Color(0.45, 0.3, 0.2)
		c.size = Vector2(24, 24)
		c.position = Vector2(-12, -12)
		add_child(c)

func dig() -> void:
	if is_queued_for_deletion():
		return
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent().get_parent() if get_parent().get_parent() else get_parent(), global_position, 10, Color(0.5, 0.34, 0.22), Color(0.7, 0.52, 0.36), 30.0, 110.0, 0.35, 3, 300.0)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("mole_dig", 0.12)
	queue_free()
