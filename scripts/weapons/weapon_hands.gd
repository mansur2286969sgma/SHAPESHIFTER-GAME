class_name WeaponHands
extends Node

## The weapon in the Human's hands: draws it, swings it, wears it out.
## Keys 1-3 draw a slot, the same key again puts the weapon away (then claws or fists work).
## With a weapon in hand he fights only with it. The slots themselves live in GameState.

signal changed()

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const FRAME := Vector2i(120, 100)
const FRAME_OFFSET := Vector2(0, -12)   # the 40x44 hero frame sits at (40, 40) inside 120x100

var player: Player
## Drawn slot 0-2, or -1
var active := -1

var _sprite: Sprite2D
var _step := 0
var _token := 0
var _counted := true       # this swing has already worn the weapon
var _stun := 0.0
var _shake := 0.0

func setup(p: Player) -> void:
	player = p
	_sprite = Sprite2D.new()
	_sprite.name = "Weapon"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = FRAME_OFFSET
	_sprite.visible = false
	player.anim_sprite.add_child(_sprite)
	GameState.weapons_changed.connect(func():
		if active >= 0 and GameState.weapon_slots[active].is_empty():
			active = -1
		changed.emit())

func current() -> Dictionary:
	return GameState.weapon_slots[active] if active >= 0 else {}

func data() -> Dictionary:
	return WeaponRegistry.get_data(str(current().get("id", "")))

## True while the Human holds a weapon
func armed() -> bool:
	return active >= 0 and not player.weak and player.current_form != null and player.current_form.form_id == "human"

func update() -> void:
	for i in 3:
		if PlayerInput.is_action_just_pressed("weapon_%d" % (i + 1)):
			toggle(i)

func toggle(slot: int) -> void:
	if player.weak or player.is_transform_intro:
		return
	if GameState.weapon_slots[slot].is_empty():
		player._show_feedback(tr("Empty slot"), Color(0.7, 0.72, 0.8))
		return
	if Food.is_food(GameState.weapon_slots[slot]):
		if Food.eat(player, GameState.weapon_slots[slot]["id"]):
			GameState.set_weapon(slot, {})
		return
	var human: bool = player.current_form.form_id == "human"
	if human and active == slot:
		active = -1
	else:
		if not human:
			player.request_transformation_by_id("human")
			if player.current_form.form_id != "human":
				return
		active = slot
		if player.held_item != null:   # hands are full: the stick or stone falls
			player.held_item.on_drop(player.global_position + Vector2(player.facing_direction * 24.0, 0.0))
			player.held_item = null
			player.update_held_item_visual()
	_token += 1
	_step = 0
	player._play_sfx("human_pickup")
	changed.emit()

func put_away() -> void:
	if active >= 0:
		active = -1
		_token += 1
		changed.emit()

## Take a weapon from the ground or a chest. Returns what had to be dropped for it ({} = nothing).
func take(w: Dictionary) -> Dictionary:
	var slots: Array = GameState.weapon_slots
	var at := -1
	for i in 3:
		if slots[i].is_empty():
			at = i
			break
	var dropped := {}
	if at < 0:
		at = active if active >= 0 else 0
		if active < 0:   # rather put down the meat than a weapon
			for i in 3:
				if Food.is_food(slots[i]):
					at = i
		dropped = slots[at]
	GameState.set_weapon(at, w)
	if player.current_form.form_id == "human" and not player.weak:
		active = at
	player._show_feedback(tr(WeaponRegistry.get_data(w["id"])["name"]), WeaponRegistry.get_data(w["id"])["color"])
	changed.emit()
	return dropped

# ------------------------------------------------------------------ swings

func attack_light() -> bool:
	if not armed() or data().is_empty():
		return false
	var moves: Array = data()["light"]
	if player._combo_step_timer <= 0.0:
		_step = 0
	_swing(moves[_step % moves.size()], "L")
	_step += 1
	return true

