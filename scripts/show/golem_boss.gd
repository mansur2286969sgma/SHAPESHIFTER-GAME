class_name GolemBoss
extends StoryBoss

## The stone golem. Three short parts, each is beaten in its own way:
##   1 it strikes the floor and its fists get stuck: the light in its chest is open
##   2 it curls up and rolls: jump over, it crashes into the wall and lies open
##   3 the light has gone up into its head: jump on it from above
## Everything else bounces off the stone.

signal part_changed(part: int)

enum S { SLEEP, RISE, WALK, RAISE, SLAM, STUCK, LIFT, THROW, CURL, ROLL, DAZED, HURT, DEAD }

const SIZE := Vector2(86, 118)
const PARTS := [30, 20, 10, 0]     # health at the start of each part
var state: S = S.SLEEP
var part := 1
var _hit := false
var _threw := false
var _ball: Sprite2D
var _glow := 0.0
var _mark: Node2D

func _ready() -> void:
	boss_name = "Stone Golem"
	max_health = PARTS[0]
	current_health = max_health
	setup_body("res://assets/sprites/enemies/golem", Vector2i(176, 150), {"idle": {"frames": 4, "fps": 4.0, "loop": true}, "walk": {"frames": 8, "fps": 8.0, "loop": true}, "raise": {"frames": 3, "fps": 6.0, "loop": false}, "slam": {"frames": 1, "fps": 1.0, "loop": false},
		"stuck": {"frames": 4, "fps": 8.0, "loop": true}, "lift": {"frames": 3, "fps": 5.0, "loop": false}, "throw": {"frames": 1, "fps": 1.0, "loop": false}, "sweep": {"frames": 4, "fps": 12.0, "loop": false}, "rise": {"frames": 8, "fps": 6.0, "loop": false}}, SIZE)
	max_health = PARTS[0]              # the same for every difficulty
	current_health = max_health
	z_index = -1
	collision_mask = 0
	shielded = true
	_ball = Sprite2D.new()
	_ball.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/golem_ball.png")
	_ball.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ball.position.y = SIZE.y * 0.5 - 46.0
	_ball.visible = false
	add_child(_ball)
	_mark = Node2D.new()
	_mark.z_index = 3
	_mark.draw.connect(_draw_mark)
	add_child(_mark)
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
	_t = t
	_hit = false
	shielded = not (s == S.STUCK and part == 1 or s == S.DAZED)
	_ball.visible = s in [S.CURL, S.ROLL]
	sprite.visible = not _ball.visible
	play(anim)

func take_damage(amount: int, source: String) -> void:
	if part == 3 and source != "stomp":
		shielded = true
	var floor_hp: int = PARTS[part]
	if not shielded:
		amount = mini(amount, current_health - floor_hp)
	super.take_damage(amount, source)
	if not shielded and not is_dead and current_health <= floor_hp:
		part += 1
		shielded = true
		AudioManager.play_sfx("yeti_roar")
		ShockRing.spawn(get_parent(), global_position, Color("b45cff"), 130.0, 0.5, 4.0)
		ParticleBurst.spawn_at(get_parent(), global_position, 40, Color("6a6678"), Color("b45cff"), 60.0, 260.0, 0.9, 4, 400.0)
		_go(S.HURT, 1.2, "idle")
		part_changed.emit(part)

