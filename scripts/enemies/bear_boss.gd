class_name BearBoss
extends StoryBoss

## The great bear (a man in truth). Three moves, each with a clear sign:
##   rears up  -> claw smash in front (block or step back)
##   scrapes the ground -> charge across the arena; if it misses it hits the wall and is stunned
##   crouches and jumps -> lands with a shockwave (jump over it)

enum S { INTRO, WALK, WINDUP, SMASH, SCRAPE, CHARGE, CROUCH, LEAP, REST, STUN }

var _s: S = S.INTRO
var _hit := false
var _last := -1

func _ready() -> void:
	boss_name = "Great Bear"
	max_health = 48
	current_health = 48
	setup_body("res://assets/sprites/enemies/great_bear", Vector2i(84, 78), {
		"idle": {"frames": 4, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 11.0, "loop": true},
		"windup": {"frames": 3, "fps": 6.0, "loop": false}, "smash": {"frames": 5, "fps": 14.0, "loop": false},
		"roar": {"frames": 4, "fps": 10.0, "loop": true}, "hurt": {"frames": 2, "fps": 5.0, "loop": true}}, Vector2(52, 44))
	play("roar")
	_t = 1.4

func _enter(s: S, t: float, anim: String) -> void:
	_s = s
	_t = t / _speed
	_hit = false
	play(anim)

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_t -= delta
	velocity.y += GRAVITY * delta
	var p := hero()
	var dx := p.global_position.x - global_position.x if p else 0.0
	var want := 0.0
	sprite.modulate = Color.WHITE
	var angry := current_health < max_health / 2
	match _s:
		S.INTRO, S.REST:
			if _t <= 0.0:
				_enter(S.WALK, randf_range(0.5, 1.2), "run")
		S.WALK:
			facing = signf(dx) if dx != 0.0 else facing
			want = facing * (95.0 if angry else 75.0)
			if absf(dx) < 62.0:
				_enter(S.WINDUP, 0.5 if angry else 0.62, "windup")
			elif _t <= 0.0:
				_choose()
		S.WINDUP:
			_glow()
			if _t <= 0.0:
				_enter(S.SMASH, 0.36, "smash")
				AudioManager.play_sfx("bear_smash")
		S.SMASH:
			want = facing * 120.0
			if _t < 0.24 and not _hit:
				SlashFX.spawn(get_parent(), global_position + Vector2(facing * 26.0, 0), facing, 38.0, Color(1.0, 0.75, 0.45), "heavy", 0.2) if _t > 0.2 else null
				_hit = hit_box(Vector2(facing * 38.0, 0.0), Vector2(46.0, 50.0), 1)
			if _t <= 0.0:
				_enter(S.REST, 0.7 if angry else 1.0, "idle")
		S.SCRAPE:
			_glow()
			sprite.position.x = sin(_t * 40.0) * 1.5
			if _t <= 0.0:
				sprite.position.x = 0.0
				_enter(S.CHARGE, 3.0, "run")
				sprite.speed_scale = 1.9
				AudioManager.play_sfx("yeti_roar")
		S.CHARGE:
			want = facing * (380.0 if angry else 320.0)
			if not _hit:
				_hit = hit_box(Vector2(facing * 14.0, 0.0), Vector2(56.0, 40.0), 1)
			if (facing > 0.0 and global_position.x > arena_right - 34.0) or (facing < 0.0 and global_position.x < arena_left + 34.0) or is_on_wall():
				sprite.speed_scale = 1.0
				_enter(S.STUN, 1.8, "hurt")
				want = 0.0
				if p:
					p.trigger_screen_shake(7.0, 0.3)
				AudioManager.play_sfx("stomp")
				ParticleBurst.spawn_at(get_parent(), global_position + Vector2(facing * 26.0, 0), 14, Color(0.7, 0.6, 0.5), Color.WHITE, 50.0, 160.0, 0.4, 3, 300.0)
		S.CROUCH:
			_glow()
			if _t <= 0.0:
				_enter(S.LEAP, 3.0, "windup")
				velocity = Vector2(clampf(dx * 1.1, -330.0, 330.0), -520.0)
		S.LEAP:
			want = velocity.x
			if _t < 2.8 and is_on_floor():
				_land(p)
		S.STUN:
			if _t <= 0.0:
				_enter(S.REST, 0.3, "idle")
	velocity.x = want if _s in [S.WALK, S.SMASH, S.CHARGE, S.LEAP] else move_toward(velocity.x, 0.0, 1100.0 * delta)
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left + 28.0, arena_right - 28.0)
	_update_look(delta)

func _glow() -> void:
	sprite.modulate = Color.WHITE.lerp(Color(2.0, 1.4, 0.8), 0.4 + 0.4 * sin(_t * 28.0))

func _choose() -> void:
	var k := randi() % 2
	if k == _last:
		k = 1 - k
	_last = k
	if k == 0:
		_enter(S.SCRAPE, 0.7, "idle")
		AudioManager.play_sfx("bear_push")
	else:
		_enter(S.CROUCH, 0.5, "idle")

func _land(p: Player) -> void:
	_enter(S.REST, 0.9, "idle")
	AudioManager.play_sfx("bear_smash")
	var feet := global_position + Vector2(0, enemy_size.y * 0.5)
	ShockRing.spawn(get_parent(), feet, Color(1.0, 0.8, 0.5), 60.0, 0.35, 3.0)
	ParticleBurst.spawn_at(get_parent(), feet, 18, Color(0.7, 0.6, 0.5), Color.WHITE, 60.0, 190.0, 0.45, 3, 320.0, Vector2.UP, 90.0)
	if p:
		p.trigger_screen_shake(6.0, 0.25)
		if p.is_on_floor() and absf(p.global_position.x - global_position.x) < 92.0:
			p.take_enemy_hit(1, global_position, boss_name, self)

func on_blocked() -> void:
	if _s == S.CHARGE:
		return
	_enter(S.STUN, 1.0, "hurt")
