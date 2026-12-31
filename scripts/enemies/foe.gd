class_name Foe
extends CharacterBody2D

## Fighters of the new campaign (wolves and bandits), one state machine, all numbers in KINDS.
##   IDLE/PATROL -> CHASE -> PREPARE (clear wind-up) -> ATTACK -> RECOVER, STUNNED when hit, DEAD.
## Only a couple of them attack at once: the others keep their distance and wait for a turn.
## Touching a foe does not hurt, only its attacks do, and every attack can be blocked or dodged.

signal defeated(enemy: Node2D)

enum State { IDLE, PATROL, CHASE, PREPARE, ATTACK, RECOVER, STUNNED, DEAD }

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const MAX_ATTACKERS := 2
const GRAVITY := 1200.0
const ANIMS := {
	"idle": {"frames": 4, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 13.0, "loop": true},
	"windup": {"frames": 3, "fps": 6.0, "loop": false}, "attack": {"frames": 4, "fps": 12.0, "loop": false},
	"hurt": {"frames": 3, "fps": 10.0, "loop": false},
}
## range: starts an attack this close. keep: never comes closer than this. armor: light hits do not stagger.
const KINDS := {
	"wolf": {"frame": Vector2i(52, 34), "size": Vector2(34, 24), "hp": 4, "speed": 135.0, "sight": 230.0, "range": 85.0, "keep": 30.0,
		"windup": 0.42, "attack": 0.4, "recover": 0.75, "dmg": 1, "lunge": Vector2(250, -170), "reach": 14.0, "name": "Wolf", "col": Color(0.6, 0.65, 0.75)},
	"rogue": {"frame": Vector2i(64, 48), "size": Vector2(18, 40), "hp": 6, "speed": 105.0, "sight": 250.0, "range": 46.0, "keep": 26.0,
		"windup": 0.42, "attack": 0.26, "recover": 0.65, "dmg": 1, "lunge": Vector2(190, 0), "reach": 24.0, "name": "Bandit", "col": Color(0.8, 0.35, 0.35)},
	"archer": {"frame": Vector2i(64, 48), "size": Vector2(18, 40), "hp": 4, "speed": 85.0, "sight": 330.0, "range": 260.0, "keep": 130.0,
		"windup": 0.8, "attack": 0.2, "recover": 1.2, "dmg": 1, "lunge": Vector2.ZERO, "reach": 0.0, "name": "Archer", "col": Color(0.5, 0.75, 0.4)},
	"brute": {"frame": Vector2i(64, 48), "size": Vector2(26, 44), "hp": 16, "speed": 60.0, "sight": 260.0, "range": 54.0, "keep": 34.0,
		"windup": 0.8, "attack": 0.3, "recover": 1.1, "dmg": 2, "lunge": Vector2(120, 0), "reach": 36.0, "name": "Brute", "col": Color(0.85, 0.45, 0.3), "armor": true},
	# charges in a straight line; a wall, a rock or a fallen hero stops it. After a crash it is wide open.
	"boar": {"frame": Vector2i(64, 40), "size": Vector2(42, 28), "hp": 12, "speed": 110.0, "sight": 330.0, "range": 270.0, "keep": 90.0,
		"windup": 0.6, "attack": 1.2, "recover": 1.0, "dmg": 2, "lunge": Vector2(390, 0), "reach": 10.0, "name": "Boar", "col": Color(0.6, 0.42, 0.32), "armor": true,
		"folder": "wild_boar"},
}

var kind := "wolf"
## The same fighter in other clothes (the people of the necromancer): folder, name, colour of the strike
const SKINS := {"rogue": ["cultist", "Grey Hood"], "archer": ["acolyte", "Whisperer"], "brute": ["zealot", "Believer"]}
var cult := false
var stats: Dictionary
var state: State = State.IDLE
var is_dead := false
var max_health := 4
var current_health := 4
var enemy_size := Vector2(20, 40)
var facing := -1.0
## Shades of the rage chapter: black figures with burning eyes, two hits and gone
var shade := false
var max_attackers := MAX_ATTACKERS
## Scenes can hold a foe still (cutscenes)
var asleep := false
## Lets the hero pass until he strikes first
var tame := false
## Knows where the hero is and goes for him (raids)
var hunter := false
## The boar after a crash: dazed, every hit hurts it more
var dazed := false
## A guard on his route: he has to notice the hero first
var watch: Watch = null
## A sentry on a tower: never leaves his place, shoots down
var post := false
var title := ""
var extra_hp := 0
## Shades feed on the hero's rage: 0 calm .. 1 (faster, bigger, tougher)
var anger := 0.0

