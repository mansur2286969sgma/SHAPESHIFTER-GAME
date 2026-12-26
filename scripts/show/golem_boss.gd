class_name GolemBoss
extends StoryBoss

## The stone golem. Stone feels nothing; only when it has struck the floor with both fists and
## can't pull them out, the light in its chest is open.
## Fists: a wave runs along the floor. A long arm sweeps low. Far away: throws boulders.

enum S { SLEEP, RISE, WALK, RAISE, SLAM, STUCK, LIFT, THROW, SWEEP_WARN, SWEEP, DEAD }

const SIZE := Vector2(86, 118)
var state: S = S.SLEEP
var _last := ""
var _hit := false
var _fast := false

func _ready() -> void:
	boss_name = "Stone Golem"
	max_health = 120
	current_health = max_health
	setup_body("res://assets/sprites/enemies/golem", Vector2i(176, 150), {"idle": {"frames": 4, "fps": 4.0, "loop": true}, "walk": {"frames": 8, "fps": 8.0, "loop": true}, "raise": {"frames": 3, "fps": 6.0, "loop": false}, "slam": {"frames": 1, "fps": 1.0, "loop": false},
		"stuck": {"frames": 4, "fps": 8.0, "loop": true}, "lift": {"frames": 3, "fps": 5.0, "loop": false}, "throw": {"frames": 1, "fps": 1.0, "loop": false}, "sweep": {"frames": 4, "fps": 12.0, "loop": false}, "rise": {"frames": 8, "fps": 6.0, "loop": false}}, SIZE)
	z_index = -1
	collision_mask = 0
	shielded = true
	sprite.play("rise")
	sprite.pause()
	sprite.frame = 0

func wake() -> void:
	state = S.RISE
	_t = 1.7
	sprite.play("rise")
	AudioManager.play_sfx("wall_break")
	AudioManager.play_sfx("yeti_roar")

func _go(s: S, t: float, anim: String) -> void:
	state = s
	_t = t / _speed
	_hit = false
	shielded = s != S.STUCK
	play(anim)

func _physics_process(delta: float) -> void:
	_update_look(delta)
	if state in [S.SLEEP, S.DEAD]:
		return
	_t -= delta
	var p := hero()
	if p == null:
		return
	var dx := p.global_position.x - global_position.x
	sprite.modulate = Color(3, 3, 3) if _flash > 0.0 else Color.WHITE
	match state:
		S.RISE:
			if _t <= 0.0:
				show_bar()
				_go(S.WALK, 0.8, "walk")
		S.WALK:
			facing = signf(dx) if absf(dx) > 12.0 else facing
			position.x = clampf(position.x + facing * (92.0 if _fast else 68.0) * delta, arena_left + 60.0, arena_right - 60.0)
			if _t <= 0.0:
				if absf(dx) > 250.0:
					_go(S.LIFT, 0.75, "lift")
				elif absf(dx) < 150.0 and _last == "slam":
					_last = "sweep"
					_go(S.SWEEP_WARN, 0.5, "idle")
				else:
					_last = "slam"
					_go(S.RAISE, 0.72 if not _fast else 0.56, "raise")
		S.RAISE:
			facing = signf(dx) if _t > 0.25 and absf(dx) > 12.0 else facing
			position.x = clampf(position.x + facing * 60.0 * delta, arena_left + 60.0, arena_right - 60.0)
			if _t <= 0.0:
				_go(S.SLAM, 0.22, "slam")
				hit_box(Vector2(facing * 58.0, 30.0), Vector2(84, 70), 2)
				_quake(p)
		S.SLAM:
			if _t <= 0.0:
				_go(S.STUCK, 2.6 if not _fast else 2.2, "stuck")
		S.STUCK:
			if _t <= 0.0:
				AudioManager.play_sfx("yeti_roar")
				_go(S.WALK, 0.9 if not _fast else 0.55, "walk")
		S.LIFT:
			facing = signf(dx) if absf(dx) > 12.0 else facing
			if _t <= 0.0:
				_go(S.THROW, 0.4, "throw")
				var b := Boulder.new()
				b.position = global_position + Vector2(facing * 50.0, -30.0)
				var fly := 0.75
				b.speed = Vector2((dx - facing * 50.0) / fly, (p.global_position.y - b.position.y) / fly - 450.0 * fly)
				b.floor_y = floor_y
				get_parent().add_child(b)
				AudioManager.play_sfx("human_throw")
		S.THROW:
			if _t <= 0.0:
				_go(S.WALK, 0.7, "walk")
		S.SWEEP_WARN:
			facing = signf(dx) if absf(dx) > 12.0 else facing
			if int(_t * 16.0) % 2 == 0:
				sprite.modulate = Color(1.7, 1.2, 2.2)
			if _t <= 0.0:
				_go(S.SWEEP, 0.5, "sweep")
				AudioManager.play_sfx("bear_push")
		S.SWEEP:
			if not _hit and _t < 0.42:
				_hit = hit_box(Vector2(facing * 52.0, 44.0), Vector2(120, 26), 1)
			if _t <= 0.0:
				_go(S.WALK, 0.7, "walk")

