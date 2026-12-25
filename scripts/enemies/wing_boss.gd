class_name WingBoss
extends StoryBoss

## Black wings. On the ground he slashes, from the air he dives and throws feathers.
## In the second part he also makes the fight change places:
##   GUST  he stands and the wind presses every flyer down: fight him as a man (or the Bear)
##   HIGH  he hangs far above the floor: only the eagle gets there

enum S { WAIT, HOVER, WARN, DIVE, STUCK, WALK, WINDUP, SLASH, REST, FEATHERS, GUST, HIGH }

var state: S = S.WAIT
var second := false
var gusting := false
var high_y := -110.0
var _to := Vector2.ZERO
var _dir := Vector2.ZERO
var _hit := false
var _shots := 0
var _shot_t := 0.0
var _turns := 0
var _wind := 0.0

func _ready() -> void:
	boss_name = "Black-Winged"
	max_health = 72
	current_health = 72
	setup_body("res://assets/sprites/enemies/birdman_black", Vector2i(152, 104), SkyGuest.FLY, Vector2(26, 46))
	play("idle")

func begin() -> void:
	show_bar()
	_enter(S.HOVER, 1.2, "fly")

func _enter(s: S, t: float, anim: String) -> void:
	state = s
	_t = t / _speed
	_hit = false
	if sprite.animation != anim or anim in ["attack", "windup", "hurt"]:
		play(anim)

func stop() -> void:
	set_gust(false)
	state = S.WAIT
	velocity = Vector2.ZERO

func set_gust(on: bool) -> void:
	if on == gusting:
		return
	gusting = on
	var p := hero()
	if p:
		p.set_in_no_fly_zone(on)

func _exit_tree() -> void:
	if gusting:
		set_gust(false)

func _physics_process(delta: float) -> void:
	if is_dead or state == S.WAIT:
		_update_look(delta)
		return
	_t -= delta
	var p := hero()
	if p == null:
		return
	var to := p.global_position - global_position
	var ground := floor_y - enemy_size.y * 0.5
	sprite.modulate = Color.WHITE
	match state:
		S.HOVER:
			facing = signf(to.x) if to.x != 0.0 else facing
			var want := Vector2(clampf(p.global_position.x - facing * 110.0, arena_left + 30.0, arena_right - 30.0), floor_y - 122.0 + sin(Time.get_ticks_msec() * 0.004) * 8.0)
			velocity = velocity.move_toward((want - global_position).limit_length(1.0) * 190.0, 700.0 * delta)
			if _t <= 0.0:
				_choose()
		S.WARN:
			velocity = Vector2(0, -40)
			facing = signf(to.x) if to.x != 0.0 else facing
			_dir = to.normalized()
			if int(_t * 16.0) % 2 == 0:
				sprite.modulate = Color(2.4, 1.2, 1.1)
			if _t <= 0.0:
				_enter(S.DIVE, 0.75, "dive")
				AudioManager.play_sfx("bird_dive")
		S.DIVE:
			velocity = _dir * (470.0 if second else 410.0)
			if not _hit:
				_hit = hit_box(Vector2(facing * 14.0, 0), Vector2(40, 40), 1)
			if global_position.y >= ground - 2.0 and velocity.y > 60.0:
				# he drives himself into the floor and is stuck for a moment
				global_position.y = ground
				velocity = Vector2.ZERO
				AudioManager.play_sfx("wall_break")
				hero().trigger_screen_shake(5.0, 0.2)
				ParticleBurst.spawn_at(get_parent(), global_position + Vector2(0, 22), 14, Color("e4dfd0"), Color("a8a090"), 40.0, 150.0, 0.5, 3, 260.0)
				_enter(S.STUCK, 1.5 if not second else 1.15, "hurt")
			elif _t <= 0.0:
				_enter(S.HOVER, 0.8, "fly")
		S.STUCK:
			velocity = Vector2.ZERO
			if _t <= 0.0:
				_enter(S.WALK, 1.6, "run")
		S.WALK:
			facing = signf(to.x) if to.x != 0.0 else facing
			velocity = Vector2(facing * 135.0, (ground - global_position.y) * 8.0)
			if absf(to.x) < 46.0 and absf(to.y) < 60.0:
				_enter(S.WINDUP, 0.42, "windup")
			elif _t <= 0.0:
				_enter(S.GUST if gusting else S.HOVER, 1.0, "cast" if gusting else "fly")
		S.WINDUP:
			velocity = Vector2.ZERO
			if int(_t * 16.0) % 2 == 0:
				sprite.modulate = Color(2.4, 1.2, 1.1)
			if _t <= 0.0:
				_enter(S.SLASH, 0.3, "attack")
				AudioManager.play_sfx("tiger_cut")
				SlashFX.spawn(get_parent(), global_position + Vector2(facing * 24.0, 0), facing, 34.0, Color(0.6, 0.5, 0.8), "heavy", 0.2)
		S.SLASH:
			velocity.x = facing * 150.0
			if not _hit:
				_hit = hit_box(Vector2(facing * 32.0, 0), Vector2(44, 46), 1)
			if _t <= 0.0:
				_enter(S.REST, 0.7 if second else 0.95, "idle")
		S.REST:
			velocity = Vector2.ZERO
			if _t <= 0.0:
				_enter(S.WALK if gusting or randf() < 0.4 else S.HOVER, 1.4, "run" if gusting else "fly")
		S.FEATHERS:
			facing = signf(to.x) if to.x != 0.0 else facing
			velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
			_shoot(delta, to, 0.42)
			if _shots <= 0:
				_enter(S.HOVER, 1.1, "fly")
		S.GUST:
			velocity = Vector2(0, (ground - global_position.y) * 8.0)
			if _t <= 0.0:
				_enter(S.WALK, 1.6, "run")
		S.HIGH:
			facing = signf(to.x) if to.x != 0.0 else facing
			var want := Vector2(clampf(p.global_position.x + sin(_t * 1.1) * 120.0, arena_left + 60.0, arena_right - 60.0), high_y + sin(_t * 2.0) * 12.0)
			velocity = velocity.move_toward((want - global_position).limit_length(1.0) * 170.0, 700.0 * delta)
			_shoot(delta, to, 0.8)
			if _t <= 0.0:
				_enter(S.WARN, 0.6, "windup")
	if gusting:
		_wind -= delta
		if _wind <= 0.0:
			set_gust(false)
			_enter(S.HOVER, 0.9, "fly")
		else:
			_blow()
	velocity *= 1.0
	position += velocity * delta
	position.x = clampf(position.x, arena_left + 14.0, arena_right - 14.0)
	position.y = minf(position.y, ground)
	_update_look(delta)