var _t := 0.0            # time left in the current state
var _kb := Vector2.ZERO
var _home_x := 0.0
var _hit_done := false
var _speed := 100.0
var _calm_speed := 100.0
var _damage := 1
var _bar_t := 0.0
var _flash := 0.0
var _sprite: AnimatedSprite2D

static func create(foe_kind: String) -> Foe:
	var f := Foe.new()
	f.kind = foe_kind
	return f

func _ready() -> void:
	stats = KINDS[kind]
	add_to_group("enemies")
	add_to_group("foes")
	collision_layer = 8
	collision_mask = 2
	enemy_size = stats["size"]
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var r := RectangleShape2D.new()
	r.size = enemy_size
	cs.shape = r
	add_child(cs)
	var d: Dictionary = GameState.difficulty_for(self)
	max_health = ceili((float(stats["hp"]) + extra_hp) * float(d.get("hp", 1.0)))
	if shade:
		max_health = 3 + extra_hp
	current_health = max_health
	_speed = float(stats["speed"]) * float(d.get("speed", 1.0))
	_calm_speed = _speed
	_damage = int(stats["dmg"]) + int(d.get("dmg", 1)) - 1
	_home_x = global_position.x
	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if cult:
		title = SKINS[kind][1]
	_sprite.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/%s" % (SKINS[kind][0] if cult else stats.get("folder", kind)), stats["frame"], ANIMS)
	_sprite.position.y = enemy_size.y * 0.5 - stats["frame"].y * 0.5 + 1.0
	if shade:
		_sprite.modulate = Color(0.09, 0.02, 0.06)
	add_child(_sprite)
	_enter(State.IDLE, randf_range(0.2, 0.8))

func _player() -> Player:
	var p := get_tree().get_first_node_in_group("player")
	return p as Player

func _enter(s: State, time: float = 0.0) -> void:
	state = s
	_t = time
	match s:
		State.IDLE, State.RECOVER:
			_play("idle")
		State.PATROL, State.CHASE:
			_play("run")
		State.PREPARE:
			_play("windup")
			_sfx("jump" if kind == "wolf" else "human_throw")
		State.ATTACK:
			_hit_done = false
			_play("attack")
			_strike()
		State.STUNNED:
			_play("hurt")

func _play(anim: String) -> void:
	if _sprite.sprite_frames and _sprite.sprite_frames.has_animation(anim):
		_sprite.play(anim)
		_sprite.frame = 0

