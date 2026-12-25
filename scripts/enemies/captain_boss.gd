class_name CaptainBoss
extends StoryBoss

## The commander of the bandits, a duel one on one.
##   sword up in front: light blows bounce off, a heavy one or a strike from behind breaks it
##   jumping on his head works twice, then he answers with a cut upward
##   two quick cuts (block them), a long lunge across the arena (jump over it), a leap with a blow down

enum S { WALK, GUARD, WINDUP, CUT, READY, LUNGE, CROUCH, LEAP, REST, STUN, RISE }

var _s: S = S.WALK
var _hit := false
var _cuts := 0
var _patience := 0.0
var _last := -1
var _heads := 0
var _head_t := 0.0

## The same school of fighting serves others too (see ChiefBoss)
var folder := "captain"
var title := "Commander"
var strength := 64

func _landed() -> void: pass
func _lunged() -> void: pass

func _ready() -> void:
	boss_name = title
	max_health = strength
	current_health = strength
	setup_body("res://assets/sprites/enemies/" + folder, Vector2i(64, 48), {
		"idle": {"frames": 4, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 12.0, "loop": true},
		"windup": {"frames": 3, "fps": 9.0, "loop": false}, "attack": {"frames": 4, "fps": 15.0, "loop": false},
		"block": {"frames": 2, "fps": 4.0, "loop": true}, "kneel": {"frames": 4, "fps": 4.0, "loop": true},
		"hurt": {"frames": 3, "fps": 8.0, "loop": false}}, Vector2(24, 44))
	_enter(S.WALK, 0.8, "run")

func _enter(s: S, t: float, anim: String) -> void:
	_s = s
	_t = t / _speed
	_hit = false
	play(anim)

func _angry() -> bool:
	return current_health < max_health / 2

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		velocity.y += GRAVITY * delta
		move_and_slide()
		return
	_t -= delta
	_head_t -= delta
	if _head_t <= 0.0:
		_heads = 0
	velocity.y += GRAVITY * delta
	var p := hero()
	var dx := p.global_position.x - global_position.x if p else 0.0
	var want := 0.0
	sprite.modulate = Color.WHITE
	match _s:
		S.WALK:
			facing = signf(dx) if dx != 0.0 else facing
			want = facing * (115.0 if _angry() else 92.0)
			if absf(dx) < 52.0:
				_enter(S.GUARD, randf_range(0.5, 1.1), "block")
			elif _t <= 0.0:
				_far_move()
		S.GUARD:
			facing = signf(dx) if dx != 0.0 else facing
			if absf(dx) > 95.0:
				_enter(S.WALK, 0.5, "run")
			elif _t <= 0.0:
				_cuts = 3 if _angry() else 2
				_enter(S.WINDUP, 0.42, "windup")
		S.WINDUP:
			_glow()
			if _t <= 0.0:
				_cuts -= 1
				_enter(S.CUT, 0.26, "attack")
				AudioManager.play_sfx("tiger_cut", 0.1)
				SlashFX.spawn(get_parent(), global_position + Vector2(facing * 10.0, -4.0), facing, 34.0, Color(1.0, 0.85, 0.7), "arc" if _cuts % 2 else "upper", 0.18)
		S.CUT:
			want = facing * 150.0
			if not _hit and _t > 0.06:
				_hit = hit_box(Vector2(facing * 26.0, 0), Vector2(36, 44), 1)
			if _t <= 0.0:
				if _cuts > 0:
					facing = signf(dx) if dx != 0.0 else facing
					_enter(S.WINDUP, 0.2, "windup")
				else:
					_enter(S.REST, 0.75 if _angry() else 1.05, "idle")
		S.READY:
			_glow()
			if _t <= 0.0:
				_enter(S.LUNGE, 0.62, "attack")
				AudioManager.play_sfx("fox_dash")
				_lunged()
		S.LUNGE:
			want = facing * 470.0
			if not _hit:
				_hit = hit_box(Vector2(facing * 20.0, 4), Vector2(44, 30), 1)
			if _t <= 0.0 or is_on_wall():
				_enter(S.REST, 1.0, "idle")
		S.CROUCH:
			_glow()
			if _t <= 0.0:
				_enter(S.LEAP, 3.0, "windup")
				velocity = Vector2(clampf(dx * 1.25, -300.0, 300.0), -470.0)
				AudioManager.play_sfx("jump")
		S.LEAP:
			want = velocity.x
			if _t < 2.8 and is_on_floor():
				_enter(S.REST, 0.95, "attack")
				AudioManager.play_sfx("bear_smash")
				_landed()
				var feet := global_position + Vector2(facing * 14.0, enemy_size.y * 0.5)
				ShockRing.spawn(get_parent(), feet, Color(1.0, 0.8, 0.6), 44.0, 0.3, 3.0)
				hit_box(Vector2(facing * 14.0, 0), Vector2(64, 46), 1)
				if p:
					p.trigger_screen_shake(5.0, 0.2)
		S.RISE:
			_glow()
			if _t < 0.42 and not _hit:
				if sprite.animation != &"attack":
					play("attack")
					AudioManager.play_sfx("tiger_cut", 0.1)
					SlashFX.spawn(get_parent(), global_position + Vector2(0, -30.0), facing, 46.0, Color(1.0, 0.85, 0.7), "upper", 0.3)
				_hit = hit_box(Vector2(0, -56.0), Vector2(84, 76), 1)
			if _t <= 0.0:
				_enter(S.CROUCH, 0.3, "block")     # and jumps away from under him
		S.REST, S.STUN:
			if _t <= 0.0:
				_enter(S.WALK, randf_range(0.4, 1.0), "run")
	velocity.x = want if _s in [S.WALK, S.CUT, S.LUNGE, S.LEAP] else move_toward(velocity.x, 0.0, 1300.0 * delta)
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left + 20.0, arena_right - 20.0)
	_update_look(delta)

