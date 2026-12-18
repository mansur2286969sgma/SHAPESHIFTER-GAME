class_name YetiSnowball
extends Node2D

## Snowball lobbed by the Yeti. Hurts on touch, bursts on the ground.

const GRAVITY := 700.0
const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

var velocity := Vector2.ZERO
var _life := 4.0

func _ready() -> void:
	add_to_group("yeti_projectiles")
	z_index = 5
	var tex = SpriteLoaderClass.load_texture_safe("res://assets/sprites/enemies/yeti/snowball.png")
	if tex:
		var s := Sprite2D.new()
		s.texture = tex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s)

func _physics_process(delta: float) -> void:
	_life -= delta
	velocity.y += GRAVITY * delta
	var from := global_position
	global_position += velocity * delta
	rotation += delta * 8.0
	var ps = get_tree().get_nodes_in_group("player")
	if not ps.is_empty():
		var p = ps[0]
		if is_instance_valid(p) and "current_form" in p and p.current_form:
			var half: Vector2 = p.current_form.collider_size * 0.5 + Vector2(5, 5)
			var d: Vector2 = (p.global_position - global_position).abs()
			if d.x < half.x and d.y < half.y:
				p.take_enemy_hit(1, global_position, "Snowball")
				_burst()
				return
	var q := PhysicsRayQueryParameters2D.create(from, global_position)
	q.collision_mask = 2
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty() or _life <= 0.0:
		_burst()

func _burst() -> void:
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position, 8, Color(0.9, 0.95, 1.0), Color.WHITE, 30.0, 110.0, 0.35, 2, 300.0)
	queue_free()


