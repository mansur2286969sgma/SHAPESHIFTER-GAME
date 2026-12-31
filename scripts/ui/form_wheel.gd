class_name FormWheel
extends Control

## Radial wheel for picking any unlocked form.
## Hold F: time slows down a little and the wheel opens; the hero keeps moving.
## Pick by pointing the mouse at an animal (or anywhere in its direction), by scrolling
## the mouse wheel, or with the gamepad stick (which holds the hero still while choosing).
## Release F to transform. A quick tap of F swaps back to the previous form.
## Number keys 1-4 still transform instantly (and close the wheel).

const FormRegistryClass = preload("res://scripts/forms/form_registry.gd")
const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export var slow_mo_scale: float = 0.55
@export var wheel_radius: float = 64.0
@export var deadzone_radius: float = 12.0
@export var tap_time: float = 0.2

var is_open: bool = false
var player_ref: CharacterBody2D = null
var unlocked_forms: Array = []
var item_nodes: Array = []
var selected_index: int = -1

var _open_time: float = 0.0
var _suppress_until_release: bool = false
var _mouse_at_open: Vector2 = Vector2.ZERO
var _mouse_active: bool = false
var _last_mouse: Vector2 = Vector2.ZERO

@onready var items_container: Control = $Center/Items
@onready var center_label: Label = $Center/CenterLabel

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.quick_slots_changed.connect(func(_s): _refresh_slot_badges())
	if center_label:
		center_label.offset_left = -44.0
		center_label.offset_right = 44.0
		center_label.offset_top = -20.0
		center_label.offset_bottom = 20.0
		center_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_rebuild_wheel()

func _exit_tree() -> void:
	if is_open:
		Engine.time_scale = 1.0
		PlayerInput.locked = false

func setup_player(p: CharacterBody2D) -> void:
	player_ref = p
	_rebuild_wheel()

func _rebuild_wheel() -> void:
	if not items_container:
		return
	for c in items_container.get_children():
		c.queue_free()
	item_nodes.clear()
	unlocked_forms.clear()

	var all_forms = player_ref.available_forms if (player_ref and "available_forms" in player_ref) else FormRegistryClass.create_all_forms()
	for fid in FormRegistryClass.FORM_ORDER:
		if all_forms.has(fid):
			var f = all_forms[fid]
			if not ("unlocked" in f) or f.unlocked:
				unlocked_forms.append(f)

	var count = unlocked_forms.size()
	if count == 0:
		return

	for i in range(count):
		var form = unlocked_forms[i]
		var angle = -PI / 2.0 + (TAU * float(i) / float(count))
		var pos = Vector2(cos(angle), sin(angle)) * wheel_radius

		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(38, 40)
		panel.size = Vector2(38, 40)
		panel.position = pos - Vector2(19, 20)
		panel.pivot_offset = Vector2(19, 20)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("2a1a15", 0.94)
		sb.border_color = form.form_color.darkened(0.2)
		sb.set_border_width_all(1)
		sb.content_margin_left = 2
		sb.content_margin_right = 2
		sb.content_margin_top = 1
		sb.content_margin_bottom = 1
		panel.add_theme_stylebox_override("panel", sb)

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 0)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(vbox)

		var icon_tex := form_icon(form)
		if icon_tex:
			var icon := TextureRect.new()
			icon.texture = icon_tex
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(30, 28)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vbox.add_child(icon)
		else:
			var swatch := ColorRect.new()
			swatch.custom_minimum_size = Vector2(14, 14)
			swatch.color = form.form_color
			swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			vbox.add_child(swatch)

		var lbl := Label.new()
		lbl.name = "NameLabel"
		lbl.text = form.display_name
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 6)
		lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		lbl.add_theme_constant_override("outline_size", 2)
		vbox.add_child(lbl)

		# Quick-slot badge (top-left corner)
		var badge := Label.new()
		badge.name = "Badge"
		badge.add_theme_font_size_override("font_size", 6)
		badge.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		badge.add_theme_constant_override("outline_size", 2)
		badge.position = Vector2(2, 0)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		panel.add_child(badge)

		items_container.add_child(panel)
		item_nodes.append({"panel": panel, "label": lbl, "badge": badge, "form": form, "angle": angle, "style": sb})

	_refresh_slot_badges()

## Idle frame of a form's sprite sheet, used as its icon (shared with the HUD / loadout).
static func form_icon(f: Resource) -> Texture2D:
	var fid: String = f.form_id
	if fid == "human" and "use_female_variant" in f and f.use_female_variant:
		fid = "human_female"
	var tex = SpriteLoaderClass.load_texture_safe("res://assets/sprites/%s/idle.png" % (f.sprite_folder if f.sprite_folder != "" else fid))
	if tex == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = tex
	# only the animal itself, without the empty space around it
	at.region = Rect2(tex.get_image().get_region(Rect2i(Vector2i.ZERO, Vector2i(f.frame_size))).get_used_rect())
	return at

func _refresh_slot_badges() -> void:
	for entry in item_nodes:
		var form = entry["form"]
		var badge: Label = entry["badge"]
		var tag := ""
		for s in range(1, 5):
			if GameState.get_slot_form_id(s) == form.form_id:
				tag = str(s)
		badge.text = tag

func _process(delta: float) -> void:
	if player_ref == null or get_tree().paused:
		if is_open:
			_close_wheel(false)
		return

	var held := Input.is_action_pressed("form_wheel")
	if _suppress_until_release:
		if not held:
			_suppress_until_release = false
		return

	if held and GameState.only_form == "" and unlocked_forms.size() > 1:
		if not is_open:
			_open_wheel()
		_open_time += delta / maxf(0.05, Engine.time_scale)
		_update_selection()
	elif is_open:
		_close_wheel(true)