func _physics_process(delta: float) -> void:
	_glow += delta
	_mark.queue_redraw()
	if state == S.SLEEP or state == S.DEAD:
		return
	_update_look(delta)
	_t -= delta
	var p := hero()
	if p == null:
		return
	var dx := p.global_position.x - global_position.x
	sprite.modulate = Color(3, 3, 3) if _flash > 0.0 else Color.WHITE
	if part == 3 and state != S.HURT:
		_stomp(p, dx)
	match state:
		S.RISE:
			if _t <= 0.0:
				show_bar()
				_go(S.WALK, 0.8, "walk")
		S.HURT:
			sprite.position.x = randf_range(-2, 2)
			if _t <= 0.0:
				sprite.position.x = 0.0
				_go(S.WALK, 0.5, "walk")
		S.WALK:
			facing = signf(dx) if absf(dx) > 12.0 else facing
			position.x = clampf(position.x + facing * (70.0 if part < 3 else 45.0) * delta, arena_left + 60.0, arena_right - 60.0)
			if _t <= 0.0:
				if part == 2:
					_go(S.CURL, 0.75, "idle")
					AudioManager.play_sfx("bear_push")
				elif absf(dx) > 230.0 and not _threw:
					_threw = true
					_go(S.LIFT, 0.75, "lift")
				else:
					_threw = false
					_go(S.RAISE, 0.75, "raise")
		S.RAISE:
			facing = signf(dx) if _t > 0.3 and absf(dx) > 12.0 else facing
			if _t <= 0.0:
				_go(S.SLAM, 0.2, "slam")
				hit_box(Vector2(facing * 58.0, 30.0), Vector2(84, 70), 1)
				_quake(p)
		S.SLAM:
			if _t <= 0.0:
				_go(S.STUCK, 3.0 if part == 1 else 1.8, "stuck" if part == 1 else "slam")
		S.STUCK:
			if _t <= 0.0:
				_go(S.WALK, 0.9, "walk")
		S.LIFT:
			facing = signf(dx) if absf(dx) > 12.0 else facing
			if _t <= 0.0:
				_go(S.THROW, 0.4, "throw")
				var b := Boulder.new()
				b.position = global_position + Vector2(facing * 50.0, -30.0)
				var fly := 0.85
				b.speed = Vector2((dx - facing * 50.0) / fly, (p.global_position.y - b.position.y) / fly - 450.0 * fly)
				b.floor_y = floor_y
				get_parent().add_child(b)
				AudioManager.play_sfx("human_throw")
		S.THROW:
			if _t <= 0.0:
				_go(S.WALK, 0.6, "walk")
		S.CURL:
			facing = signf(dx) if absf(dx) > 12.0 else facing
			_ball.position.x = randf_range(-3, 3)
			if _t <= 0.0:
				_go(S.ROLL, 6.0, "idle")
		S.ROLL:
			position.x += facing * 300.0 * delta
			_ball.position.x = 0.0
			_ball.rotation += facing * 300.0 / 44.0 * delta
			if Engine.get_physics_frames() % 5 == 0:
				ParticleBurst.spawn_at(get_parent(), Vector2(position.x - facing * 30.0, floor_y), 4, Color("9c98ab"), Color("6a6678"), 30.0, 110.0, 0.4, 3, 200.0)
			if not _hit:
				_hit = hit_box(Vector2(0, SIZE.y * 0.5 - 38.0), Vector2(56, 56), 1)
			if (facing > 0.0 and position.x > arena_right - 50.0) or (facing < 0.0 and position.x < arena_left + 50.0):
				position.x = clampf(position.x, arena_left + 60.0, arena_right - 60.0)
				AudioManager.play_sfx("wall_break")
				AudioManager.play_sfx("bear_smash")
				p.trigger_screen_shake(10.0, 0.5)
				ParticleBurst.spawn_at(get_parent(), position + Vector2(facing * 40.0, 0), 40, Color("9c98ab"), Color("b45cff"), 60.0, 260.0, 0.9, 4, 400.0)
				facing = -facing
				_go(S.DAZED, 3.4, "stuck")
		S.DAZED:
			if _t <= 0.0:
				_go(S.WALK, 0.8, "walk")

func _crown() -> Vector2:
	var low := 14.0 if state in [S.SLAM, S.STUCK] else 0.0
	return Vector2(facing * (19.0 + low * 1.3), -SIZE.y * 0.5 + 12.0 + low * 1.3)

func _stomp(p: Player, _dx: float) -> void:
	var at := global_position + _crown()
	var foot: float = p.global_position.y + p.current_form.collider_size.y * 0.5
	if p.velocity.y > 20.0 and absf(p.global_position.x - at.x) < 46.0 and absf(foot - at.y) < 20.0:
		shielded = false
		take_damage(5, "stomp")
		p.launch(Vector2(-facing * 230.0, -430.0))
		p.trigger_hitstop(0.09)
		p.trigger_screen_shake(7.0, 0.25)
		if not is_dead:
			_go(S.HURT, 1.1, "idle")

func _draw_mark() -> void:
	if part != 3 or state in [S.DEAD, S.SLEEP]:
		return
	var c := _crown() + Vector2(0, -14.0)
	var r := 9.0 + sin(_glow * 6.0) * 1.5
	_mark.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.5), c + Vector2(r, 0), c + Vector2(0, r * 1.2), c + Vector2(-r, 0)]), Color("b45cff"))
	_mark.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.7), c + Vector2(r * 0.45, 0), c + Vector2(0, r * 0.6), c + Vector2(-r * 0.45, 0)]), Color("f2d6ff"))
	var y := -34.0 + absf(sin(_glow * 5.0)) * 8.0       # from above!
	_mark.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, y - 8), c + Vector2(8, y - 8), c + Vector2(0, y + 2)]), Color("ffd873"))

func _quake(p: Player) -> void:
	AudioManager.play_sfx("bear_smash")
	AudioManager.play_sfx("wall_break")
	p.trigger_screen_shake(9.0, 0.4)
	var at := Vector2(global_position.x + facing * 58.0, floor_y)
	ParticleBurst.spawn_at(get_parent(), at, 30, Color("9c98ab"), Color("b45cff"), 60.0, 240.0, 0.8, 4, 400.0, Vector2.UP, 120.0)
	for side: float in [-1.0, 1.0]:
		var w := Wave.new()
		w.dir = side
		w.position = at + Vector2(side * 30.0, 0)
		w.stop_at = arena_left if side < 0.0 else arena_right
		get_parent().add_child(w)

func fall_apart() -> void:
	state = S.DEAD
	_ball.visible = false
	sprite.visible = true
	_mark.queue_redraw()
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
		position.x += dir * 220.0 * delta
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