func _sfx(id: String) -> void:
	AudioManager.play_sfx(id, 0.12)

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_t -= delta
	if shade:
		_speed = _calm_speed * (1.0 + 0.4 * anger)
		_sprite.scale = Vector2.ONE * (1.0 + 0.25 * anger)
		_sprite.offset.y = -stats["frame"].y * 0.1 * anger
	_bar_t = maxf(0.0, _bar_t - delta)
	_flash = maxf(0.0, _flash - delta)
	velocity.y += GRAVITY * delta
	var want := 0.0
	var p := _player()
	var seen := p != null and not asleep and not tame and p.current_hp > 0 and (watch == null or watch.alarmed)
	var to_p := (p.global_position - global_position) if p else Vector2.ZERO
	var dist := absf(to_p.x)
	var sight: float = 5000.0 if hunter else float(stats["sight"])
	match state:
		State.IDLE, State.PATROL:
			if watch and not watch.alarmed:
				want = watch.step(delta)
				state = State.PATROL
				_play_if("run" if want != 0.0 else "idle")
			elif seen and dist < sight and absf(to_p.y) < (260.0 if post else 130.0):
				_enter(State.CHASE)
			elif _t <= 0.0:
				if state == State.IDLE and not asleep:
					facing = -facing if absf(global_position.x - _home_x) < 60.0 else signf(_home_x - global_position.x)
					_enter(State.PATROL, randf_range(0.8, 1.6))
				else:
					_enter(State.IDLE, randf_range(0.8, 2.0))
			elif state == State.PATROL:
				want = facing * _speed * 0.4
				if _blocked_ahead():
					_enter(State.IDLE, 0.8)
		State.CHASE:
			if not seen or dist > sight * 1.7:
				_enter(State.IDLE, 1.0)
			else:
				AudioManager.notify_combat()
				facing = signf(to_p.x) if to_p.x != 0.0 else facing
				var my_turn := _attackers() < max_attackers
				var keep: float = stats["keep"] if my_turn else maxf(float(stats["keep"]), 95.0)
				if my_turn and _t <= 0.0 and dist <= float(stats["range"]) and absf(to_p.y) < (260.0 if post else 110.0 if kind == "archer" else 46.0) and is_on_floor():
					_enter(State.PREPARE, stats["windup"])
				elif dist > maxf(keep, float(stats["range"]) * 0.8):
					want = facing * _speed
				elif dist < keep - 8.0:
					want = -facing * _speed * 0.7
				if post or want != 0.0 and _blocked_ahead(signf(want)):
					want = 0.0
				_play_if("run" if want != 0.0 else "idle")
		State.PREPARE:
			if _t <= 0.0:
				_enter(State.ATTACK, stats["attack"])
		State.ATTACK:
			want = velocity.x
			if not _hit_done and kind != "archer":
				_try_hit(p)
			if kind == "boar":
				if is_on_wall() or test_move(global_transform, Vector2(facing * 4.0, -2.0)):
					_crash()
					want = 0.0
				elif _blocked_ahead():
					_t = 0.0        # stops at the edge
					velocity.x = 0.0
					want = 0.0
				elif _hit_done:
					_t = minf(_t, 0.2)
			if state == State.ATTACK and _t <= 0.0 and (is_on_floor() or _t < -0.6):
				_enter(State.RECOVER, stats["recover"])
		State.RECOVER, State.STUNNED:
			if _t <= 0.0:
				dazed = false
				_enter(State.CHASE)
				_t = randf_range(0.05, 0.3)   # not everyone swings on the same beat
	velocity.x = want if state in [State.PATROL, State.CHASE, State.ATTACK] else move_toward(velocity.x, 0.0, 900.0 * delta)
	if _kb != Vector2.ZERO:
		velocity.x = _kb.x
		if _kb.y < 0.0:
			velocity.y = _kb.y
			_kb.y = 0.0
		_kb.x = move_toward(_kb.x, 0.0, 850.0 * delta)
		if absf(_kb.x) < 5.0:
			_kb = Vector2.ZERO
	move_and_slide()
	_sprite.flip_h = facing < 0.0
	# the whole wind-up glows, so an attack is never a surprise
	var glow := 0.0
	if state == State.PREPARE:
		glow = 0.35 + 0.35 * sin(_t * 30.0)
	var base := Color(0.09, 0.02, 0.06) if shade else Color(1, 1, 1)
	_sprite.modulate = base.lerp(Color(2.2, 1.5, 0.9) if not shade else Color(0.9, 0.1, 0.1), glow) if _flash <= 0.0 else Color(3, 3, 3)
	queue_redraw()

func _play_if(anim: String) -> void:
	if _sprite.animation != anim:
		_play(anim)

func _attackers() -> int:
	var n := 0
	for f in get_tree().get_nodes_in_group("foes"):
		if f != self and f.state in [State.PREPARE, State.ATTACK]:
			n += 1
	return n

## A wall or a drop right ahead
func _blocked_ahead(dir: float = 0.0) -> bool:
	if dir == 0.0:
		dir = facing
	if not is_on_floor():
		return false
	if test_move(global_transform, Vector2(dir * 6.0, -2.0)):
		return true
	return not test_move(global_transform.translated(Vector2(dir * (enemy_size.x * 0.5 + 8.0), 0.0)), Vector2(0, 40))