func _quake(p: Player) -> void:
	AudioManager.play_sfx("bear_smash")
	AudioManager.play_sfx("wall_break")
	p.trigger_screen_shake(10.0, 0.4)
	var at := Vector2(global_position.x + facing * 58.0, floor_y)
	ParticleBurst.spawn_at(get_parent(), at, 30, Color("9c98ab"), Color("b45cff"), 60.0, 240.0, 0.8, 4, 400.0, Vector2.UP, 120.0)
	for side: float in [-1.0, 1.0]:
		var w := Wave.new()
		w.dir = side
		w.position = at + Vector2(side * 30.0, 0)
		w.stop_at = arena_left if side < 0.0 else arena_right
		get_parent().add_child(w)
	if _fast:
		for i in 3:
			var r := ChaseLevel.FallingRock.new()
			r.ground = floor_y
			r.position = Vector2(clampf(p.global_position.x + (i - 1) * 110.0, arena_left + 30.0, arena_right - 30.0), floor_y - 260.0 - i * 30.0)
			r._st = 1
			r._t = 0.35 + i * 0.12
			get_parent().add_child(r)
			r.add_to_group("golem_rocks")

func _on_hurt(_amount: int) -> void:
	if not _fast and current_health < max_health * 0.5:
		_fast = true
		AudioManager.play_sfx("yeti_roar")

func fall_apart() -> void:
	state = S.DEAD
	for i in 5:
		sprite.position.x = 4.0 if i % 2 else -4.0
		AudioManager.play_sfx("wall_break")
		ParticleBurst.spawn_at(get_parent(), global_position + Vector2(randf_range(-40, 40), randf_range(-50, 40)), 26, Color("6a6678"), Color("b45cff"), 60.0, 260.0, 1.0, 5, 420.0)
		await get_tree().create_timer(0.16).timeout
	ShockRing.spawn(get_parent(), global_position, Color("b45cff"), 170.0, 0.6, 5.0)
	queue_free()


class Wave extends Node2D:
	var dir := 1.0
	var stop_at := 0.0
	var _t := 0.0

	func _physics_process(delta: float) -> void:
		_t += delta
		position.x += dir * 270.0 * delta
		queue_redraw()
		var p := get_tree().get_first_node_in_group("player") as Player
		if p and not p.is_dashing and absf(p.global_position.x - position.x) < 20.0 and p.global_position.y + p.current_form.collider_size.y * 0.5 > position.y - 20.0:
			p.take_enemy_hit(1, position, "Stone wave", null)
		if (position.x - stop_at) * dir > 0.0 or _t > 2.2:
			queue_free()

	func _draw() -> void:
		for i in 5:
			var h := roundf((26.0 - i * 4.5) * (0.8 + 0.2 * sin(_t * 30.0 + i)))
			var x := -dir * i * 8.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - 7, 0), Vector2(x + dir * 3.0, -h), Vector2(x + 7, 0)]), Color("2b2836"))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 5, 0), Vector2(x + dir * 3.0, -h + 3), Vector2(x + 5, 0)]), Color("9c98ab") if i % 2 == 0 else Color("b45cff"))


class Boulder extends Node2D:
	var speed := Vector2.ZERO
	var floor_y := 300.0
	var _s: Sprite2D

	func _ready() -> void:
		_s = Sprite2D.new()
		_s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/golem_rock.png")
		_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_s)
		add_to_group("golem_rocks")

	func _physics_process(delta: float) -> void:
		speed.y += 900.0 * delta
		position += speed * delta
		_s.rotation += delta * 6.0 * signf(speed.x)
		var p := get_tree().get_first_node_in_group("player") as Player
		var hit := false
		if p and not p.is_dashing:
			var d := (p.global_position - position).abs()
			if d.x < 26.0 and d.y < 32.0:
				p.take_enemy_hit(1, position, "Boulder", null)
				hit = true
		if hit or position.y > floor_y - 12.0:
			AudioManager.play_sfx("wall_break")
			ParticleBurst.spawn_at(get_parent(), position, 24, Color("6a6678"), Color("9c98ab"), 60.0, 220.0, 0.7, 4, 400.0)
			queue_free()