func _glow() -> void:
	sprite.modulate = Color.WHITE.lerp(Color(2.0, 1.5, 0.9), 0.4 + 0.4 * sin(_t * 28.0))

func _far_move() -> void:
	var k := 1 - _last if _last >= 0 else randi() % 2
	_last = k
	if k == 0:
		_enter(S.READY, 0.55, "windup")
	else:
		_enter(S.CROUCH, 0.42, "block")

func take_damage(amount: int, source: String) -> void:
	var p := hero()
	var front := p != null and signf(p.global_position.x - global_position.x) == facing
	if not is_dead and _s == S.GUARD and front:
		if amount >= 4:
			AudioManager.play_sfx("ice_break")
			_enter(S.STUN, 1.2, "hurt")
			if p:
				p._show_feedback(tr("Guard broken!"), Color(1.0, 0.85, 0.4))
		else:
			AudioManager.play_sfx("worm_clang", 0.1)
			ParticleBurst.spawn_at(get_parent(), global_position + Vector2(facing * 16.0, -8), 6, Color(1.0, 0.9, 0.6), Color.WHITE, 40.0, 120.0, 0.2, 2, 200.0)
			_t = minf(_t, 0.12)       # and he answers
			return
	if not is_dead and source in ["Down Strike", "Slam", "Bear Slam", "Shell Slam"] and p and p.global_position.y < global_position.y - 26.0:
		if _s == S.RISE:
			AudioManager.play_sfx("worm_clang", 0.1)
			return
		_heads += 1
		_head_t = 4.0
		super.take_damage(amount, source)
		if _heads >= 2 and not is_dead:
			_heads = 0
			_enter(S.RISE, 0.6, "windup")
		return
	super.take_damage(amount, source)

func on_blocked() -> void:
	_enter(S.STUN, 0.7, "hurt")

func stagger(time: float) -> void:
	if time >= 0.5 and not _s in [S.STUN, S.RISE] and not is_dead:
		_enter(S.STUN, 0.8, "hurt")
