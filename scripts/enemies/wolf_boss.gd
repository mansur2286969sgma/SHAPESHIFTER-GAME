class_name WolfBoss
extends StoryBoss

## The she-wolf in her den. She isn't hunting, she guards.
##   crouches and glows -> a leap at the hero; she may push off a wall and leap back
##   opens her jaws     -> a quick bite in front (can be blocked, then she staggers)
##   runs off to the far wall -> comes back low and fast: jump over her
##   howls (at 2/3 and 1/3 of her strength) -> two wolves come

enum S { INTRO, WALK, CROUCH, LEAP, WINDUP, BITE, BACK, RUSH, HOWL, REST, STUN }

signal howled()

const SIZE := Vector2(74, 48)
var _s: S = S.INTRO
var _hit := false
var _last := -1
var _bounce := false
var _howls := 0
var _bites := 0

func _ready() -> void:
	boss_name = "She-Wolf"
	max_health = 64
	current_health = mini(current_health, 64) if current_health != 40 else 64
	setup_body("res://assets/sprites/enemies/she_wolf", Vector2i(140, 92), {
		"idle": {"frames": 6, "fps": 6.0, "loop": true}, "run": {"frames": 8, "fps": 14.0, "loop": true}, "windup": {"frames": 3, "fps": 7.0, "loop": true},
		"leap": {"frames": 2, "fps": 6.0, "loop": false}, "bite": {"frames": 4, "fps": 15.0, "loop": false}, "howl": {"frames": 4, "fps": 6.0, "loop": true},
		"hurt": {"frames": 2, "fps": 5.0, "loop": true}, "lie": {"frames": 6, "fps": 4.0, "loop": true}}, SIZE)
	play("howl")
	_t = 1.2

func _enter(s: S, t: float, anim: String) -> void:
	_s = s
	_t = t / _speed
	_hit = false
	sprite.speed_scale = 1.0
	play(anim)

func _angry() -> bool:
	return current_health < max_health / 2

func _physics_process(delta: float) -> void:
	_t -= delta
	velocity.y += GRAVITY * delta
	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		move_and_slide()
		sprite.modulate = Color.WHITE
		return
	var p := hero()
	var dx := p.global_position.x - global_position.x if p else 0.0
	var want := 0.0
	sprite.modulate = Color.WHITE
	match _s:
		S.INTRO, S.REST, S.STUN:
			if _t <= 0.0:
				_enter(S.WALK, randf_range(0.35, 0.8), "run")
		S.WALK:
			facing = signf(dx) if dx != 0.0 else facing
			want = facing * 110.0
			sprite.speed_scale = 0.7
			if current_health <= max_health * (2 - _howls) / 3 and _howls < 2:
				_howls += 1
				_enter(S.HOWL, 1.2, "howl")
				AudioManager.play_sfx("yeti_roar")
			elif absf(dx) < 74.0 and _bites < 2:
				_bites += 1
				_enter(S.WINDUP, 0.42 if _angry() else 0.52, "windup")
			elif _t <= 0.0 or _bites >= 2:
				_bites = 0
				_choose()
		S.WINDUP:
			_glow()
			if _t <= 0.0:
				_enter(S.BITE, 0.34, "bite")
				AudioManager.play_sfx("human_throw")
		S.BITE:
			want = facing * 170.0
			if _t < 0.26 and _t > 0.06 and not _hit:
				_hit = hit_box(Vector2(facing * 46.0, -4.0), Vector2(40.0, 40.0), 1)
			if _t <= 0.0:
				_enter(S.REST, 0.6 if _angry() else 0.85, "idle")
		S.CROUCH:
			_glow()
			facing = signf(dx) if dx != 0.0 else facing
			if _t <= 0.0:
				_leap(clampf(dx * 1.35, -400.0, 400.0), -430.0)
				_bounce = _angry()
		S.LEAP:
			want = velocity.x
			if not _hit:
				_hit = hit_box(Vector2(facing * 14.0, 4.0), Vector2(64.0, 38.0), 1)
			if _bounce and is_on_wall():
				_bounce = false
				facing = -facing
				_leap(facing * 380.0, -360.0)
				ParticleBurst.spawn_at(get_parent(), global_position - Vector2(facing * 36.0, 0), 10, Color(0.6, 0.58, 0.7), Color.WHITE, 40.0, 130.0, 0.4, 3, 300.0)
			elif _t < 2.8 and is_on_floor():
				AudioManager.play_sfx("stomp")
				if p:
					p.trigger_screen_shake(4.0, 0.2)
				ParticleBurst.spawn_at(get_parent(), global_position + Vector2(0, SIZE.y * 0.5), 12, Color(0.6, 0.58, 0.7), Color.WHITE, 50.0, 150.0, 0.4, 3, 320.0, Vector2.UP, 90.0)
				_enter(S.REST, 0.65 if _angry() else 0.9, "idle")
		S.BACK:            # runs to the far wall: the sign of a rush
			want = facing * 300.0
			if is_on_wall() or (facing > 0.0 and global_position.x > arena_right - 46.0) or (facing < 0.0 and global_position.x < arena_left + 46.0) or _t <= 0.0:
				facing = -facing
				_enter(S.RUSH, 0.45, "windup")
		S.RUSH:
			if _t > 0.0:
				_glow()
			else:
				if sprite.animation != &"run":
					play("run")
					sprite.speed_scale = 1.9
					AudioManager.play_sfx("bear_push")
				want = facing * 430.0
				if not _hit:
					_hit = hit_box(Vector2(facing * 12.0, 8.0), Vector2(70.0, 28.0), 1)
				if _t < -0.15 and is_on_wall() or (facing > 0.0 and global_position.x > arena_right - 42.0) or (facing < 0.0 and global_position.x < arena_left + 42.0):
					_enter(S.STUN, 1.3, "hurt")
					AudioManager.play_sfx("stomp")
					if p:
						p.trigger_screen_shake(6.0, 0.25)
		S.HOWL:
			if _t <= 0.0:
				howled.emit()
				_enter(S.REST, 0.5, "idle")
	velocity.x = want if _s in [S.WALK, S.BITE, S.LEAP, S.BACK, S.RUSH] else move_toward(velocity.x, 0.0, 1300.0 * delta)
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left + 38.0, arena_right - 38.0)
	_update_look(delta)

func _leap(vx: float, vy: float) -> void:
	_enter(S.LEAP, 3.0, "leap")
	velocity = Vector2(vx, vy)
	AudioManager.play_sfx("jump")

func _glow() -> void:
	sprite.modulate = Color.WHITE.lerp(Color(2.0, 1.5, 0.8), 0.4 + 0.4 * sin(_t * 28.0))

func _choose() -> void:
	var k := randi() % 3
	if k == _last:
		k = (k + 1) % 3
	_last = k
	if k == 2:
		facing = 1.0 if global_position.x > (arena_left + arena_right) * 0.5 else -1.0
		_enter(S.BACK, 1.2, "run")
	else:
		_enter(S.CROUCH, 0.5 if _angry() else 0.6, "windup")

func on_blocked() -> void:
	if _s == S.BITE:
		_enter(S.STUN, 1.0, "hurt")
