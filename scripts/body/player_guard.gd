class_name PlayerGuard
extends Node

## Block (Q by default): the Human raises his arms and stops hits from the front.
## Every blocked hit costs stamina; with too little left the guard breaks and the hit lands.

signal blocked()

@export var stamina_per_damage: float = 18.0
@export var move_factor: float = 0.4
## After a block the hero can't be hit again for a moment (touching an enemy hits every frame)
@export var grace_time: float = 0.45

var player: Player
var active := false
var cost := 18.0
var _grace := 0.0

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
	var sh := player.body.shell()
	move_factor = sh.block_move if sh else 0.4
	cost = sh.block_stamina if sh else stamina_per_damage

## True = the hit was stopped (or falls into the short pause after a block)
func try_block(amount: int, from_pos: Vector2, enemy: Node = null) -> bool:
	if _grace > 0.0:
		return true
	if not active:
		return false
	var side := signf(from_pos.x - player.global_position.x)
	if side != 0.0 and side != signf(player.facing_direction):
		return false   # hit from behind
	if not player.spend_stamina(cost * amount):
		active = false
		player._show_feedback(tr("Guard broken!"), Color(1.0, 0.4, 0.3))
		return false
	_grace = grace_time
	blocked.emit()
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
