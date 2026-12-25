class_name WallTorch
extends StaticBody2D

## A torch on the wall. One blow puts it out: guards without a light see only what is right in
## front of them. "lamp" is shared with the Darkness of the level.

const RADIUS := 105.0
var lamp: Array = []
var lit := true
var _fire: FireFX

static func make(pos: Vector2) -> WallTorch:
	var t := WallTorch.new()
	t.position = pos
	t.lamp = [pos + Vector2(0, 6), RADIUS]
	return t

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	z_index = -3
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 34)
	cs.shape = r
	add_child(cs)
	add_child(CampProps.picture("wall_torch", Vector2(0, 6), 0))
	_fire = FireFX.make(9.0, 15.0)
	_fire.position = Vector2(0, -1)
	add_child(_fire)

func take_damage(_amount: int, _source: String) -> void:
	if not lit:
		return
	lit = false
	lamp[1] = 1.0
	collision_layer = 0
	_fire.queue_free()
	AudioManager.play_sfx("ice_break", 0.2)
	ParticleBurst.spawn_at(get_parent(), position, 12, Color(0.5, 0.5, 0.58), Color(1.0, 0.6, 0.3), 15.0, 60.0, 0.7, 3, -70.0)

## Is this place lit by any of the lamps?
static func is_lit(lamps: Array, at: Vector2) -> bool:
	for l in lamps:
		if at.distance_to(l[0]) < l[1] * 0.8:
			return true
	return false