func _strike() -> void:
	var l: Vector2 = stats["lunge"]
	velocity.x = facing * l.x
	if l.y != 0.0:
		velocity.y = l.y
	match kind:
		"archer":
			var p := _player()
			var a := FoeArrow.new()
			a.position = position + Vector2(facing * 14.0, -6.0)
			var aim := Vector2(facing, 0.0)
			if p:
				aim = (p.global_position + Vector2(0, -4) - (global_position + Vector2(facing * 14.0, -6.0))).normalized()
				if not post:
					aim.y = clampf(aim.y, -0.45, 0.45)
			if cult:                       # a bolt instead of an arrow
				var b := MagicBolt.new()
				b.position = a.position
				b.velocity = aim.normalized() * 210.0
				a.free()
				get_parent().add_child(b)
				_sfx("seed_spit")
				return
			a.velocity = aim.normalized() * 300.0
			a.damage = _damage
			a.shooter = self
			get_parent().add_child(a)
			_sfx("human_throw")
		"wolf":
			_sfx("fox_dash")
		"boar":
			_sfx("bear_push")
		_:
			_sfx("tiger_cut" if kind == "rogue" else "bear_smash")
			SlashFX.spawn(get_parent(), global_position + Vector2(facing * 6.0, -4.0), facing, float(stats["reach"]) + 8.0, (stats["col"] if not cult else Color("b45cff")).lightened(0.4), "heavy" if kind == "brute" else "arc", 0.2)

func _try_hit(p: Player) -> void:
	if p == null or p.current_form == null:
		return
	var half: Vector2 = p.current_form.collider_size * 0.5
	var c := global_position + Vector2(facing * (enemy_size.x * 0.5 + float(stats["reach"]) * 0.5), 0.0)
	var d := (p.global_position - c).abs()
	if d.x < half.x + float(stats["reach"]) * 0.5 + (enemy_size.x * 0.5 if kind in ["wolf", "boar"] else 2.0) and d.y < half.y + enemy_size.y * 0.5:
		_hit_done = true
		p.take_enemy_hit(_damage, global_position, stats["name"], self)

## The Player blocked this attack: stagger, open for a counter
func on_blocked() -> void:
	if is_dead:
		return
	_hit_done = true
	velocity.x = 0.0
	_kb = Vector2(-facing * 150.0, 0.0)
	_enter(State.STUNNED, 0.7)

## The Player parried: wide open for a while, every hit hurts more
func on_parried() -> void:
	if is_dead:
		return
	_hit_done = true
	dazed = true
	velocity.x = 0.0
	_kb = Vector2(-facing * 170.0, -60.0)
	_enter(State.STUNNED, 1.6)

func apply_knockback(v: Vector2) -> void:
	if is_dead:
		return
	var heavy := absf(v.x) > 200.0 or v.y < -150.0
	if stats.get("armor", false):
		if not heavy:
			return
		v *= 0.45
	_kb = v

func take_damage(amount: int, source: String) -> void:
	if is_dead:
		return
	tame = false
	if watch and not watch.alarmed:
		var p := _player()
		if watch.off_guard(p):
			amount = current_health if not watch.tough else ceili(max_health * 0.5)     # never knew what hit him
			if watch.tough:
				watch.alarm()
			p._show_feedback(tr("Silent!"), Color(0.7, 1.0, 0.8))
		else:
			watch.alarm()
	if dazed:
		amount = ceili(amount * 1.5)
	if anger > 0.0:
		amount = maxi(1, floori(amount * (1.0 - 0.55 * anger)))
	current_health = maxi(0, current_health - amount)
	_bar_t = 3.0
	_flash = 0.07
	_number(amount)
	if current_health <= 0:
		_die()
		return
	if dazed:
		_play("hurt")
		return
	# Heavy weights shrug off weak hits and keep swinging
	if stats.get("armor", false) and amount < 3:
		return
	if state != State.ATTACK or kind != "wolf":
		_enter(State.STUNNED, 0.3 if amount < 3 else 0.5)

