class_name SpitterPlant
extends StaticBody2D

## Thorn spitter: a plant that can't move but spits seeds at you from a distance.
## Close up it only hurts on touch, so rush it, stomp it, or block the seed... with your face.
## Seeds fly straight and break on walls. Placed automatically on wide platforms (see populate()).

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

@export var max_health: int = 2
@export var contact_damage: int = 1
@export var seed_damage: int = 1
@export var sight_range: float = 230.0
@export var fire_interval: float = 2.2
@export var seed_speed: float = 170.0

var current_health: int = 2
var is_dead: bool = false
var _cd: float = 1.0
var _charge: float = 0.0
var _dir: float = -1.0
var _anim: AnimatedSprite2D
var _hit_flash: float = 0.0
const BODY := Vector2(14, 22)

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = BODY
	cs.shape = r
	add_child(cs)
	_apply_difficulty()
	current_health = max_health
	_cd = randf_range(0.6, fire_interval)
	var sf := SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/spitter", Vector2i(22, 24), {
		"spitter": {"frames": 5, "fps": 3.0, "loop": true},
	})
	_anim = AnimatedSprite2D.new()
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if sf and sf.has_animation("spitter"):
		_anim.sprite_frames = sf
		_anim.animation = "spitter"
		_anim.pause()
	_anim.position = Vector2(0, -1)
	add_child(_anim)

func _apply_difficulty() -> void:
	var d: Dictionary = GameState.difficulty_for(self)
	max_health = ceili(max_health * float(d.get("hp", 1.0)))
	contact_damage = maxi(contact_damage, int(d.get("dmg", 1)))
	seed_damage = maxi(seed_damage, int(d.get("dmg", 1)))
	fire_interval /= float(d.get("speed", 1.0))

func _player() -> Node2D:
	var ps = get_tree().get_nodes_in_group("player")
	return ps[0] if not ps.is_empty() and is_instance_valid(ps[0]) else null

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var p := _player()
	_hit_flash = maxf(0.0, _hit_flash - delta)
	if p == null:
		return
	var d := p.global_position - global_position
	_dir = signf(d.x) if absf(d.x) > 2.0 else _dir
	_anim.flip_h = _dir < 0.0
	_check_contact(p)
	var frame := 0 if fmod(Time.get_ticks_msec() / 400.0, 2.0) < 1.0 else 1
	if _charge > 0.0:
		_charge -= delta
		frame = 2
		_anim.position.x = randf_range(-0.6, 0.6)
		if _charge <= 0.0:
			_spit()
			frame = 3
	else:
		_anim.position.x = 0.0
		_cd -= delta
		if _cd <= 0.0 and absf(d.x) < sight_range and absf(d.y) < 70.0 and _can_see(p):
			_charge = 0.45
			_cd = fire_interval
		elif _cd <= 0.0:
			_cd = 0.3
	if _cd > fire_interval - 0.25:
		frame = 3
	if _hit_flash > 0.0:
		frame = 4
	if _anim.sprite_frames:
		_anim.frame = frame

func _can_see(p: Node2D) -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -6), p.global_position, 2 | 16)
	q.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func _spit() -> void:
	if get_parent() == null:
		return
	var s := SpitterSeed.new()
	s.velocity = Vector2(_dir * seed_speed, 0.0)
	s.damage = seed_damage
	get_parent().add_child(s)
	s.global_position = global_position + Vector2(_dir * 10.0, -6.0)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_pitch"):
		am.play_sfx_pitch("seed_spit", 1.0, -3.0)

func _check_contact(p: Node2D) -> void:
	if not p.has_method("take_enemy_hit") or not ("current_form" in p) or p.current_form == null:
		return
	var ph: Vector2 = p.current_form.collider_size * 0.5
	var eh: Vector2 = BODY * 0.5
	var dd: Vector2 = (p.global_position - global_position).abs()
	if dd.x < ph.x + eh.x - 2.0 and dd.y < ph.y + eh.y - 2.0:
		p.take_enemy_hit(contact_damage, global_position, "Spitter", self)

func take_damage(amount: int, _source: String = "") -> void:
	if is_dead:
		return
	current_health -= maxi(1, amount)
	_hit_flash = 0.12
	_charge = 0.0
	_cd = maxf(_cd, 0.8)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("attack_hit", 0.1)
	if current_health <= 0:
		_die()

func _die() -> void:
	is_dead = true
	GameState.stat_add("enemies")
	collision_layer = 0
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("enemy_die", 0.1)
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position, 14, Color(0.75, 0.3, 0.6), Color(0.4, 0.8, 0.45), 40.0, 150.0, 0.5, 2, 300.0)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.3, 0.2), 0.15)
	tw.tween_callback(queue_free)

