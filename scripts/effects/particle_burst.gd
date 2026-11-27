class_name ParticleBurst
extends Node2D

## Reusable pixel-art particle burst effect using simple colored square rects.
## Can be configured for transformation bursts, dust puffs, water splashes, wall breaks, and sparkles.

@export var particle_count: int = 10
@export var base_color: Color = Color(1.0, 0.9, 0.5, 1.0)
@export var accent_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var min_speed: float = 35.0
@export var max_speed: float = 115.0
@export var lifetime: float = 0.35
@export var particle_size: int = 3
@export var gravity_y: float = 160.0
@export var spread_angle_deg: float = 360.0
@export var base_direction: Vector2 = Vector2.UP

var _particles: Array[Dictionary] = []
var _elapsed: float = 0.0
var _started: bool = false

func _ready() -> void:
	z_index = 25
	if not _started:
		start_burst()

func setup_and_start(count: int, col1: Color, col2: Color, spd_min: float, spd_max: float, life: float, p_size: int = 3, grav: float = 160.0, dir: Vector2 = Vector2.UP, spread_deg: float = 360.0) -> void:
	particle_count = count
	base_color = col1
	accent_color = col2
	min_speed = spd_min
	max_speed = spd_max
	lifetime = life
	particle_size = p_size
	gravity_y = grav
	base_direction = dir.normalized() if dir.length_squared() > 0.001 else Vector2.UP
	spread_angle_deg = spread_deg
	start_burst()

func start_burst() -> void:
	_started = true
	_elapsed = 0.0
	for c in get_children():
		c.queue_free()
	_particles.clear()
	
	var base_ang: float = base_direction.angle()
	var half_spread: float = deg_to_rad(spread_angle_deg) * 0.5
	
	for i in range(particle_count):
		var rect := ColorRect.new()
		var sz := float(maxi(2, particle_size + (i % 2)))
		rect.size = Vector2(sz, sz)
		rect.position = -rect.size * 0.5
		rect.color = base_color if (i % 2 == 0) else accent_color
		add_child(rect)
		
		var ang: float = base_ang + randf_range(-half_spread, half_spread)
		if spread_angle_deg >= 359.0:
			ang = (TAU * float(i) / float(maxi(1, particle_count))) + randf_range(-0.25, 0.25)
		var spd: float = randf_range(min_speed, max_speed)
		var vel := Vector2(cos(ang), sin(ang)) * spd
		_particles.append({
			"node": rect,
			"pos": Vector2.ZERO,
			"vel": vel,
			"size": sz
		})

func _process(delta: float) -> void:
	if not _started:
		return
	_elapsed += delta
	var t: float = clampf(_elapsed / maxf(0.05, lifetime), 0.0, 1.0)
	if t >= 1.0:
		queue_free()
		return
	
	for p in _particles:
		var node: ColorRect = p["node"]
		if not is_instance_valid(node):
			continue
		var vel: Vector2 = p["vel"]
		vel.y += gravity_y * delta
		p["vel"] = vel
		var pos: Vector2 = p["pos"] + vel * delta
		p["pos"] = pos
		node.position = pos - (node.size * 0.5)
		node.modulate.a = 1.0 - (t * t)
		var sc: float = 1.0 - (t * 0.4)
		node.scale = Vector2(sc, sc)

static func spawn_at(parent: Node, world_pos: Vector2, count: int, col1: Color, col2: Color = Color.WHITE, spd_min: float = 40.0, spd_max: float = 120.0, life: float = 0.35, p_size: int = 3, grav: float = 160.0, dir: Vector2 = Vector2.UP, spread_deg: float = 360.0) -> Node2D:
	if parent == null:
		return null
	var pb := preload("res://scripts/effects/particle_burst.gd").new()
	pb.global_position = world_pos
	pb.setup_and_start(count, col1, col2, spd_min, spd_max, life, p_size, grav, dir, spread_deg)
	parent.add_child(pb)
	pb.global_position = world_pos
	return pb
