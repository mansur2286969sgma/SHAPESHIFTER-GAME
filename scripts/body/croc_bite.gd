class_name CrocBite
extends Node2D

## The crocodile's bite: claw, claw, then the heavy attack with empty hands.
## Ordinary enemies are caught and held for a second. A boss is too big to hold: the hero hangs on
## and chews, until the boss grabs him: press the shown key in time or get thrown.
## The Player calls start() and, while busy(), step() instead of his normal movement.

enum S { NONE, OPEN, HOLD, LATCH, GRABBED, END }

const REACH := 46.0
const DAMAGE := 2
const HOLD_TIME := 1.0
const CHEW_EVERY := 0.4
const LATCH_TIME := 1.7
const QTE_TIME := 0.95
const QTE_KEYS := ["attack", "jump", "dash", "interact"]
## A boss that has just thrown the hero off does not let him hang on again for a while
const WARY := 9.0

var player: Player
var state: S = S.NONE
var key := ""
var _t := 0.0
var _chew := 0.0
var _target: Node2D = null
var _was_mask := 0
var _wary := {}             # boss id -> seconds left
var _side := 1.0
var _bitten := false

func setup(p: Player) -> void:
	player = p
	z_index = 60

func busy() -> bool:
	return state != S.NONE

func _process(delta: float) -> void:
	for k in _wary.keys():
		_wary[k] -= delta
		if _wary[k] <= 0.0:
			_wary.erase(k)

func start() -> void:
	state = S.OPEN
	_t = 0.0
	_bitten = false
	_side = player.facing_direction
	player.velocity.x = _side * 190.0
	player.story_anim = "bite"
	player._play_sfx("tiger_cut")

func _alive(n) -> bool:
	return n != null and is_instance_valid(n) and not n.is_queued_for_deletion() and not ("is_dead" in n and n.is_dead) and not ("_tired" in n and n._tired)

## Whoever is in front of the jaws, the closest first
func _find() -> Node2D:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(REACH, 34)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, player.global_position + Vector2(_side * REACH * 0.5, -4.0))
	q.collision_mask = 0xFFFF
	q.collide_with_areas = true
	q.exclude = [player.get_rid()]
	var best: Node2D = null
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 24):
		var c = hit["collider"]
		if c is Node2D and c.has_method("take_damage") and (c.is_in_group("enemies") or c.is_in_group("boss")) and _alive(c):
			if best == null or absf(c.global_position.x - player.global_position.x) < absf(best.global_position.x - player.global_position.x):
				best = c
	return best

## Can he hang on to this boss? Shells and shadows are nothing to hold on to.
func _can_latch(b: Node2D) -> bool:
	if _wary.has(b.get_instance_id()) or ("shielded" in b and b.shielded):
		return false
	if b is CaptainBoss:
		return b._s != CaptainBoss.S.GUARD and b.is_on_floor()
	return b is StoryBoss and b.is_on_floor()

func _half(n: Node2D) -> float:
	return n.enemy_size.x * 0.5 if "enemy_size" in n else 12.0

func _freeze(on: bool) -> void:
	if _target != null and is_instance_valid(_target):
		_target.set_physics_process(not on)

func step(delta: float) -> void:
	_t += delta
	player.velocity.y = minf(player.velocity.y + 1100.0 * delta, 600.0)
	match state:
		S.OPEN:
			player.velocity.x = move_toward(player.velocity.x, 0.0, 500.0 * delta)
			if _t > 0.13 and not _bitten:
				_bitten = true
				_snap()
			elif _t > 0.32:
				_finish(0.12)
		S.HOLD:
			player.velocity.x = 0.0
			if not _alive(_target):
				_finish(0.1)
			else:
				if _target is CharacterBody2D:      # pull him to the teeth, walls permitting
					var want := player.global_position.x + _side * (22.0 + _half(_target))
					(_target as CharacterBody2D).move_and_collide(Vector2(clampf(want - _target.global_position.x, -3.0, 3.0), 0))
				_chewing(delta)
				var throws: bool = WizardTree.has("croc_3") and _alive(_target) and ((_t > 0.15 and (PlayerInput.is_action_just_pressed("attack") or PlayerInput.is_action_just_pressed("dive_attack"))) or int(_target.get("current_health")) <= 1)
				if throws or _alive(_target) and _t >= HOLD_TIME * (2.0 if WizardTree.has("croc_2") else 1.0):
					_let_go()
		S.LATCH:
			_hang()
			if not _alive(_target):
				_finish(0.1)
			else:
				_chewing(delta)
				if _alive(_target) and _t >= LATCH_TIME * (1.5 if WizardTree.has("croc_2") else 1.0):
					_grabbed()
		S.GRABBED:
			_hang()
			if not _alive(_target):
				_finish(0.1)
			else:
				_target.global_position.x += sin(_t * 60.0) * 0.6
				_ask()
		S.END:
			player.velocity.x = move_toward(player.velocity.x, 0.0, 900.0 * delta)
			if _t > 0.0:
				_over()
	if state not in [S.LATCH, S.GRABBED]:
		player.move_and_slide()
	queue_redraw()

