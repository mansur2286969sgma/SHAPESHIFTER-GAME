class_name ShadowBoss
extends CharacterBody2D

## Final boss of the Sky Ruins: a dark copy of the hero that keeps changing shape.
## Each shape is only hurt by one "counter" form (shown by the icon above its head):
##   Shadow BEAR  - thick hide, only TIGER claws get through. Walks at you and smashes (shockwaves).
##   Shadow FOX   - too fast, only a BEAR smash stops it. Dashes across the arena.
##   Shadow BIRD  - in the air, only the BIRD (dive / peck) or a HUMAN throw reaches it. Swoops down.
##   Shadow TIGER - leaps to the walls, only the FOX is quick enough. Pounces at you.
## Every few counter hits (or after a while) it shifts into the next shape. Below half health it gets faster.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")
const FormRegistryClass = preload("res://scripts/forms/form_registry.gd")
const FormWheelClass = preload("res://scripts/ui/form_wheel.gd")

signal health_changed(hp: int, max_hp: int)
signal defeated_boss()

@export var max_health: int = 30
@export var gravity: float = 1300.0
@export var contact_damage: int = 2
@export var hits_per_shape: int = 3
@export var shape_time: float = 9.0
@export var arena_left: float = 4760.0
@export var arena_right: float = 5560.0

const SHAPES := ["bear", "fox", "bird", "tiger"]
const WEAK_TO := {
	"bear": ["tiger"],
	"fox": ["bear"],
	"bird": ["bird", "human"],
	"tiger": ["fox"],
}
const HINTS := {
	"bear": "Thick hide! Only TIGER claws hurt it.",
	"fox": "Too fast! Only a BEAR smash stops it.",
	"bird": "It flies! Use the BIRD or throw a stone as the HUMAN.",
	"tiger": "It leaps from the walls! Only the FOX is quick enough.",
}

enum S { IDLE, ACT, WINDUP, DASH, REST, SWOOP, CLING, POUNCE, SHIFT, DEAD }

var state: int = S.IDLE
var shape: String = "bear"
var current_health: int = 30
var is_dead: bool = false
var _enraged: bool = false
var _t: float = 0.0
var _shape_t: float = 0.0
var _shape_hits: int = 0
var _shape_idx: int = 0
var _dir: float = -1.0
var _floor_y: float = 0.0
var _start_pos: Vector2
var _anim: AnimatedSprite2D
var _icon: Sprite2D
var _forms: Dictionary = {}
var _frames: Dictionary = {}
var _body_size := Vector2(40, 40)
var _glow := 0.0
var _hurt_cd := 0.0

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
	_forms = FormRegistryClass.create_all_forms()
	if collision_shape:
		collision_shape.shape = collision_shape.shape.duplicate()
	_anim = AnimatedSprite2D.new()
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.scale = Vector2(1.5, 1.5)
	add_child(_anim)
	_icon = Sprite2D.new()
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.scale = Vector2(0.75, 0.75)
	_icon.z_index = 10
	add_child(_icon)
	for s in SHAPES:
		var f = _forms[s]
		var spec := {
			"idle": {"frames": 99, "fps": 5.0, "loop": true},
			"run": {"frames": 99, "fps": 11.0, "loop": true},
			"jump": {"frames": 99, "fps": 8.0, "loop": true},
			"fly": {"frames": 99, "fps": 10.0, "loop": true},
			"attack": {"frames": 99, "fps": 12.0, "loop": false},
			"dash": {"frames": 99, "fps": 12.0, "loop": true},
			"climb": {"frames": 99, "fps": 8.0, "loop": true},
			"dive": {"frames": 99, "fps": 10.0, "loop": true},
		}
		for anim in spec.keys():
			if not ResourceLoader.exists("res://assets/sprites/%s/%s.png" % [s, anim]):
				spec.erase(anim)
		_frames[s] = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/%s" % s, f.frame_size, spec)
	_set_shape("bear", false)
	var rect = get_node_or_null("ColorRect")
	if rect:
		rect.visible = false

func _player() -> Node2D:
	var ps = get_tree().get_nodes_in_group("player")
	return ps[0] if not ps.is_empty() and is_instance_valid(ps[0]) else null

func activate() -> void:
	if state != S.IDLE or is_dead:
		return
	_floor_y = global_position.y + _body_size.y * 0.5
	_feedback(tr("So you came, little shifter..."), Color(0.8, 0.6, 1.0))
	_play("yeti_roar", 0.0, 1.6)
	_shake(5.0)
	_set_shape(SHAPES[0], true)
	_begin_shape()