func attack_heavy() -> bool:
	if not armed() or data().is_empty():
		return false
	_swing(data()["heavy"], "H")
	return true

func _swing(m: Dictionary, kind: String) -> void:
	_token += 1
	var token := _token
	player.attack_cooldown_timer = m["cd"]
	# the animation starts with the wind-up; the blow lands inside it
	player._anim_attack_name = m["anim"]
	player._anim_attack_timer = m["time"]
	player.restart_anim(m["anim"], m["time"])
	player._play_sfx("human_throw" if kind == "H" else "human_punch")
	get_tree().create_timer(m["windup"], false, true).timeout.connect(func():
		if token != _token or not armed() or data().is_empty():
			return
		_counted = false
		_stun = m.get("stun", 0.0)
		_shake = m.get("shake", 0.0)
		player._next_kind = kind
		player._heavy_opts = {"fx": m["fx"], "lunge": m["lunge"], "both_sides": m.get("both_sides", false), "launch": m.get("launch", false), "weapon": true}
		if m.has("active"):
			player._heavy_opts["active"] = m["active"]
		var cd: float = player.attack_cooldown_timer
		player._trigger_attack_hitbox(m["reach"], player.current_form.collider_size.y * float(m["h"]), m["dmg"], m.get("name", data()["name"]), data()["color"])
		player.attack_cooldown_timer = maxf(cd, player.attack_cooldown_timer)
		# slow weapons get a longer moment to go on with the string
		player._combo_step_timer = maxf(player._combo_step_timer, float(m["cd"]) + 0.4)
		if _shake > 0.0 and player.is_on_floor():
			player.trigger_screen_shake(_shake, 0.2)
			player._spawn_dust_puff(8)
	)

## A swing found somebody (called by the Player)
func on_hit(body: Node) -> void:
	if not armed():
		return
	if _stun > 0.0 and body.has_method("stagger"):
		body.stagger(_stun)
	if _counted:
		return
	_counted = true
	var w := current()
	w["left"] = int(w["left"]) - 1
	if int(w["left"]) <= 0:
		_break(w)
	else:
		if int(w["left"]) == 3:
			player._show_feedback(tr("It's about to break!"), Color(1.0, 0.7, 0.4))
		changed.emit()

func _break(w: Dictionary) -> void:
	var d := WeaponRegistry.get_data(w["id"])
	var slot := active
	active = -1
	GameState.set_weapon(slot, {})
	player._show_feedback(tr("%s broke!") % tr(d["name"]), Color(1.0, 0.45, 0.35))
	player._play_sfx("ice_break")
	if player.get_parent():
		ParticleBurst.spawn_at(player.get_parent(), player.global_position + Vector2(player.facing_direction * 18.0, -6.0), 16, d["color"], Color(0.5, 0.35, 0.25), 50.0, 170.0, 0.5, 3, 320.0)

# ------------------------------------------------------------------ looks

func _process(_delta: float) -> void:
	if player == null:
		return
	var tex: Texture2D = null
	if armed():
		tex = _sheet(str(current().get("id", "")), player.anim_sprite.animation)
	_sprite.visible = tex != null and player.anim_sprite.visible
	if tex == null:
		return
	if _sprite.texture != tex:
		_sprite.frame = 0
		_sprite.texture = tex
		_sprite.hframes = maxi(1, tex.get_width() / FRAME.x)
	_sprite.frame = mini(player.anim_sprite.frame, _sprite.hframes - 1)
	_sprite.flip_h = player.anim_sprite.flip_h

static var _known: Dictionary = {}

static func _sheet(id: String, anim: String) -> Texture2D:
	var path := "res://assets/sprites/weapons/%s/%s.png" % [id, anim]
	if not _known.has(path):
		_known[path] = ResourceLoader.exists(path) or FileAccess.file_exists(path)
	return SpriteLoaderClass.load_texture_safe(path) if _known[path] else null
