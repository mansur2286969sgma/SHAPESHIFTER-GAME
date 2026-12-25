class_name BeastBoss
extends StoryBoss

## The beast inside the hero, the last fight of the demo.
##   1. claws (step back or block), a charge under the ledges (get up on one), a leap with waves
##   2. it roars and shards of the sky fall where the ground glows; small fears come running
##   3. two or three moves in a row
## It feeds on rage like all demons here. It can't be killed: when it is worn out the fight stops,
## and the hero has to stand before it and hold on (see Chapter3Inner).

signal phase_changed(n: int)
signal worn_out()

enum S { ROAR, WALK, WINDUP, SMASH, SCRAPE, CHARGE, CROUCH, LEAP, REST, STUN, CALM }

const CALM_AT := 0.14
var phase := 1
var anger := 0.0
var _s: S = S.ROAR
var _hit := false
var _last := -1
var _chain := 0
var _tired := false

func _ready() -> void:
	boss_name = "The Beast Inside"
	max_health = 96
	current_health = 96
	setup_body("res://assets/sprites/enemies/beast", Vector2i(202, 187), {
		"idle": {"frames": 4, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 10.0, "loop": true},
		"windup": {"frames": 3, "fps": 6.0, "loop": false}, "smash": {"frames": 5, "fps": 14.0, "loop": false},
		"roar": {"frames": 4, "fps": 10.0, "loop": true}, "hurt": {"frames": 2, "fps": 5.0, "loop": true},
		"jump": {"frames": 1, "fps": 1.0, "loop": false}, "fall": {"frames": 1, "fps": 1.0, "loop": false},
		"lie": {"frames": 4, "fps": 3.0, "loop": true}}, Vector2(128, 94))
	sprite.position.y += 4.0
	if phase > 1:       # the fight goes on from where the hero fell
		current_health = ceili(max_health * (0.7 if phase == 2 else 0.4)) - 1
	_enter(S.ROAR, 1.3, "roar")

func _enter(s: S, t: float, anim: String) -> void:
	_s = s
	_t = t / _speed
	_hit = false
	sprite.speed_scale = 1.0
	sprite.position.x = 0.0
	play(anim)

func _physics_process(delta: float) -> void:
	_t -= delta
	velocity.y += GRAVITY * delta
	var p := hero()
	var dx := p.global_position.x - global_position.x if p else 0.0
	var want := 0.0
	var pace := (1.0 + 0.12 * (phase - 1)) * (1.0 + 0.2 * anger)
	sprite.modulate = Color.WHITE.lerp(Color(1.7, 0.7, 0.8), anger * 0.5)
	match _s:
		S.ROAR, S.REST:
			if _t <= 0.0:
				_enter(S.WALK, randf_range(0.5, 1.1), "run")
		S.WALK:
			facing = signf(dx) if absf(dx) > 6.0 else facing
			want = facing * 88.0 * pace
			if _t <= 0.0 or absf(dx) < 100.0:
				_choose(absf(dx))
		S.WINDUP:
			_glow()
			if _t <= 0.0:
				_enter(S.SMASH, 0.4, "smash")
				AudioManager.play_sfx("bear_smash")
				SlashFX.spawn(get_parent(), global_position + Vector2(facing * 60.0, 4), facing, 60.0, Color(1.0, 0.5, 0.45), "heavy", 0.24)
				if phase >= 3:
					_wave(facing)
		S.SMASH:
			want = facing * 130.0
			if _t < 0.3 and _t > 0.08 and not _hit:
				_hit = hit_box(Vector2(facing * 78.0, 8.0), Vector2(74, 88), 1)
			if _t <= 0.0:
				_after(0.95)
		S.SCRAPE:
			_glow()
			sprite.position.x = roundf(sin(_t * 40.0) * 2.0)
			if _t <= 0.0:
				_enter(S.CHARGE, 4.0, "run")
				sprite.speed_scale = 2.0
				AudioManager.play_sfx("yeti_roar")
		S.CHARGE:
			want = facing * 390.0 * pace
			if not _hit:        # low: the ledges are safe
				_hit = hit_box(Vector2(facing * 26.0, 20.0), Vector2(120, 50), 1)
			if (facing > 0.0 and global_position.x > arena_right - 76.0) or (facing < 0.0 and global_position.x < arena_left + 76.0):
				_enter(S.STUN, 1.7, "hurt")
				want = 0.0
				_thud(p, Vector2(facing * 70.0, 0), 8.0)
		S.CROUCH:
			_glow()
			if _t <= 0.0:
				_enter(S.LEAP, 3.0, "jump")
				velocity = Vector2(clampf(dx * 1.05, -420.0, 420.0), -560.0)
				AudioManager.play_sfx("bear_push")
		S.LEAP:
			want = velocity.x
			if velocity.y > 0.0 and sprite.animation != &"fall":
				play("fall")
			if _t < 2.8 and is_on_floor():
				_thud(p, Vector2(0, enemy_size.y * 0.5), 9.0)
				hit_box(Vector2(0, 10), Vector2(130, 90), 1)
				_wave(1.0)
				_wave(-1.0)
				_after(1.0)
		S.STUN:
			if _t <= 0.0:
				_enter(S.REST, 0.25, "idle")
		S.CALM:
			sprite.modulate = Color.WHITE
			facing = signf(dx) if absf(dx) > 30.0 else facing
	velocity.x = want if _s in [S.WALK, S.SMASH, S.CHARGE, S.LEAP] else move_toward(velocity.x, 0.0, 1300.0 * delta)
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left + 74.0, arena_right - 74.0)
	_update_look(delta)

