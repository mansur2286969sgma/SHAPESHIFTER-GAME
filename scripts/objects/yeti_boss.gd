class_name YetiBoss
extends CharacterBody2D

## Boss of the Peak. Wears ICE ARMOR: normal hits just "clink".
## Only a BEAR SMASH shatters the armor -> the Yeti is stunned for a few seconds and takes
## damage from everything (Bird dive crits, claws, stomps, thrown stones...). Then the armor grows back.
## Attacks: CHARGE across the arena, THROW snowballs, SLAM (jump + shockwaves along the ground).

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

signal health_changed(hp: int, max_hp: int)
signal defeated_boss()

@export var max_health: int = 24
@export var gravity: float = 1300.0
@export var charge_speed: float = 230.0
@export var stun_time: float = 2.6
## The stun also ends early after this many hits, so one opening can't melt the boss
@export var hits_per_stun: int = 3
@export var contact_damage: int = 2
## Bear smashes needed to shatter the ice armor (one more when enraged)
@export var armor_strength: int = 2
## After the armor regrows it can't be cracked for this long
@export var armor_immune_time: float = 2.0
@export var arena_left: float = 4940.0
@export var arena_right: float = 5560.0
@export var body_size: Vector2 = Vector2(40, 54)

enum S { IDLE, CHOOSE, WINDUP, CHARGE, THROW, SLAM_UP, SLAM_DOWN, STUNNED, DEAD }

var state: int = S.IDLE
var current_health: int = 24
var _stun_hits: int = 0
var _armor_cracks: int = 0
var _armor_immune: float = 0.0
var _enraged: bool = false
var _double_slam: bool = false
var is_dead: bool = false
var armored: bool = true
var _t: float = 0.0
var _dir: float = -1.0
var _next_attack: int = 0
var _throws_left: int = 0
var _anim: AnimatedSprite2D = null
var _armor_glow: float = 0.0
var _start_pos: Vector2

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	if GameState.hard_mode:
		max_health = int(max_health * 1.3)
		contact_damage += 1
	# New Game+: tougher every cycle
	max_health = int(round(max_health * GameState.boss_hp_mult()))
	contact_damage += GameState.boss_dmg_bonus()
	current_health = max_health
	_start_pos = global_position
	if collision_shape:
		collision_shape.shape = collision_shape.shape.duplicate()
		(collision_shape.shape as RectangleShape2D).size = body_size
	var sf = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/yeti", Vector2i(52, 60), {
		"idle": {"frames": 2, "fps": 3.0, "loop": true},
		"run": {"frames": 4, "fps": 10.0, "loop": true},
		"windup": {"frames": 2, "fps": 6.0, "loop": true},
		"throw": {"frames": 2, "fps": 6.0, "loop": false},
		"jump": {"frames": 2, "fps": 6.0, "loop": true},
		"stunned": {"frames": 4, "fps": 6.0, "loop": true},
	})
	if sf:
		_anim = AnimatedSprite2D.new()
		_anim.sprite_frames = sf
		_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_anim.position = Vector2(0, -3)
		add_child(_anim)
		_anim.play("idle")
		var rect = get_node_or_null("ColorRect")
		if rect:
			rect.visible = false

func activate() -> void:
	if state == S.IDLE and not is_dead:
		_roar()
		_set_state(S.CHOOSE, _pace() * 1.2)

func reset_fight() -> void:
	if is_dead:
		return
	global_position = _start_pos
	velocity = Vector2.ZERO
	current_health = max_health
	armored = true
	_enraged = false
	_double_slam = false
	_stun_hits = 0
	_armor_cracks = 0
	_armor_immune = 0.0
	state = S.IDLE
	health_changed.emit(current_health, max_health)
	for n in get_tree().get_nodes_in_group("yeti_projectiles"):
		n.queue_free()

## Phase 2 (half health): everything comes faster.
func _pace() -> float:
	return 0.6 if _enraged else 1.0

func _set_state(s: int, t: float = 0.0) -> void:
	state = s
	_t = t