func _open_wheel() -> void:
	is_open = true
	visible = true
	selected_index = -1
	_open_time = 0.0
	_mouse_at_open = get_viewport().get_mouse_position()
	_last_mouse = _mouse_at_open
	_mouse_active = false
	PlayerInput.locked = false
	Engine.time_scale = slow_mo_scale
	_rebuild_wheel()
	# Snappy pop-in (runs in real time)
	var center := get_node_or_null("Center") as Control
	if center:
		center.scale = Vector2(0.7, 0.7)
		center.modulate.a = 0.0
		var tw := create_tween().set_ignore_time_scale(true).set_parallel(true)
		tw.tween_property(center, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(center, "modulate:a", 1.0, 0.06)
	_update_visuals()

## A number key while an animal is chosen puts it on that key. False = nothing chosen
func assign(slot: int) -> bool:
	if not is_open or selected_index < 0 or selected_index >= unlocked_forms.size() or not GameState.lent.is_empty():
		return false
	var id: String = unlocked_forms[selected_index].form_id
	if id == "human":
		return false
	GameState.set_quick_slot(slot, id)
	_refresh_slot_badges()
	_update_visuals()
	return true

## Close without transforming (used when a number key is pressed while the wheel is open).
func cancel_wheel() -> void:
	if is_open:
		_close_wheel(false)
	_suppress_until_release = true

func _close_wheel(apply_selection: bool) -> void:
	is_open = false
	visible = false
	PlayerInput.locked = false
	Engine.time_scale = 1.0
	if apply_selection and player_ref:
		if selected_index >= 0 and selected_index < unlocked_forms.size():
			var chosen = unlocked_forms[selected_index]
			if player_ref.has_method("request_transformation_by_id"):
				player_ref.request_transformation_by_id(chosen.form_id)
		elif _open_time <= tap_time and player_ref.has_method("swap_to_previous_form"):
			player_ref.swap_to_previous_form()
	selected_index = -1

## Mouse wheel inside the open wheel steps the selection around the ring.
func _input(event: InputEvent) -> void:
	if not is_open or unlocked_forms.is_empty():
		return
	var step := 0
	if event.is_action_pressed("form_next"):
		step = 1
	elif event.is_action_pressed("form_prev"):
		step = -1
	if step != 0:
		if selected_index < 0:
			selected_index = _current_index()
		selected_index = (selected_index + step + unlocked_forms.size()) % unlocked_forms.size()
		_mouse_active = false
		_last_mouse = get_viewport().get_mouse_position()
		get_viewport().set_input_as_handled()
		_update_visuals()

func _current_index() -> int:
	if player_ref:
		for i in unlocked_forms.size():
			if unlocked_forms[i] == player_ref.current_form:
				return i
	return 0

func _update_selection() -> void:
	if unlocked_forms.is_empty():
		return

	var dir := Vector2.ZERO
	# Gamepad stick only (WASD keeps moving the hero)
	var stick := Vector2.ZERO
	if not Input.get_connected_joypads().is_empty():
		stick = Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if stick.length() > 0.35:
		dir = stick.normalized()
		_mouse_active = false
		PlayerInput.locked = true
	else:
		var mouse_pos := get_viewport().get_mouse_position()
		if mouse_pos.distance_to(_last_mouse) > 3.0:
			_mouse_active = true
			_last_mouse = mouse_pos
		if _mouse_active:
			# Pointing right at an animal's card picks it
			var hovered := -1
			for i in range(item_nodes.size()):
				var panel: Control = item_nodes[i]["panel"]
				if panel.get_global_rect().grow(4.0).has_point(mouse_pos):
					hovered = i
			if hovered >= 0:
				selected_index = hovered
			else:
				# ...or anywhere in its direction from the wheel centre
				var center_pos := get_viewport_rect().size / 2.0
				var mouse_offset := mouse_pos - center_pos
				if mouse_offset.length() >= deadzone_radius:
					dir = mouse_offset.normalized()

	# Selection is sticky: tapping a direction and releasing it keeps the choice.
	if dir != Vector2.ZERO:
		var best_idx := -1
		var best_dot := -2.0
		for i in range(item_nodes.size()):
			var ang: float = item_nodes[i]["angle"]
			var d := dir.dot(Vector2(cos(ang), sin(ang)))
			if d > best_dot:
				best_dot = d
				best_idx = i
		selected_index = best_idx
	_update_visuals()

func _update_visuals() -> void:
	for i in range(item_nodes.size()):
		var panel: PanelContainer = item_nodes[i]["panel"]
		var sb: StyleBoxFlat = item_nodes[i]["style"]
		var form = item_nodes[i]["form"]
		var is_sel := (i == selected_index)
		var is_current: bool = player_ref != null and player_ref.current_form == form
		panel.modulate = Color(1.15, 1.15, 1.15, 1.0) if is_sel else Color(0.8, 0.8, 0.85, 0.9)
		panel.scale = Vector2(1.18, 1.18) if is_sel else Vector2.ONE
		sb.border_color = Color(1.0, 0.85, 0.35) if is_sel else (Color(0.6, 0.9, 1.0) if is_current else form.form_color.darkened(0.2))
		sb.set_border_width_all(2 if (is_sel or is_current) else 1)

	if center_label:
		if selected_index >= 0:
			var f = unlocked_forms[selected_index]
			center_label.text = "%s\n%s\n%s" % [tr(f.display_name), tr("HP %d · STR %d") % [f.max_hp, f.power], tr("Cost: %d") % int(f.stamina_cost)]
		else:
			center_label.text = Settings.format_keys(tr("Point or scroll\nrelease [Q]"))