func _glow() -> void:
	sprite.modulate = Color.WHITE.lerp(Color(2.4, 1.3, 1.0), 0.4 + 0.4 * sin(_t * 28.0))

func _thud(p: Player, at: Vector2, power: float) -> void:
	AudioManager.play_sfx("bear_smash")
	var where := global_position + at
	ShockRing.spawn(get_parent(), where, Color(1.0, 0.6, 0.7), 80.0, 0.35, 3.0)
	ParticleBurst.spawn_at(get_parent(), where, 20, Color(0.55, 0.3, 0.6), Color(1.0, 0.8, 0.7), 70.0, 220.0, 0.5, 4, 320.0, Vector2.UP, 90.0)
	if p:
		p.trigger_screen_shake(power, 0.3)

func _wave(dir: float) -> void:
	var w := BeastWave.new()
	w.dir = dir
	w.position = Vector2(global_position.x + dir * 60.0, floor_y)
	w.edge = arena_right if dir > 0.0 else arena_left
	w.boss = self
	get_parent().add_child(w)

## A pause after a move; in the last phase another move first
func _after(rest: float) -> void:
	if _chain > 0:
		_chain -= 1
		var p := hero()
		if p:
			facing = signf(p.global_position.x - global_position.x)
			_start(_pick(absf(p.global_position.x - global_position.x)), 0.8)
			return
	_enter(S.REST, rest if phase < 3 else 1.25, "idle")     # two moves, then a real pause

func _choose(dist: float) -> void:
	_chain = 0 if phase < 3 else 1
	_start(_pick(dist), 1.0)

func _pick(dist: float) -> int:
	var k := randi() % 3 if dist < 130.0 else 1 + randi() % 2
	if k == _last:
		k = 1 + k % 2
	_last = k
	return k

func _start(k: int, slow: float) -> void:
	match k:
		0: _enter(S.WINDUP, (0.68 if phase < 3 else 0.52) * slow, "windup")
		1:
			_enter(S.SCRAPE, 1.15, "idle")      # time enough to reach a ledge
			AudioManager.play_sfx("bear_push")
		_: _enter(S.CROUCH, 0.6 * slow, "idle")

func take_damage(amount: int, source: String) -> void:
	if _tired:
		return
	amount = maxi(1, floori(amount * (1.0 - 0.45 * anger)))
	amount = mini(amount, maxi(0, current_health - ceili(max_health * CALM_AT)))   # it can't be killed
	if amount > 0:
		super.take_damage(amount, source)
	var part := float(current_health) / max_health
	if current_health <= ceili(max_health * CALM_AT):
		_tired = true
		_enter(S.CALM, 0.0, "hurt")
		hud_call("hide_boss_bar", [])
		worn_out.emit()
	elif (phase == 1 and part < 0.7) or (phase == 2 and part < 0.4):
		phase += 1
		_enter(S.ROAR, 1.7, "roar")
		AudioManager.play_sfx("yeti_roar")
		phase_changed.emit(phase)

func on_blocked() -> void:
	if _s == S.SMASH:
		_chain = 0
		_enter(S.STUN, 0.8, "hurt")

func stagger(_time: float) -> void: pass
