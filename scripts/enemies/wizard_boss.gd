class_name WizardBoss
extends StoryBoss

## The enchanted wizard. Appears, aims (his staff glows), casts, then stands tired for a moment:
## that is the time to strike. After a few hits he vanishes and appears elsewhere.
## At half health he calls the bear ("half" signal) and hides behind a shield.

signal half()

enum S { APPEAR, AIM, CAST, TIRED, VANISH, WAIT }

var second_phase := false
var folder := "wizard"
var title := "Wizard"
var strength := 44
var _s: S = S.WAIT
var _spell := 0
var _hits := 0
var _called := false
var _spot := Vector2.ZERO
var _bob := 0.0

func _ready() -> void:
	boss_name = title
	max_health = strength
	current_health = strength / 2 if second_phase else strength
	_called = second_phase
	setup_body("res://assets/sprites/npcs/" + folder, Vector2i(48, 48), {
		"idle": {"frames": 4, "fps": 5.0, "loop": true}, "talk": {"frames": 4, "fps": 6.0, "loop": true},
		"cast": {"frames": 4, "fps": 10.0, "loop": true}, "hurt": {"frames": 3, "fps": 8.0, "loop": false}}, Vector2(22, 44))
	play("idle")
	if Settings.lighting:
		Lighting.add_light(self, Color(1.0, 0.3, 0.4), 0.6, 0.5, Vector2(4, -4))

func begin() -> void:
	show_bar()
	_go(S.TIRED, 0.6)

## Stands in the air behind a shield while the bear fights
func shield_up(pos: Vector2) -> void:
	shielded = true
	_go(S.WAIT, 9999.0)
	_teleport(pos)
	play("cast")

func _go(s: S, t: float) -> void:
	_s = s
	_t = t / _speed

func _physics_process(delta: float) -> void:
	_bob += delta
	if is_dead:
		return
	_t -= delta
	var p := hero()
	if p and _s != S.CAST:
		facing = signf(p.global_position.x - global_position.x) if p.global_position.x != global_position.x else facing
	sprite.modulate = Color.WHITE
	match _s:
		S.APPEAR:
			modulate.a = move_toward(modulate.a, 1.0, delta * 6.0)
			if _t <= 0.0:
				_spell = (_spell + 1 + randi() % 2) % 3
				play("cast")
				AudioManager.play_sfx("shadow_shift")
				_go(S.AIM, 0.55 if second_phase else 0.75)
		S.AIM:
			sprite.modulate = Color.WHITE.lerp(Color(2.0, 1.1, 1.4), 0.5 + 0.5 * sin(_t * 26.0))
			if _t <= 0.0:
				_go(S.CAST, 0.9)
				_cast()
		S.CAST:
			if _t <= 0.0:
				play("idle")
				_hits = 0
				_go(S.TIRED, 1.2 if second_phase else 1.6)
		S.TIRED:
			if _t <= 0.0:
				_go(S.VANISH, 0.18)
		S.VANISH:
			modulate.a = maxf(0.0, _t / 0.18)
			if _t <= 0.0:
				_teleport(_pick_spot())
				_go(S.APPEAR, 0.35)
	_update_look(delta)
	sprite.position.y = enemy_size.y * 0.5 - 23.0 + (sin(_bob * 3.0) * 3.0 if global_position.y < floor_y - 40.0 else 0.0)
	queue_redraw()

func _teleport(pos: Vector2) -> void:
	ParticleBurst.spawn_at(get_parent(), global_position, 10, Color(0.6, 0.35, 1.0), Color(1.0, 0.6, 0.8), 30.0, 110.0, 0.4, 3, -40.0)
	global_position = pos
	_spot = pos
	ParticleBurst.spawn_at(get_parent(), pos, 10, Color(0.6, 0.35, 1.0), Color(1.0, 0.6, 0.8), 30.0, 110.0, 0.4, 3, -40.0)

func _pick_spot() -> Vector2:
	var p := hero()
	var px := p.global_position.x if p else 0.0
	var w := arena_right - arena_left
	var spots: Array = []
	for k in [0.12, 0.35, 0.65, 0.88]:
		var x: float = arena_left + w * k
		if absf(x - px) > 120.0 and absf(x - _spot.x) > 60.0:
			spots.append(Vector2(x, floor_y - 23.0 if k in [0.12, 0.88] or second_phase == false else floor_y - 60.0))
	return spots[randi() % spots.size()] if not spots.is_empty() else Vector2(arena_left + w * 0.5, floor_y - 23.0)

func _cast() -> void:
	var p := hero()
	if p == null:
		return
	match _spell:
		0:   # a fan of bolts
			var n := 5 if second_phase else 3
			var aim := (p.global_position - global_position).angle()
			for i in n:
				_bolt(Vector2.from_angle(aim + (i - (n - 1) * 0.5) * 0.24) * 190.0)
		1:   # three aimed bolts one after another
			for i in (4 if second_phase else 3):
				get_tree().create_timer(0.24 * i, false).timeout.connect(func():
					var h := hero()
					if h and not is_dead and is_inside_tree() and not shielded:
						_bolt((h.global_position - global_position).normalized() * 270.0))
		2:   # fire runes under the hero
			for i in (4 if second_phase else 3):
				var x: float = p.global_position.x + [0.0, 74.0, -74.0, 148.0][i] * p.facing_direction
				var r := FireRune.new()
				r.position = Vector2(clampf(x, arena_left + 10.0, arena_right - 10.0), floor_y)
				r.delay = 0.75 + 0.18 * i
				get_parent().add_child(r)

func _bolt(v: Vector2) -> void:
	var b := MagicBolt.new()
	b.position = position + Vector2(facing * 12.0, -14.0)
	b.velocity = v
	get_parent().add_child(b)
	AudioManager.play_sfx("seed_spit", 0.15)

func _on_hurt(_amount: int) -> void:
	_hits += 1
	if not _called and current_health <= max_health / 2:
		current_health = max_health / 2
		_called = true
		shielded = true
		_go(S.WAIT, 9999.0)
		half.emit()
	elif _hits >= 5 and _s == S.TIRED:
		_go(S.VANISH, 0.18)

func _draw() -> void:
	if shielded:
		for i in 28:
			var a := TAU * i / 28.0 + _bob
			draw_rect(Rect2((Vector2(cos(a) * 24.0, sin(a) * 32.0)).snapped(Vector2(2, 2)), Vector2(3, 3)), Color(0.75, 0.5, 1.0, 0.5 + 0.4 * sin(_bob * 6.0 + i)))