func _player() -> Node2D:
	var ps = get_tree().get_nodes_in_group("player")
	return ps[0] if not ps.is_empty() and is_instance_valid(ps[0]) else null

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var p := _player()
	if not is_on_floor():
		velocity.y += gravity * delta
	_t -= delta
	_armor_immune = maxf(0.0, _armor_immune - delta)
	match state:
		S.IDLE:
			velocity.x = 0.0
		S.CHOOSE:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			if p:
				_dir = signf(p.global_position.x - global_position.x)
			if _t <= 0.0:
				_pick_attack()
		S.WINDUP:
			velocity.x = 0.0
			if _t <= 0.0:
				_set_state(S.CHARGE, 2.5)
				_shake(2.0)
		S.CHARGE:
			velocity.x = _dir * charge_speed * (1.4 if _enraged else 1.0)
			if (_dir < 0.0 and global_position.x <= arena_left + 30.0) or (_dir > 0.0 and global_position.x >= arena_right - 30.0) or _t <= 0.0:
				velocity.x = 0.0
				_shake(4.0)
				_set_state(S.CHOOSE, _pace() * 0.9)
		S.THROW:
			velocity.x = 0.0
			if _t <= 0.0:
				if _throws_left > 0:
					_throws_left -= 1
					_throw_snowball(p)
					_t = 0.38 if _enraged else 0.55
				else:
					_set_state(S.CHOOSE, _pace() * 0.8)
		S.SLAM_UP:
			if velocity.y > 0.0:
				_set_state(S.SLAM_DOWN)
		S.SLAM_DOWN:
			if is_on_floor():
				_spawn_shockwaves()
				_shake(6.0)
				if _double_slam:
					# Phase 2: bounce straight into a second slam
					_double_slam = false
					var pp := _player()
					if pp:
						_dir = signf(pp.global_position.x - global_position.x)
					velocity = Vector2(_dir * 140.0, -480.0)
					_set_state(S.SLAM_UP)
				else:
					_set_state(S.CHOOSE, _pace() * 1.0)
		S.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _t <= 0.0:
				_regrow_armor()
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left + 10.0, arena_right - 10.0)
	_update_visuals(delta)
	if p:
		_check_contact(p)

func _pick_attack() -> void:
	var p := _player()
	var options := [0, 1, 2]
	var a: int = options[_next_attack % options.size()]
	_next_attack += 1
	if p and absf(p.global_position.x - global_position.x) > 260.0 and a == 2:
		a = 1 # far away: throw instead of slam
	match a:
		0:
			_set_state(S.WINDUP, 0.45 if _enraged else 0.6)
			_play("yeti_roar", 0.0, 1.3)
		1:
			_throws_left = 4 if _enraged else 2
			_set_state(S.THROW, 0.3)
		2:
			velocity = Vector2(_dir * 90.0, -520.0)
			_double_slam = _enraged
			_set_state(S.SLAM_UP)

func _throw_snowball(p: Node2D) -> void:
	if p == null or get_parent() == null:
		return
	var sb := YetiSnowball.new()
	var from := global_position + Vector2(_dir * 18.0, -30.0)
	sb.global_position = from
	# Aim a lob at the player's current position
	var dx: float = p.global_position.x - from.x
	var t := clampf(absf(dx) / 260.0, 0.45, 1.1)
	var vy: float = (p.global_position.y - from.y - 0.5 * YetiSnowball.GRAVITY * t * t) / t
	sb.velocity = Vector2(dx / t, vy)
	get_parent().add_child(sb)
	_play("human_throw", 0.1)
	if _anim:
		_anim.play("throw")

func _spawn_shockwaves() -> void:
	if get_parent() == null:
		return
	for d in [-1.0, 1.0]:
		var w := YetiShockwave.new()
		w.global_position = global_position + Vector2(d * 22.0, body_size.y * 0.5 - 6.0)
		w.direction = d
		w.left_limit = arena_left
		w.right_limit = arena_right
		get_parent().add_child(w)
	_play("bear_smash", 0.0)

func _check_contact(p: Node2D) -> void:
	if state == S.STUNNED:
		return
	if not p.has_method("take_enemy_hit") or not ("current_form" in p) or p.current_form == null:
		return
	var ph: Vector2 = p.current_form.collider_size * 0.5
	var eh: Vector2 = body_size * 0.5
	var d: Vector2 = (p.global_position - global_position).abs()
	if d.x < ph.x + eh.x - 4.0 and d.y < ph.y + eh.y - 4.0:
		p.take_enemy_hit(contact_damage, global_position, "Yeti", self)

