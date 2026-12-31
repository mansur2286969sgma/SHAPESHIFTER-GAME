class_name PlayerGuard
extends Node

## Block (Q by default): the Human raises his arms and stops hits from the front.
## Every blocked hit costs stamina; with too little left the guard breaks and the hit lands.

signal blocked()
signal parried(enemy: Node)

## Block at the very last moment: the hit costs nothing, the enemy is open, time holds its breath.
## Pressing the key again and again does not help: the hands need a moment to rest.
const PERFECT := 0.2
const SPAM_REST := 0.28

@export var stamina_per_damage: float = 18.0
@export var move_factor: float = 0.4
## After a block the hero can't be hit again for a moment (touching an enemy hits every frame)
@export var grace_time: float = 0.45

var player: Player
var active := false
var cost := 18.0
var _grace := 0.0
var _held := 9.0                  # how long the key has been down
var _rest := 9.0                  # how long it had been up
var _parry_frame := -10

func setup(p: Player) -> void:
	player = p

func _can_guard() -> bool:
	return not player.weak and player.current_form != null and player.current_form.form_id == "human" \
		and not player.is_dashing and not player.is_gliding and not player.in_deep_water \
		and not player._grappling and not player.is_transform_intro and player._anim_attack_timer <= 0.0

## Called by the Player at the start of every physics frame
func update(delta: float) -> void:
	_grace = maxf(0.0, _grace - delta)
	active = PlayerInput.is_action_pressed("block") and _can_guard()
	if PlayerInput.is_action_just_pressed("block"):
		_held = 0.0 if _rest > SPAM_REST else 9.0
		_rest = 0.0
	elif PlayerInput.is_action_pressed("block"):
		_held += delta
	else:
		_rest += delta
	var sh := player.body.shell()
	move_factor = sh.block_move if sh else 0.4
	cost = sh.block_stamina if sh else stamina_per_damage

## True = the hit was stopped (or falls into the short pause after a block)
func try_block(amount: int, from_pos: Vector2, enemy: Node = null) -> bool:
	if _grace > 0.0:
		return true
	if not active:
		return false
	if _held <= PERFECT:
		_parry(from_pos, enemy)
		return true
	var side := signf(from_pos.x - player.global_position.x)
	if side != 0.0 and side != signf(player.facing_direction):
		return false   # hit from behind
	if not player.spend_stamina(cost * amount):
		active = false
		player._show_feedback(tr("Guard broken!"), Color(1.0, 0.4, 0.3))
		return false
	_grace = grace_time
	blocked.emit()
	var level := player.get_parent() as StoryLevel
	if level:
		level._hint("Block at the very last moment: a parry. The enemy is open and the change is free.", func(): return just_parried(60))
	player.velocity.x = -player.facing_direction * (130.0 if player.body.shell() == null else 30.0)
	if enemy != null and enemy.has_method("on_blocked"):
		enemy.on_blocked()   # the attacker staggers: a chance to strike back
	if enemy != null and player.body.shell() != null and WizardTree.has("turtle_2") and enemy.has_method("take_damage"):
		enemy.take_damage(2, "Spikes")
	player._show_feedback(tr("BLOCK"), Color(0.6, 0.9, 1.0))
	player._play_sfx("attack_hit")
	player.trigger_hitstop(0.05)
	player.trigger_screen_shake(player.screen_shake_intensity * 0.4, 0.1)
	if player.get_parent():
		ShockRing.spawn(player.get_parent(), player.global_position + Vector2(player.facing_direction * 14.0, -4.0), Color(0.6, 0.9, 1.0), 16.0, 0.18, 2.0)
	return true

## Was a hit parried right now? Arrows and fists ask this after they have struck
func just_parried(frames := 2) -> bool:
	return Engine.get_physics_frames() - _parry_frame <= frames

func _parry(from_pos: Vector2, enemy: Node) -> void:
	_parry_frame = Engine.get_physics_frames()
	_grace = 0.5
	var side := signf(from_pos.x - player.global_position.x)
	if side != 0.0:
		player.facing_direction = side
		player.update_facing_visuals()
	player.velocity.x = -player.facing_direction * 40.0
	player.current_stamina = minf(player.max_stamina, player.current_stamina + 25.0)
	player.stamina_changed.emit(player.current_stamina, player.max_stamina)
	if enemy != null and is_instance_valid(enemy):
		if enemy.has_method("on_parried"):
			enemy.on_parried()
		elif enemy.has_method("on_blocked"):
			enemy.on_blocked()
	player.open_riposte()
	player._show_feedback(tr("PARRY!"), Color(1.0, 0.95, 0.6))
	player._play_sfx("worm_clang")
	player._play_sfx("refund")
	player.trigger_hitstop(0.11)
	player.slow(0.32)
	player.trigger_screen_shake(player.screen_shake_intensity, 0.16)
	Settings.rumble(0.5, 0.7, 0.18)
	if player.get_parent():
		var at := player.global_position + Vector2(player.facing_direction * 16.0, -6.0)
		ShockRing.spawn(player.get_parent(), at, Color(1.0, 0.95, 0.6), 46.0, 0.35, 4.0)
		ShockRing.spawn(player.get_parent(), at, Color.WHITE, 22.0, 0.2, 2.0)
		ParticleBurst.spawn_at(player.get_parent(), at, 18, Color("ffe9a0"), Color.WHITE, 90.0, 260.0, 0.35, 2, 200.0)
	GameState.stat_add("parries")
	parried.emit(enemy)
