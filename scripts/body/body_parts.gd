class_name BodyParts
extends Node

## Partial transformations of the Human. A part only exists while it is used: claws burst
## out for a strike, wings open for a glide, then the hero looks like a normal man again.
## Which animations a part has sheets for decides when it shows. Lives under the Player; does nothing in animal forms.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const FRAME := Vector2i(80, 56)
const FRAME_OFFSET := Vector2(0, -6)   # the 40x44 hero frame sits at (20, 12) inside 80x56
const VANISH := 0.14

var player: Player
var _sprites: Dictionary = {}   # "part/layer" -> Sprite2D
var _fade: Dictionary = {}      # part id -> 0..1, how much of the part is grown
var _left_hand := false
var claw_hits := 0              # light attacks in this string: two of them open the way to a bite
var _glide_armed := false       # jump was pressed again in the air and is still held

func setup(p: Player) -> void:
	player = p
	GameState.body_changed.connect(_rebuild)
	_rebuild()

func active() -> bool:
	return player != null and not player.weak and player.current_form != null and player.current_form.form_id == "human"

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

func _process(delta: float) -> void:
	if player == null:
		return
	var on := active() and player.anim_sprite.visible
	var anim: String = player.anim_sprite.animation
	var used := {}
	for key in _sprites:
		var bits: PackedStringArray = key.split("/")
		var s: Sprite2D = _sprites[key]
		var tex: Texture2D = sheet(bits[0], bits[1], anim) if on and _has_sheet(bits[0], bits[1], anim) else null
		if tex != null:
			used[bits[0]] = true
			if s.texture != tex:
				s.frame = 0
				s.texture = tex
				s.hframes = maxi(1, tex.get_width() / FRAME.x)
			s.frame = mini(player.anim_sprite.frame, s.hframes - 1)
		s.flip_h = player.anim_sprite.flip_h
	for key in _sprites:
		var id: String = key.get_slice("/", 0)
		var s: Sprite2D = _sprites[key]
		s.visible = on and s.texture != null and float(_fade.get(id, 0.0)) > 0.0 and (used.has(id) or id == "eagle_wings")
	for slot in BodyPartRegistry.SLOTS:
		var part := part_in(slot)
		if part == null:
			continue
		var was: float = _fade.get(part.id, 0.0)
		# the claws grow inside their own frames; the wings unfold and fold here
		var step := delta / (VANISH if not used.has(part.id) else 0.1)
		var now := move_toward(was, 1.0 if used.has(part.id) else 0.0, step)
		if not part.can_glide:
			now = 1.0 if used.has(part.id) else 0.0
		if was <= 0.0 and now > 0.0:
			_burst(part)
		_fade[part.id] = now
		if part.can_glide:
			for layer in part.layers:
				var s: Sprite2D = _sprites.get("%s/%s" % [part.id, layer])
				if s:
					s.scale = Vector2(lerpf(0.25, 1.0, now), lerpf(0.5, 1.0, now))
					s.modulate.a = minf(1.0, now * 2.0)

static var _known: Dictionary = {}

static func _has_sheet(part_id: String, layer: String, anim: String) -> bool:
	var path := "res://assets/sprites/body_parts/%s/%s/%s.png" % [part_id, layer, anim]
	if not _known.has(path):
		_known[path] = ResourceLoader.exists(path) or FileAccess.file_exists(path)
	return _known[path]

## A little puff of fur or feathers when the part appears
func _burst(part: BodyPart) -> void:
	if player.get_parent():
		ParticleBurst.spawn_at(player.get_parent(), player.global_position + Vector2(player.facing_direction * (8.0 if part.slot == "arms" else -4.0), -4.0),
			4 if part.slot == "arms" else 9, part.color, part.color.lightened(0.5), 20.0, 70.0, 0.3, 2, 60.0)

# ------------------------------------------------------------------ attacks

## Light attack with the worn arms. False = the Human uses his fists or the held item.
func attack_light() -> bool:
	var part := part_in("arms")
	if not active() or part == null or part.light.is_empty() or player.held_item != null or player.weapons.armed():
		return false
	var a := part.light
	if player._combo_step_timer <= 0.0:
		_left_hand = false
		claw_hits = 0
	var anims: Array = a.get("anims", ["punch", "punch"])
	player.attack_cooldown_timer = a["cd"]
	player._play_sfx(a.get("sfx", "human_punch"))
	player._heavy_opts = {"fx": a["fx"], "anim": anims[1 if _left_hand else 0]}
	player._trigger_attack_hitbox(a["reach"], player.current_form.collider_size.y * 0.8, a["dmg"], a["name"], a["col"])
	_left_hand = not _left_hand
	claw_hits += 1
	return true

## Heavy move of the worn arms, or {} for the normal Human one
func heavy_move() -> Dictionary:
	var part := part_in("arms")
	if not active() or part == null or player.held_item != null:
		return {}
	return part.heavy

## Claw, claw, bite. True = the jaws are on their way.
func try_bite() -> bool:
	var part := part_in("head")
	if not active() or part == null or not part.can_bite or player.held_item != null or player.weapons.armed():
		return false
	if claw_hits < 2 or player._combo_step_timer <= 0.0 or not player.is_on_floor() or player.in_deep_water:
		return false
	claw_hits = 0
	_burst(part)
	player.bite.start()
	return true

## The shell he wears, or null
func shell() -> BodyPart:
	var part := part_in("shell")
	return part if active() and part != null and part.is_shell else null

# ------------------------------------------------------------------ glide

## The second jump: whoever keeps holding the key opens the wings on the way down
func ready_to_glide() -> void:
	var part := part_in("back")
	if active() and part != null and part.can_glide and player.current_stamina >= part.glide_min_stamina:
		_glide_armed = true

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
	if not player.spend_stamina(part.glide_drain * (0.6 if WizardTree.has("eagle_1") else 1.0) * delta):
		_glide_armed = false
		player._show_feedback(tr("Wings are tired!"), Color(1.0, 0.7, 0.4))
		return
	player.is_gliding = true
	player.velocity.y = minf(player.velocity.y, part.glide_fall_speed)
	if player.in_updraft:            # warm air is stronger than the weight of a man
		player.velocity.y = move_toward(player.velocity.y, -165.0, 2800.0 * delta)
	var target := (input_axis if input_axis != 0.0 else player.facing_direction * 0.5) * part.glide_speed
	player.velocity.x = move_toward(player.velocity.x, target, 900.0 * delta)