func take_damage(amount: int, source: String) -> void:
	if is_dead or state == S.IDLE:
		return
	if armored:
		if source.containsn("bear") and _armor_immune <= 0.0:
			_armor_cracks += 1
			var needed: int = armor_strength + (1 if _enraged else 0)
			if _armor_cracks < needed:
				_play("ice_break", 0.1, 1.4)
				_ice_burst()
				_feedback(tr("CRACK! (%d/%d)") % [_armor_cracks, needed], Color(0.75, 0.9, 1.0))
				return
			_armor_cracks = 0
			armored = false
			_ice_burst()
			_play("ice_break", 0.0)
			_stun_hits = 0
			_set_state(S.STUNNED, stun_time * (0.8 if _enraged else 1.0))
			velocity = Vector2(-_dir * 60.0, -160.0)
			_feedback("ARMOR SHATTERED!", Color(0.6, 0.9, 1.0))
		else:
			_play("ui_click", 0.0, 0.6)
			_feedback("CLINK! (Bear smash breaks the ice)" if not source.containsn("bear") else "The ice is too thick right now!", Color(0.7, 0.85, 1.0))
		return
	current_health = maxi(0, current_health - amount)
	health_changed.emit(current_health, max_health)
	_play("boss_hit", 0.05)
	var tw = create_tween()
	tw.tween_property(self, "modulate", Color(2.2, 1.4, 1.4), 0.05)
	tw.tween_property(self, "modulate", Color.WHITE, 0.15)
	_feedback("-%d" % amount, Color(1.0, 0.85, 0.3))
	if current_health <= 0:
		_die()
		return
	if not _enraged and current_health <= max_health / 2:
		_enraged = true
		_feedback("ENRAGED!", Color(1.0, 0.4, 0.3))
		_regrow_armor()
		return
	_stun_hits += 1
	if state == S.STUNNED and _stun_hits >= hits_per_stun:
		_regrow_armor()

## Armor grows back with an icy blast: shockwaves punish anyone standing next to it.
func _regrow_armor() -> void:
	armored = true
	_stun_hits = 0
	_armor_cracks = 0
	_armor_immune = armor_immune_time
	_ice_burst()
	_spawn_shockwaves()
	_shake(4.0)
	# Leap away from the player and slam down again
	var p := _player()
	var away := -signf(p.global_position.x - global_position.x) if p else -_dir
	if away == 0.0:
		away = 1.0
	_dir = -away
	velocity = Vector2(away * 220.0, -420.0)
	_double_slam = false
	_set_state(S.SLAM_UP)

func _die() -> void:
	is_dead = true
	state = S.DEAD
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	for n in get_tree().get_nodes_in_group("yeti_projectiles"):
		n.queue_free()
	_play("yeti_roar", 0.0, 0.8)
	_shake(8.0)
	if get_parent():
		for k in 3:
			ParticleBurstClass.spawn_at(get_parent(), global_position + Vector2(randf_range(-20, 20), randf_range(-30, 10)), 18, Color(0.9, 0.95, 1.0), Color(0.6, 0.8, 1.0), 60.0, 200.0, 0.8, 3, 200.0)
	defeated_boss.emit()
	# Finishing blow in slow motion
	Engine.time_scale = 0.3
	Settings.rumble(0.8, 1.0, 0.6)
	get_tree().create_timer(0.9, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	GameState.unlock_achievement("yeti")
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 1.2)
	tw.tween_callback(queue_free)

func _update_visuals(delta: float) -> void:
	if _anim == null:
		return
	_anim.flip_h = _dir < 0.0
	var want := "idle"
	match state:
		S.CHARGE:
			want = "run"
		S.WINDUP:
			want = "windup"
		S.SLAM_UP, S.SLAM_DOWN:
			want = "jump"
		S.STUNNED:
			want = "stunned"
		S.THROW:
			want = "throw" if _anim.animation == "throw" and _anim.is_playing() else "windup"
	if _anim.animation != want and not (want == "windup" and _anim.animation == "throw" and _anim.is_playing()):
		_anim.play(want)
	# Ice armor = cold blue tint + shimmer
	_armor_glow += delta * 4.0
	if armored:
		var g := 0.15 * (0.5 + 0.5 * sin(_armor_glow))
		_anim.modulate = Color(0.65 + g, 0.85 + g, 1.35, 1.0) if not _enraged else Color(1.0 + g, 0.7 + g, 1.2, 1.0)
	else:
		_anim.modulate = Color.WHITE if not _enraged else Color(1.25, 0.85, 0.85)

func _ice_burst() -> void:
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position, 16, Color(0.7, 0.9, 1.0), Color.WHITE, 60.0, 180.0, 0.5, 3, 300.0)

func _roar() -> void:
	_play("yeti_roar", 0.0)
	_shake(6.0)
	_feedback("ROAAAR!", Color(0.8, 0.9, 1.0))

func _shake(amount: float) -> void:
	var p := _player()
	if p and p.has_method("trigger_screen_shake"):
		p.trigger_screen_shake(amount, 0.25)

func _play(sfx: String, variance: float = 0.0, pitch: float = 1.0) -> void:
	var am = get_node_or_null("/root/AudioManager")
	if am == null:
		return
	if pitch != 1.0 and am.has_method("play_sfx_pitch"):
		am.play_sfx_pitch(sfx, pitch, 0.0)
	elif am.has_method("play_sfx"):
		am.play_sfx(sfx, variance)

func _feedback(text: String, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	l.add_theme_constant_override("outline_size", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(200, 12)
	l.position = Vector2(-100, -body_size.y - 10.0)
	l.z_index = 20
	add_child(l)
	var tw = l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 16.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.tween_callback(l.queue_free)