func reset_fight() -> void:
	if is_dead:
		return
	global_position = _start_pos
	velocity = Vector2.ZERO
	current_health = max_health
	_enraged = false
	_shape_idx = 0
	state = S.IDLE
	_set_shape("bear", false)
	health_changed.emit(current_health, max_health)
	for n in get_tree().get_nodes_in_group("yeti_projectiles"):
		n.queue_free()

# --- shapes -----------------------------------------------------------------

func _set_shape(s: String, with_fx: bool) -> void:
	var old_h := _body_size.y
	shape = s
	var f = _forms[s]
	_body_size = f.collider_size * 1.25
	if collision_shape:
		(collision_shape.shape as RectangleShape2D).size = _body_size
	if is_inside_tree() and state != S.IDLE:
		global_position.y -= (_body_size.y - old_h) * 0.5
	if _frames.has(s) and _frames[s]:
		_anim.sprite_frames = _frames[s]
		_anim.play("idle")
	var weak: Array = WEAK_TO[s]
	_icon.texture = FormWheelClass.form_icon(_forms[weak[0]])
	_icon.position = Vector2(0, -_body_size.y * 0.5 - 16)
	_shape_hits = 0
	_shape_t = shape_time * (0.7 if _enraged else 1.0)
	if with_fx and get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position, 22, Color(0.45, 0.2, 0.7), Color(0.9, 0.7, 1.0), 60.0, 200.0, 0.6, 3, 120.0)
		_play("shadow_shift", 0.05)
		_feedback(tr(HINTS[s]), Color(0.85, 0.7, 1.0))

func _next_shape() -> void:
	_shape_idx = (_shape_idx + 1) % SHAPES.size()
	velocity = Vector2.ZERO
	state = S.SHIFT
	_t = 0.5
	_set_shape(SHAPES[_shape_idx], true)

func _begin_shape() -> void:
	match shape:
		"bear":
			_set_state(S.ACT, 0.4)
		"fox":
			_set_state(S.WINDUP, 0.5)
		"bird":
			velocity = Vector2(0, -260)
			_set_state(S.ACT, 1.2)
		"tiger":
			_set_state(S.ACT, 0.3)

func _set_state(s: int, t: float = 0.0) -> void:
	state = s
	_t = t

func _pace() -> float:
	return 0.65 if _enraged else 1.0

# --- behaviour --------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var p := _player()
	_t -= delta
	_hurt_cd = maxf(0.0, _hurt_cd - delta)
	if state != S.IDLE and state != S.SHIFT:
		_shape_t -= delta
		if _shape_t <= 0.0 and state in [S.ACT, S.REST]:
			_next_shape()
	var flying := shape == "bird" and state in [S.ACT, S.SWOOP]
	var clinging := state == S.CLING
	if not flying and not clinging and not is_on_floor():
		velocity.y += gravity * delta
	match state:
		S.IDLE:
			velocity.x = 0.0
		S.SHIFT:
			velocity.x = move_toward(velocity.x, 0.0, 600 * delta)
			if _t <= 0.0:
				_begin_shape()
		_:
			match shape:
				"bear": _bear(delta, p)
				"fox": _fox(delta, p)
				"bird": _bird(delta, p)
				"tiger": _tiger(delta, p)
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left + _body_size.x * 0.5, arena_right - _body_size.x * 0.5)
	if p and state != S.IDLE:
		_check_contact(p)
	_update_visuals(delta)

func _bear(_delta: float, p: Node2D) -> void:
	match state:
		S.ACT:
			if p:
				var dx := p.global_position.x - global_position.x
				_dir = signf(dx) if absf(dx) > 4 else _dir
				velocity.x = _dir * (95.0 if _enraged else 70.0)
				if absf(dx) < 60.0 and _t <= 0.0:
					velocity.x = 0.0
					_set_state(S.WINDUP, 0.55 * _pace())
		S.WINDUP:
			velocity.x = 0.0
			if _t <= 0.0:
				_spawn_shockwaves()
				_shake(5.0)
				_set_state(S.REST, 0.9 * _pace())
		S.REST:
			velocity.x = 0.0
			if _t <= 0.0:
				_set_state(S.ACT, 0.5)

