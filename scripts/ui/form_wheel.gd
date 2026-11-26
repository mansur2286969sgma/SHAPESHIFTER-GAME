class_name FormWheel
extends Control

## Radial wheel for selecting any unlocked form and assigning quick-slots 1-4.
## Holding Q slows time and opens the wheel; releasing Q transforms into the hovered form.

const FormRegistryClass = preload("res://scripts/forms/form_registry.gd")

@export var slow_mo_scale: float = 0.15
@export var wheel_radius: float = 130.0
@export var deadzone_radius: float = 24.0

var is_open: bool = false
var player_ref: CharacterBody2D = null
var unlocked_forms: Array = []
var item_nodes: Array = []
var selected_index: int = -1

@onready var items_container: Control = $Center/Items
@onready var center_label: Label = $Center/CenterLabel

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.quick_slots_changed.connect(func(_s): _refresh_slot_badges())
	_rebuild_wheel()

func _exit_tree() -> void:
	if is_open:
		Engine.time_scale = 1.0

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
		
		var panel = PanelContainer.new()
		panel.custom_minimum_size = Vector2(68, 56)
		panel.position = pos - Vector2(34, 28)
		
		var vbox = VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		panel.add_child(vbox)
		
		var swatch = ColorRect.new()
		swatch.custom_minimum_size = Vector2(24, 24)
		swatch.color = form.form_color
		swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(swatch)
		
		var lbl = Label.new()
		lbl.name = "NameLabel"
		lbl.text = form.display_name
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		vbox.add_child(lbl)
		
		items_container.add_child(panel)
		item_nodes.append({"panel": panel, "label": lbl, "form": form, "angle": angle})
	
	_refresh_slot_badges()

func _refresh_slot_badges() -> void:
	for entry in item_nodes:
		var form = entry["form"]
		var lbl: Label = entry["label"]
		var slot_tags: Array[String] = []
		for s in range(1, 5):
			if GameState.get_slot_form_id(s) == form.form_id:
				slot_tags.append(str(s))
		if slot_tags.is_empty():
			lbl.text = form.display_name
		else:
			lbl.text = "%s [%s]" % [form.display_name, ",".join(slot_tags)]

func _process(_delta: float) -> void:
	if player_ref == null or get_tree().paused:
		if is_open:
			_close_wheel(false)
		return
	
	if Input.is_action_pressed("form_wheel"):
		if not is_open:
			_open_wheel()
		_update_selection()
		_handle_slot_assignment()
	elif is_open:
		_close_wheel(true)

func _open_wheel() -> void:
	is_open = true
	visible = true
	selected_index = -1
	Engine.time_scale = slow_mo_scale
	_refresh_slot_badges()

func _close_wheel(apply_selection: bool) -> void:
	is_open = false
	visible = false
	Engine.time_scale = 1.0
	if apply_selection and selected_index >= 0 and selected_index < unlocked_forms.size():
		var chosen = unlocked_forms[selected_index]
		if player_ref and player_ref.has_method("request_transformation_by_id"):
			player_ref.request_transformation_by_id(chosen.form_id)
	selected_index = -1

func _update_selection() -> void:
	if unlocked_forms.is_empty():
		return
	
	var dir = Vector2.ZERO
	var stick = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if stick.length() > 0.35:
		dir = stick.normalized()
	else:
		var center_pos = get_viewport_rect().size / 2.0
		var mouse_offset = get_viewport().get_mouse_position() - center_pos
		if mouse_offset.length() >= deadzone_radius:
			dir = mouse_offset.normalized()
	
	if dir == Vector2.ZERO:
		selected_index = -1
	else:
		var best_idx = -1
		var best_dot = -2.0
		for i in range(item_nodes.size()):
			var ang = item_nodes[i]["angle"]
			var item_dir = Vector2(cos(ang), sin(ang))
			var d = dir.dot(item_dir)
			if d > best_dot:
				best_dot = d
				best_idx = i
		selected_index = best_idx
	
	for i in range(item_nodes.size()):
		var panel: PanelContainer = item_nodes[i]["panel"]
		var is_sel = (i == selected_index)
		panel.modulate = Color(1.3, 1.3, 1.3, 1.0) if is_sel else Color(0.75, 0.75, 0.75, 0.85)
		panel.scale = Vector2(1.12, 1.12) if is_sel else Vector2.ONE
	
	if center_label:
		if selected_index >= 0:
			center_label.text = "%s\n[1-4] Assign" % unlocked_forms[selected_index].display_name
		else:
			center_label.text = "Select Form\n[1-4] Assign"

func _handle_slot_assignment() -> void:
	if selected_index < 0 or selected_index >= unlocked_forms.size():
		return
	var form_id = unlocked_forms[selected_index].form_id
	for s in range(1, 5):
		if Input.is_action_just_pressed("transform_%d" % s):
			GameState.set_quick_slot(s, form_id)
			_refresh_slot_badges()
