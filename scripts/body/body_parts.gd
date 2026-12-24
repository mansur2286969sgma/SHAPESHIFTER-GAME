class_name BodyParts
extends Node

## Partial transformations of the Human: draws the worn parts over the hero and gives
## him their attacks and the wing glide. Lives under the Player; does nothing in animal forms.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const FRAME := Vector2i(72, 48)
const FRAME_OFFSET := Vector2(0, -8)   # the 24x32 hero frame sits at (24, 16) inside 72x48

var player: Player
var _sprites: Dictionary = {}   # "part/layer" -> Sprite2D
var _left_hand := false
var _glide_armed := false       # jump was pressed again in the air and is still held

func setup(p: Player) -> void:
	player = p
	GameState.body_changed.connect(_rebuild)
	_rebuild()

func active() -> bool:
	return player != null and player.current_form != null and player.current_form.form_id == "human"

func part_in(slot: String) -> BodyPart:
	return BodyPartRegistry.get_part(str(GameState.body_equipped.get(slot, "")))

# ------------------------------------------------------------------ looks

func _rebuild() -> void:
	for k in _sprites:
		_sprites[k].queue_free()
	_sprites.clear()
	for slot in BodyPartRegistry.SLOTS:
		var part := part_in(slot)
		if part == null:
			continue
		for layer in part.layers:
			var s := Sprite2D.new()
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.show_behind_parent = layer == "back"
			s.offset = FRAME_OFFSET
			s.visible = false
			player.anim_sprite.add_child(s)
			_sprites["%s/%s" % [part.id, layer]] = s

static func sheet(part_id: String, layer: String, anim: String) -> Texture2D:
	var path := "res://assets/sprites/body_parts/%s/%s/%s.png" % [part_id, layer, anim]
	return SpriteLoaderClass.load_texture_safe(path)

func _process(_delta: float) -> void:
	if player == null:
		return
	var on := active() and player.anim_sprite.visible
	for key in _sprites:
		var s: Sprite2D = _sprites[key]
		s.visible = on
		if not on:
			continue
		var bits: PackedStringArray = key.split("/")
		var tex := sheet(bits[0], bits[1], player.anim_sprite.animation)
		if tex == null:
			s.visible = false
			continue
		if s.texture != tex:
			s.frame = 0
			s.texture = tex
			s.hframes = maxi(1, tex.get_width() / FRAME.x)
		s.frame = mini(player.anim_sprite.frame, s.hframes - 1)
		s.flip_h = player.anim_sprite.flip_h

# ------------------------------------------------------------------ attacks

## Light attack with the worn arms. False = the Human uses his fists or the held item.
func attack_light() -> bool:
	var part := part_in("arms")
	if not active() or part == null or part.light.is_empty() or player.held_item != null:
		return false
	var a := part.light
	if player._combo_step_timer <= 0.0:
		_left_hand = false
	var anims: Array = a.get("anims", ["punch", "punch"])
	player.attack_cooldown_timer = a["cd"]
	player._play_sfx(a.get("sfx", "human_punch"))
	player._heavy_opts = {"fx": a["fx"], "anim": anims[1 if _left_hand else 0]}
	player._trigger_attack_hitbox(a["reach"], player.current_form.collider_size.y * 0.8, a["dmg"], a["name"], a["col"])
	_left_hand = not _left_hand
	return true

## Heavy move of the worn arms, or {} for the normal Human one
func heavy_move() -> Dictionary:
	var part := part_in("arms")
	if not active() or part == null or player.held_item != null:
		return {}
	return part.heavy

# ------------------------------------------------------------------ glide

## Called by the Player every physics frame of normal movement (after gravity).
func process_glide(input_axis: float, delta: float) -> void:
	var part := part_in("back")
	if not active() or part == null or not part.can_glide or player.is_on_floor() \
			or player.in_deep_water or player.in_no_fly_zone or player.is_wall_sliding:
		_glide_armed = false
		return
	# A second press in the air opens the wings (a press that became a jump does not count)
	if PlayerInput.is_action_just_pressed("jump") and player.jump_buffer_timer > 0.0:
		if player.current_stamina >= part.glide_min_stamina:
			_glide_armed = true
		else:
			player._show_feedback(tr("Wings are tired!"), Color(1.0, 0.7, 0.4))
	if not PlayerInput.is_action_pressed("jump"):
		_glide_armed = false
	if not _glide_armed or (player.velocity.y <= 0.0 and not player.in_updraft):
		return
	if not player.spend_stamina(part.glide_drain * delta):
		_glide_armed = false
		player._show_feedback(tr("Wings are tired!"), Color(1.0, 0.7, 0.4))
		return
	player.is_gliding = true
	player.velocity.y = minf(player.velocity.y, part.glide_fall_speed)
	var target := (input_axis if input_axis != 0.0 else player.facing_direction * 0.5) * part.glide_speed
	player.velocity.x = move_toward(player.velocity.x, target, 900.0 * delta)