func _fox(_delta: float, p: Node2D) -> void:
	match state:
		S.WINDUP, S.ACT:
			velocity.x = 0.0
			if p:
				_dir = signf(p.global_position.x - global_position.x) if absf(p.global_position.x - global_position.x) > 4 else _dir
			if _t <= 0.0:
				_play("fox_dash", 0.1, 0.8)
				_set_state(S.DASH, 3.0)
		S.DASH:
			velocity.x = _dir * (400.0 if _enraged else 330.0)
			var edge := (_dir > 0 and global_position.x >= arena_right - _body_size.x * 0.5 - 2) or (_dir < 0 and global_position.x <= arena_left + _body_size.x * 0.5 + 2)
			if edge or _t <= 0.0:
				velocity.x = 0.0
				_set_state(S.REST, 0.9 * _pace())
		S.REST:
			velocity.x = 0.0
			if _t <= 0.0:
				_set_state(S.WINDUP, 0.45 * _pace())

func _bird(delta: float, p: Node2D) -> void:
	var hover_y := _floor_y - 120.0
	match state:
		S.ACT:
			if p:
				var target_x := p.global_position.x + sin(Time.get_ticks_msec() / 500.0) * 60.0
				velocity.x = clampf((target_x - global_position.x) * 2.0, -150, 150)
				_dir = signf(velocity.x) if absf(velocity.x) > 5 else _dir
			velocity.y = clampf((hover_y - global_position.y) * 3.0, -240, 240)
			if _t <= 0.0 and p:
				var to := (p.global_position - global_position).normalized()
				velocity = to * (380.0 if _enraged else 300.0)
				_play("bird_dive", 0.05, 0.8)
				_set_state(S.SWOOP, 1.2)
		S.SWOOP:
			if is_on_floor() or _t <= 0.0 or global_position.y >= _floor_y - _body_size.y * 0.5 - 2:
				velocity = Vector2.ZERO
				_shake(2.0)
				_set_state(S.REST, 1.0 * _pace())
		S.REST:
			velocity.x = 0.0
			if _t <= 0.0:
				velocity = Vector2(0, -280)
				_set_state(S.ACT, 2.0 * _pace())

func _tiger(_delta: float, p: Node2D) -> void:
	match state:
		S.ACT:
			# leap to the wall farther from the player
			if is_on_floor() and _t <= 0.0:
				var px := p.global_position.x if p else global_position.x
				var wall_x := arena_left if px > (arena_left + arena_right) * 0.5 else arena_right
				_dir = signf(wall_x - global_position.x)
				velocity = Vector2(_dir * 300.0, -420.0)
				_set_state(S.POUNCE, 2.0)
				_t = 2.0
		S.POUNCE:
			var at_wall := global_position.x <= arena_left + _body_size.x * 0.5 + 2 or global_position.x >= arena_right - _body_size.x * 0.5 - 2
			if at_wall and not is_on_floor() and velocity.y > -200:
				velocity = Vector2.ZERO
				_set_state(S.CLING, 0.8 * _pace())
			elif is_on_floor() and _t < 1.8:
				velocity.x = 0.0
				_set_state(S.REST, 0.7 * _pace())
		S.CLING:
			velocity = Vector2.ZERO
			if _t <= 0.0:
				# pounce at the player
				var px := p.global_position.x if p else (arena_left + arena_right) * 0.5
				var dx := px - global_position.x
				_dir = signf(dx)
				velocity = Vector2(clampf(dx * 1.4, -420, 420), -260.0)
				_play("tiger_cut", 0.05, 0.8)
				_set_state(S.POUNCE, 1.6)
		S.REST:
			velocity.x = 0.0
			if _t <= 0.0:
				_set_state(S.ACT, 0.0)

# --- damage -----------------------------------------------------------------

func _check_contact(p: Node2D) -> void:
	if state in [S.SHIFT, S.REST] and shape != "fox":
		return
	if not p.has_method("take_enemy_hit") or not ("current_form" in p) or p.current_form == null:
		return
	var ph: Vector2 = p.current_form.collider_size * 0.5
	var eh: Vector2 = _body_size * 0.5
	var d: Vector2 = (p.global_position - global_position).abs()
	if d.x < ph.x + eh.x - 4.0 and d.y < ph.y + eh.y - 4.0:
		p.take_enemy_hit(contact_damage, global_position, "Shadow", self)