func _choose() -> void:
	_turns += 1
	if second and _turns % 4 == 0:
		_enter(S.HIGH, 6.5, "fly")
		AudioManager.play_sfx("shadow_shift")
		return
	if second and _turns % 4 == 2:
		_wind = 6.5
		set_gust(true)
		_enter(S.GUST, 1.0, "cast")
		AudioManager.play_sfx("yeti_roar")
		return
	if randf() < 0.4:
		_shots = 4 if second else 3
		_shot_t = 0.35
		_enter(S.FEATHERS, 9.0, "cast")
	else:
		_enter(S.WARN, 0.6 if not second else 0.48, "windup")

func _shoot(delta: float, to: Vector2, pause: float) -> void:
	_shot_t -= delta
	if _shot_t > 0.0:
		return
	_shot_t = pause
	_shots -= 1
	AudioManager.play_sfx_pitch("human_throw", 1.3, -3.0)
	for a in ([-0.2, 0.0, 0.2] if second and state == S.FEATHERS else [0.0]):
		var f := Feather.new()
		f.position = global_position + Vector2(facing * 14.0, -6.0)
		f.speed = to.normalized().rotated(a) * 260.0
		get_parent().add_child(f)

## Lines of wind, and a steady push down on whoever flies
func _blow() -> void:
	if Engine.get_physics_frames() % 4 == 0:
		ParticleBurst.spawn_at(get_parent(), Vector2(randf_range(arena_left, arena_right), floor_y - randf_range(30, 260)), 1, Color(1, 1, 1, 0.8), Color(0.8, 0.9, 1.0, 0.6), 120.0, 260.0, 0.5, 2, 500.0, Vector2.DOWN, 20.0)


class Feather extends Node2D:
	var speed := Vector2.ZERO
	var _life := 2.4

	func _ready() -> void:
		var s := CampProps.picture("feather_black", Vector2.ZERO, 5)
		add_child(s)
		rotation = speed.angle()

	func _physics_process(delta: float) -> void:
		position += speed * delta
		_life -= delta
		var p := get_tree().get_first_node_in_group("player") as Player
		if p and absf(p.global_position.x - global_position.x) < p.current_form.collider_size.x * 0.5 + 6.0 and absf(p.global_position.y - global_position.y) < p.current_form.collider_size.y * 0.5 + 4.0:
			p.take_enemy_hit(1, global_position, "Feather", self)
			queue_free()
		elif _life <= 0.0:
			queue_free()
