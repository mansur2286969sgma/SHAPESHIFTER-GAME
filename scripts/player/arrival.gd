class_name Arrival
extends RefCounted

## Every animal arrives with a strike of its own. It happens when an enemy is near at the moment
## of the change; after a hit or a parry the change is free (Player._cancel_window), so animals
## can follow one another without a pause. The same animal has to rest a little between its strikes.

const REST := 1.5
const NEAR := Vector2(130, 110)

var fox := false                     # the fox flies through: its dash hurts
var _p: Player
var _rest := {}

func _init(player: Player) -> void:
	_p = player

func tick(delta: float) -> void:
	for k in _rest.keys():
		_rest[k] -= delta
		if _rest[k] <= 0.0:
			_rest.erase(k)
	if fox and not _p.is_dashing:
		fox = false

func _enemies() -> Array:
	return _p.get_tree().get_nodes_in_group("enemies").filter(func(e):
		return e is Node2D and e.has_method("take_damage") and not ("is_dead" in e and e.is_dead) and not ("tame" in e and e.tame) and not e is SpiritStone)

func nearest(range_ := NEAR) -> Node2D:
	var best: Node2D = null
	for e in _enemies():
		var d: Vector2 = (e.global_position - _p.global_position).abs()
		var w: float = e.enemy_size.x * 0.5 if "enemy_size" in e else 10.0
		if d.x < range_.x + w and d.y < range_.y and (best == null or d.x < absf(best.global_position.x - _p.global_position.x)):
			best = e
	return best

## True = the animal struck
func strike(id: String) -> bool:
	if _rest.has(id) or _p.weak or (_p.beast and _p.beast.wild) or _p.is_transform_intro:
		return false
	var foe := nearest()
	if foe == null:
		return false
	_rest[id] = REST
	var side := signf(foe.global_position.x - _p.global_position.x)
	if side != 0.0:
		_p.facing_direction = side
		_p.update_facing_visuals()
	_p.attack_cooldown_timer = 0.0
	_p.invuln_timer = maxf(_p.invuln_timer, 0.25)
	call("_" + id if has_method("_" + id) else "_human")
	return true

func _fx(kind: String, at: Vector2, r: float, col: Color, dur := 0.26) -> void:
	SlashFX.spawn(_p.get_parent(), _p.global_position + at, _p.facing_direction, r, col, kind, dur)

func _pose(anim: String, t := 0.26) -> void:
	_p._anim_attack_timer = t
	_p._anim_attack_name = anim

## Everybody in the box is hit; `throw` is where they fly
func _hit(at: Vector2, size: Vector2, dmg: int, throw: Vector2, title: String, stun := 0.0) -> int:
	var n := 0
	var c := _p.global_position + at
	for e in _enemies():
		var half: Vector2 = (e.enemy_size if "enemy_size" in e else Vector2(20, 30)) * 0.5
		var mid: Vector2 = e.global_position
		if e is StaticBody2D and half.y > 30.0 and not e is StoneGiant.Fist:      # things that stand on their lower edge
			mid.y -= half.y
		var d := (mid - c).abs()
		if d.x > size.x * 0.5 + half.x or d.y > size.y * 0.5 + half.y:
			continue
		n += 1
		e.take_damage(maxi(1, roundi(dmg * _p.STYLE_DAMAGE_MULT[_p.style_rank()])), title)
		if not is_instance_valid(e):
			continue
		if e.has_method("apply_knockback") and not e.is_in_group("boss"):
			e.apply_knockback(throw)
		if stun > 0.0 and e.has_method("stagger"):
			e.stagger(stun)
	if n > 0:
		_p.trigger_hitstop(0.07)
		_p.trigger_screen_shake(5.0, 0.18)
		_p._play_sfx("attack_hit")
		_p._register_style_hit(false, true)
		Settings.rumble(0.3, 0.4, 0.12)
	return n

# ------------------------------------------------------------------ one for each

## Comes down from above
func _bear() -> void:
	_pose("smash", 0.4)
	_fx("ground", Vector2(0, 20), 70.0, Color(0.95, 0.65, 0.35))
	if _p.is_on_floor():
		_p.velocity.y = -250.0
		_p.get_tree().create_timer(0.13, false, true).timeout.connect(func():
			if is_instance_valid(_p) and _p.current_form.form_id == "bear" and not _p.is_on_floor():
				_p._start_slam())
	else:
		_p._start_slam()