func take_damage(amount: int, source: String) -> void:
	if is_dead or state == S.IDLE or state == S.SHIFT:
		return
	var p := _player()
	var attacker := ""
	if p and "current_form" in p and p.current_form:
		attacker = p.current_form.form_id
	if source.containsn("throw"):
		attacker = "human"
	var weak: Array = WEAK_TO[shape]
	if not (attacker in weak):
		if _hurt_cd <= 0.0:
			_hurt_cd = 0.4
			_play("ui_click", 0.0, 0.5)
			_feedback(tr("Immune! Use the %s") % tr(_forms[weak[0]].display_name).to_upper(), Color(0.75, 0.65, 0.9))
		return
	amount = maxi(1, amount)
	current_health = maxi(0, current_health - amount)
	health_changed.emit(current_health, max_health)
	_play("boss_hit", 0.05)
	var tw = create_tween()
	tw.tween_property(_anim, "modulate", Color(2.0, 1.6, 2.4), 0.05)
	tw.tween_property(_anim, "modulate", Color(0.4, 0.2, 0.65), 0.15)
	_feedback("-%d" % amount, Color(1.0, 0.85, 0.3))
	if current_health <= 0:
		_die()
		return
	if not _enraged and current_health <= max_health / 2:
		_enraged = true
		_feedback(tr("ENRAGED!"), Color(1.0, 0.4, 0.6))
		_shake(6.0)
		_next_shape()
		return
	_shape_hits += 1
	if _shape_hits >= hits_per_shape:
		_next_shape()

func _spawn_shockwaves() -> void:
	if get_parent() == null:
		return
	for d in [-1.0, 1.0]:
		var w := YetiShockwave.new()
		w.global_position = global_position + Vector2(d * 22.0, _body_size.y * 0.5 - 6.0)
		w.direction = d
		w.left_limit = arena_left
		w.right_limit = arena_right
		w.modulate = Color(0.75, 0.45, 1.0)
		get_parent().add_child(w)
	_play("bear_smash", 0.0, 0.8)

func _die() -> void:
	is_dead = true
	state = S.DEAD
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	for n in get_tree().get_nodes_in_group("yeti_projectiles"):
		n.queue_free()
	_icon.visible = false
	_play("yeti_roar", 0.0, 1.8)
	_shake(9.0)
	if get_parent():
		for k in 4:
			ParticleBurstClass.spawn_at(get_parent(), global_position + Vector2(randf_range(-20, 20), randf_range(-30, 10)), 20, Color(1.0, 0.95, 0.7), Color(0.8, 0.6, 1.0), 60.0, 220.0, 0.9, 3, 100.0)
	_feedback(tr("The Shadow turns into light!"), Color(1.0, 0.95, 0.7))
	defeated_boss.emit()
	# Finishing blow in slow motion
	Engine.time_scale = 0.3
	Settings.rumble(0.8, 1.0, 0.6)
	get_tree().create_timer(0.9, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	GameState.unlock_achievement("shadow")
	var tw = create_tween()
	tw.tween_property(_anim, "modulate", Color(3, 3, 2.5, 1), 0.6)
	tw.tween_property(self, "modulate:a", 0.0, 1.0)
	tw.tween_callback(queue_free)

# --- visuals ----------------------------------------------------------------

func _update_visuals(delta: float) -> void:
	_glow += delta * 3.0
	var g := 0.12 * (0.5 + 0.5 * sin(_glow))
	_anim.modulate = Color(0.32 + g, 0.16 + g * 0.5, 0.55 + g, 1.0) if not _enraged else Color(0.55 + g, 0.15, 0.45 + g, 1.0)
	_anim.flip_h = _dir < 0.0
	_icon.modulate.a = 0.6 + 0.4 * sin(_glow * 1.5)
	_icon.visible = state != S.IDLE
	var want := "idle"
	match state:
		S.ACT:
			want = "fly" if shape == "bird" else ("run" if absf(velocity.x) > 5 else "idle")
		S.DASH:
			want = "dash"
		S.WINDUP:
			want = "attack" if shape == "bear" else "idle"
		S.SWOOP:
			want = "dive"
		S.CLING:
			want = "climb"
		S.POUNCE:
			want = "jump"
	if _anim.sprite_frames and not _anim.sprite_frames.has_animation(want):
		want = "run" if _anim.sprite_frames.has_animation("run") and want != "idle" else "idle"
	if _anim.sprite_frames and _anim.animation != want and _anim.sprite_frames.has_animation(want):
		_anim.play(want)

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
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(260, 12)
	l.position = Vector2(-130, -_body_size.y - 26.0)
	l.z_index = 20
	add_child(l)
	var tw = l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 16.0, 1.2)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.6)
	tw.tween_callback(l.queue_free)