## Place a few spitters on wide, quiet platforms of a level (away from checkpoints, signs,
## doors, goals, water and other enemies). Deterministic per level.
static func populate(level: Node2D, count: int) -> int:
	var terrain := level.get_node_or_null("Terrain")
	if terrain == null or count <= 0:
		return 0
	var avoid: Array = []
	for n in level.find_children("*", "", true, false):
		if not (n is Node2D):
			continue
		var sp := str(n.get_script().resource_path) if n.get_script() else ""
		if sp.ends_with("checkpoint.gd") or sp.ends_with("hint_sign.gd") or sp.ends_with("goal_flag.gd") \
				or sp.ends_with("level_door.gd") or n.is_in_group("enemies") or n.is_in_group("boss") \
				or sp.ends_with("bounce_mushroom.gd") or sp.ends_with("berry_bush.gd") or sp.ends_with("boss_arena.gd") \
				or sp.ends_with("dirt_field.gd") or sp.ends_with("climbable_wall.gd") or sp.ends_with("gate_door.gd"):
			avoid.append((n as Node2D).global_position)
	var spawn := level.get_node_or_null("StartSpawn")
	if spawn:
		avoid.append((spawn as Node2D).global_position)
	var waters: Array = []
	for w in level.find_children("*", "Area2D", true, false):
		if w.get_script() and str(w.get_script().resource_path).ends_with("water_zone.gd") and "zone_size" in w:
			waters.append(Rect2(w.global_position - w.zone_size * 0.5 - Vector2(20, 20), w.zone_size + Vector2(40, 40)))
	# Route: checkpoints sorted by x; spitters only go near the route height
	var cps: Array = []
	for n in level.find_children("*", "Area2D", true, false):
		if n.get_script() and str(n.get_script().resource_path).ends_with("checkpoint.gd"):
			cps.append((n as Node2D).global_position)
	cps.sort_custom(func(a, b): return a.x < b.x)
	var arena_x := INF
	for n in level.find_children("*", "Area2D", true, false):
		if n.get_script() and str(n.get_script().resource_path).ends_with("boss_arena.gd") and "gate_x" in n:
			arena_x = minf(arena_x, float(n.gate_x) - 80.0)
	var space := level.get_world_2d().direct_space_state
	var candidates: Array = []
	for body in terrain.get_children():
		var cs := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs == null or not (cs.shape is RectangleShape2D):
			continue
		var size: Vector2 = (cs.shape as RectangleShape2D).size
		if size.x < 200.0:
			continue
		var top: float = (body as Node2D).global_position.y - size.y * 0.5
		var x0: float = (body as Node2D).global_position.x - size.x * 0.5
		for frac in [0.6, 0.4, 0.7, 0.3, 0.8, 0.5, 0.2, 0.9]:
			var pos := Vector2(x0 + size.x * frac, top - BODY.y * 0.5)
			var ok := true
			for a in avoid:
				if (a as Vector2).distance_to(pos) < 140.0:
					ok = false
					break
			for r in waters:
				if (r as Rect2).has_point(pos):
					ok = false
			if pos.x > arena_x or not _near_route(cps, pos):
				ok = false
			if not ok:
				continue
			# needs headroom and solid ground
			var probe := PhysicsPointQueryParameters2D.new()
			probe.position = pos + Vector2(0, -16)
			probe.collision_mask = 2 | 16
			if not space.intersect_point(probe).is_empty():
				continue
			candidates.append(pos)
			break
	candidates.sort_custom(func(a, b): return a.x < b.x)
	# spread them out along the level
	var placed := 0
	if candidates.is_empty():
		return 0
	var step := maxf(1.0, float(candidates.size()) / float(count))
	var i := 0.0
	var used: Array = []
	while placed < count and int(i) < candidates.size():
		var pos: Vector2 = candidates[int(i)]
		var near := false
		for u in used:
			if (u as Vector2).distance_to(pos) < 400.0:
				near = true
		if not near:
			var s := SpitterPlant.new()
			s.name = "Spitter_%d" % placed
			level.add_child(s)
			s.global_position = pos
			used.append(pos)
			placed += 1
		i += step
	return placed


static func _near_route(cps: Array, pos: Vector2) -> bool:
	if cps.size() < 2:
		return true
	for i in range(cps.size() - 1):
		var a: Vector2 = cps[i]
		var b: Vector2 = cps[i + 1]
		if pos.x >= a.x and pos.x <= b.x:
			var t := (pos.x - a.x) / maxf(1.0, b.x - a.x)
			var y := lerpf(a.y, b.y, t)
			return absf(pos.y - y) < 100.0
	return false


class SpitterSeed extends Area2D:
	var velocity := Vector2.ZERO
	var damage := 1
	var _life := 3.0
	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1 | 2 | 16
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 3.0
		cs.shape = c
		add_child(cs)
		var spr := Sprite2D.new()
		spr.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/enemies/spitter/seed.png")
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(spr)
		body_entered.connect(_on_body)
	func _physics_process(delta: float) -> void:
		position += velocity * delta
		rotation += delta * 10.0
		_life -= delta
		if _life <= 0.0:
			queue_free()
	func _on_body(b: Node) -> void:
		if b.is_in_group("player"):
			if b.has_method("take_enemy_hit"):
				b.take_enemy_hit(damage, global_position - velocity.normalized() * 10.0, "Seed")
		elif b is SpitterPlant:
			return
		queue_free()