## Flies right through
func _fox() -> void:
	fox = true
	_p.air_dashes_used = 0
	_p.dash_cooldown_timer = 0.0
	_p.perform_fox_dash()
	_fx("thrust", Vector2(_p.facing_direction * 20.0, 0), 44.0, Color(1.0, 0.62, 0.3))

## Takes them up into the air
func _bird() -> void:
	_pose("attack")
	_p.velocity = Vector2(_p.facing_direction * 90.0, -360.0)
	_p.refill_air_actions()
	_fx("upper", Vector2(_p.facing_direction * 14.0, 0), 46.0, Color(1.0, 0.95, 0.7))
	_hit(Vector2(_p.facing_direction * 28.0, 6), Vector2(84, 74), 2, Vector2(_p.facing_direction * 40.0, -430.0), "Talons", 0.9)

## A leap and two claws
func _tiger() -> void:
	_pose("cut", 0.34)
	_p.velocity = Vector2(_p.facing_direction * 400.0, -120.0)
	_p._play_sfx("tiger_cut")
	for i in 2:
		_p.get_tree().create_timer(0.05 + i * 0.14, false, true).timeout.connect(func():
			if is_instance_valid(_p) and _p.current_form.form_id == "tiger":
				_fx("claws" if i == 0 else "claws_up", Vector2(_p.facing_direction * 22.0, -2), 40.0, Color(1.0, 0.78, 0.35))
				_hit(Vector2(_p.facing_direction * 26.0, 0), Vector2(76, 52), 2, Vector2(_p.facing_direction * (60.0 if i == 0 else 260.0), -60.0 if i == 0 else -170.0), "Pounce", 0.5))

## Spins round and jumps off
func _squirrel() -> void:
	_pose("attack", 0.3)
	_fx("spin", Vector2.ZERO, 42.0, Color(0.95, 0.82, 0.6))
	_hit(Vector2.ZERO, Vector2(96, 54), 2, Vector2(0, -120.0), "Whirl", 0.6)
	_p.velocity.y = -340.0
	_p.refill_air_actions()

## Out of the ground under their feet
func _mole() -> void:
	_pose("attack", 0.32)
	var feet := _p.global_position + Vector2(_p.facing_direction * 26.0, _p.current_form.collider_size.y * 0.5)
	ParticleBurst.spawn_at(_p.get_parent(), feet, 26, Color("7a5236"), Color("a8794f"), 60.0, 240.0, 0.7, 4, 420.0, Vector2.UP, 90.0)
	_p._play_sfx("mole_dig")
	_fx("upper", Vector2(_p.facing_direction * 18.0, -8), 48.0, Color(0.9, 0.72, 0.5))
	_hit(Vector2(_p.facing_direction * 30.0, -14), Vector2(80, 76), 3, Vector2(_p.facing_direction * 30.0, -400.0), "Molehill", 0.9)

## In the water a ram, on land a slap with the tail
func _fish() -> void:
	_pose("attack")
	if _p.swim.active:
		_p.swim.ram()
		return
	_p._play_sfx("fish_splash")
	ParticleBurst.spawn_at(_p.get_parent(), _p.global_position, 22, Color("8fd4ff"), Color.WHITE, 50.0, 200.0, 0.6, 3, 300.0)
	_fx("spin", Vector2.ZERO, 44.0, Color(0.55, 0.9, 1.0))
	_hit(Vector2(_p.facing_direction * 14.0, 0), Vector2(96, 50), 2, Vector2(_p.facing_direction * 380.0, -150.0), "Tail Slap", 0.5)
	_p.velocity.y = -240.0

## Back to the man: a step in and a blow that stuns
func _human() -> void:
	_pose("punch", 0.24)
	_p.velocity.x = _p.facing_direction * 260.0
	_fx("heavy", Vector2(_p.facing_direction * 12.0, -2), 46.0, Color(0.75, 0.92, 1.0))
	_hit(Vector2(_p.facing_direction * 26.0, 0), Vector2(72, 50), 2, Vector2(_p.facing_direction * 120.0, -60.0), "Shoulder", 1.0)

func _dragon() -> void: pass
