class_name SkyGuard
extends CharacterBody2D

## A guard of the islands: hovers, shows that he is about to dive, dives, rests a moment.

var home := Vector2.ZERO
var hp := 6
var is_dead := false
var current_health := 6
var enemy_size := Vector2(24, 40)
var _s: AnimatedSprite2D
var _t := 0.0
var _mode := "hover"              # hover, warn, dive, rest
var _clock := 0.0
var _dir := Vector2.ZERO
var _flash := 0.0
var _hit := false

static func make(at: Vector2) -> SkyGuard:
	var g := SkyGuard.new()
	g.position = at
	g.home = at
	return g

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("foes")
	collision_layer = 8
	collision_mask = 2            # he does not dive through the islands
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = enemy_size
	cs.shape = r
	add_child(cs)
	_s = SkyGuest.flyer("birdman_black", Vector2(0, 38), "fly")
	_s.modulate = Color(1.5, 1.45, 1.6)
	add_child(_s)
	_clock = randf_range(0.6, 1.6)
	_t = randf() * TAU

func _hero() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_t += delta
	_clock -= delta
	_flash = maxf(0.0, _flash - delta)
	_s.modulate = Color(4, 4, 4) if _flash > 0.0 else (Color(2.2, 1.3, 1.2) if _mode == "warn" and int(_t * 14.0) % 2 == 0 else Color(1.5, 1.45, 1.6))
	var p := _hero()
	if p == null:
		return
	var to := p.global_position - global_position
	match _mode:
		"hover":
			var want := home + Vector2(sin(_t * 0.9) * 50.0, sin(_t * 2.1) * 8.0)
			velocity = (want - global_position).limit_length(1.0) * 90.0 if want.distance_to(global_position) > 4.0 else Vector2.ZERO
			_s.flip_h = to.x < 0.0
			if _clock <= 0.0 and to.length() < 250.0:
				_mode = "warn"
				_clock = 0.55
				_s.play("windup")
				velocity = Vector2.ZERO
				AudioManager.play_sfx_pitch("bird_fly", 0.7, -4.0)
		"warn":
			velocity = Vector2(0, -26)
			_dir = to.normalized()
			_s.flip_h = to.x < 0.0
			if _clock <= 0.0:
				_mode = "dive"
				_clock = 0.55
				_hit = false
				_s.play("dive")
				AudioManager.play_sfx("bird_dive")
		"dive":
			velocity = _dir * 330.0
			if not _hit and absf(to.x) < 24.0 and absf(to.y) < 36.0:
				_hit = true
				p.take_enemy_hit(1, global_position, "Guard", self)
			if _clock <= 0.0:
				_mode = "rest"
				_clock = 1.0
				_s.play("fly")
		"rest":
			velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
			if _clock <= 0.0:
				_mode = "hover"
				_clock = randf_range(1.0, 2.0)
	move_and_slide()

func take_damage(amount: int, _source: String) -> void:
	if is_dead:
		return
	current_health = maxi(0, current_health - amount)
	_flash = 0.08
	AudioManager.play_sfx("attack_hit", 0.1)
	ParticleBurst.spawn_at(get_parent(), global_position, 7, Color("6a5f86"), Color("c8d0dc"), 30.0, 120.0, 0.5, 3, 60.0)
	if current_health <= 0:
		# he folds his wings and falls into the clouds, they will catch him
		is_dead = true
		collision_layer = 0
		_s.play("hurt")
		var tw := create_tween()
		tw.tween_property(self, "position:y", position.y + 460.0, 1.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(queue_free)