## The boar ran into something hard
func _crash() -> void:
	dazed = true
	_kb = Vector2(-facing * 90.0, -120.0)
	velocity.x = 0.0
	_enter(State.STUNNED, 1.9)
	_sfx("stomp")
	ParticleBurst.spawn_at(get_parent(), global_position + Vector2(facing * 22.0, 0), 12, Color(0.65, 0.6, 0.55), Color.WHITE, 40.0, 140.0, 0.4, 3, 300.0)
	var p := _player()
	if p and p.global_position.distance_to(global_position) < 420.0:
		p.trigger_screen_shake(4.0, 0.2)

## Heavy weapons: longer stun, and above half a second even the big ones feel it
func stagger(time: float) -> void:
	if is_dead or dazed or (stats.get("armor", false) and time < 0.5):
		return
	_hit_done = true
	_enter(State.STUNNED, time)

func _number(amount: int) -> void:
	var l := Label.new()
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.text = str(amount)
	l.add_theme_font_size_override("font_size", 9 if amount < 3 else 12)
	l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7) if amount < 3 else Color(1.0, 0.75, 0.3))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.08))
	l.add_theme_constant_override("outline_size", 3)
	l.position = global_position + Vector2(randf_range(-8, 4), -enemy_size.y * 0.5 - 18.0)
	l.z_index = 20
	get_parent().add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14.0, 0.45).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.45).set_delay(0.15)
	tw.tween_callback(l.queue_free)

func _die() -> void:
	is_dead = true
	state = State.DEAD
	GameState.stat_add("enemies")
	collision_layer = 0
	_play("hurt")
	_sfx("enemy_die")
	ParticleBurst.spawn_at(get_parent(), global_position, 12, stats["col"], Color(1.0, 0.95, 0.75), 45.0, 140.0, 0.45, 3, 260.0)
	defeated.emit(self)
	_drop_weapon()
	queue_redraw()
	var tw := create_tween()
	tw.tween_property(_sprite, "rotation", -facing * 1.4, 0.22)
	tw.parallel().tween_property(self, "position", position + Vector2(-facing * 18.0, enemy_size.y * 0.25), 0.22)
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)

## Weapons fall nearly broken. The Brute always leaves his mace.
func _drop_weapon() -> void:
	if shade:
		return
	var id := ""
	match kind:
		"brute":
			id = "mace"
		"boar":
			WeaponPickup.spawn.call_deferred(get_parent(), position + Vector2(0, -8), Food.make("meat"))
			return
		"rogue":
			var k := randf()
			id = "short_sword" if k < 0.3 else ("axe" if k < 0.45 else "")
	if id != "":
		WeaponPickup.spawn.call_deferred(get_parent(), position + Vector2(0, -8), WeaponRegistry.make(id, false))

func _draw() -> void:
	if is_dead:
		return
	if shade:
		var k := _sprite.scale.x
		var eye := Vector2(facing * (3.0 if kind != "wolf" else 12.0) * k, enemy_size.y * 0.5 - (enemy_size.y - (8.0 if kind != "wolf" else 3.0)) * k).round()
		draw_rect(Rect2(eye, Vector2(2, 2)), Color(1.0, 0.25, 0.15))
		draw_rect(Rect2(eye + Vector2(facing * 4.0, 0), Vector2(2, 2)), Color(1.0, 0.25, 0.15))
		return
	var top := -enemy_size.y * 0.5 - 12.0
	if _bar_t > 0.0:
		draw_rect(Rect2(-13, top, 26, 4), Color(0.08, 0.05, 0.08, 0.9))
		draw_rect(Rect2(-12, top + 1, 24.0 * current_health / max_health, 2), Color(0.95, 0.35, 0.3))
	if dazed:
		for i in 3:   # stars
			var a := Time.get_ticks_msec() * 0.006 + i * TAU / 3.0
			draw_rect(Rect2((Vector2(facing * 14.0 + cos(a) * 11.0, -enemy_size.y * 0.5 - 8.0 + sin(a) * 3.0)).round(), Vector2(2, 2)), Color(1.0, 0.9, 0.4))
	if state == State.PREPARE:
		draw_rect(Rect2(-1, top - 12, 3, 6), Color(1.0, 0.85, 0.25))
		draw_rect(Rect2(-1, top - 4, 3, 2), Color(1.0, 0.85, 0.25))