func _snap() -> void:
	player._play_sfx("attack_hit")
	var mouth := player.global_position + Vector2(_side * 30.0, -8.0)
	ParticleBurst.spawn_at(player.get_parent(), mouth, 6, Color(1.0, 0.98, 0.9), Color(0.55, 0.75, 0.35), 30.0, 110.0, 0.25, 2, 160.0)
	_target = _find()
	if _target == null:
		return
	var boss := _target.is_in_group("boss")
	player.trigger_hitstop(0.07)
	player.trigger_screen_shake(player.screen_shake_intensity * 0.6, 0.12)
	player._register_style_hit(true, true)
	var latch := boss and _can_latch(_target)
	_target.take_damage(DAMAGE if not boss or latch else DAMAGE + 1, "Crocodile Bite")
	if not _alive(_target) or (boss and not latch):
		_target = null
		return
	state = S.LATCH if latch else S.HOLD
	_t = 0.0
	_chew = CHEW_EVERY
	player.story_anim = "bite_hold"
	_freeze(true)
	if _target.has_method("play"):
		_target.play("hurt")
	elif _target.has_method("_play"):
		_target._play("hurt")
	if latch:
		player.invuln_timer = maxf(player.invuln_timer, LATCH_TIME * 1.5 + QTE_TIME + 0.2)

func _hang() -> void:
	player.velocity = Vector2.ZERO
	if _target != null and is_instance_valid(_target):
		player.global_position.x = move_toward(player.global_position.x, _target.global_position.x - _side * (_half(_target) + 12.0), 4.0)

func _chewing(delta: float) -> void:
	_chew -= delta
	if _chew > 0.0:
		return
	_chew = CHEW_EVERY
	player._play_sfx("attack_hit")
	player.trigger_screen_shake(player.screen_shake_intensity * 0.3, 0.08)
	_target.take_damage(1, "Crocodile Chew")
	_freeze(true)

func _let_go() -> void:
	var f := _target
	_freeze(false)
	_target = null
	if WizardTree.has("croc_3"):
		_throw(f)
	elif f.has_method("apply_knockback"):
		f.apply_knockback(Vector2(_side * 150.0, -120.0))
	if f.has_method("stagger"):
		f.stagger(0.6)
	_finish(0.12)

## He flies and takes the others with him
func _throw(f: Node2D) -> void:
	var room := player.get_parent()
	player._play_sfx("bear_smash")
	player.trigger_screen_shake(player.screen_shake_intensity * 0.8, 0.15)
	if f.has_method("apply_knockback"):
		f.apply_knockback(Vector2(_side * 520.0, -230.0))
	for i in 5:
		get_tree().create_timer(0.06 + i * 0.08, false, true).timeout.connect(func():
			if not is_instance_valid(f) or not is_instance_valid(room):
				return
			for e in room.get_tree().get_nodes_in_group("enemies"):
				if e != f and _alive(e) and not e.has_meta("bowled") and e.global_position.distance_to(f.global_position) < 40.0:
					e.set_meta("bowled", true)
					room.get_tree().create_timer(0.8, false).timeout.connect(func():
						if is_instance_valid(e):
							e.remove_meta("bowled"))
					e.take_damage(3, "Throw")
					if is_instance_valid(e) and e.has_method("apply_knockback") and not e.is_in_group("boss"):
						e.apply_knockback(Vector2(_side * 260.0, -180.0)))
	get_tree().create_timer(0.45, false, true).timeout.connect(func():
		if _alive(f):
			f.take_damage(3, "Throw"))

# ------------------------------------------------------------------ the boss answers

func _grabbed() -> void:
	state = S.GRABBED
	_t = 0.0
	key = QTE_KEYS.pick_random()
	player.story_anim = "hurt"
	player._play_sfx("yeti_roar")
	player.trigger_screen_shake(player.screen_shake_intensity, 0.25)

func _ask() -> void:
	if get_tree().paused:
		return
	for a in QTE_KEYS:
		if PlayerInput.is_action_just_pressed(a):
			_answer(a == key)
			return
	if _t >= QTE_TIME:
		_answer(false)

func _answer(right: bool) -> void:
	var b := _target
	_wary[b.get_instance_id()] = WARY
	_freeze(false)
	_target = null
	if right:
		player.invuln_timer = maxf(player.invuln_timer, 0.6)
		player.velocity = Vector2(-_side * 260.0, -330.0)
		player._show_feedback(tr("Slipped away!"), Color(0.7, 1.0, 0.7))
		player._play_sfx("jump")
		if b.has_method("stagger"):
			b.stagger(0.5)
		_finish(0.05)
	else:
		_over()
		player.invuln_timer = 0.0
		player.guard.active = false
		player.take_enemy_hit(1, b.global_position, b.boss_name if "boss_name" in b else "Boss")
		player.velocity = Vector2(-_side * 430.0, -300.0)
		player._show_feedback(tr("Thrown!"), Color(1.0, 0.5, 0.4))

func _finish(rest: float) -> void:
	state = S.END
	_t = -rest
	key = ""

func _over() -> void:
	_freeze(false)
	_target = null
	state = S.NONE
	key = ""
	player.story_anim = ""
	player.attack_cooldown_timer = 0.15
	queue_redraw()

## Hurt, transformed, dead or gone: whoever was caught is free again
func cancel() -> void:
	if state != S.NONE:
		_over()

func _exit_tree() -> void:
	_freeze(false)

func _draw() -> void:
	if state != S.GRABBED:
		return
	var up := Vector2(-20, -74 + roundf(sin(_t * 30.0)))
	draw_texture_rect(UIStyle.tex("button_on"), Rect2(up, Vector2(40, 22)), false)
	UIStyle.draw_text(self, up + Vector2(0, 16), Settings.binding_text(key), 12, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 40.0)
	draw_rect(Rect2(up + Vector2(0, 25), Vector2(40, 5)), UIStyle.DARK)
	draw_rect(Rect2(up + Vector2(1, 26), Vector2(roundf(38.0 * clampf(1.0 - _t / QTE_TIME, 0.0, 1.0)), 3)), Color("ffb347"))
