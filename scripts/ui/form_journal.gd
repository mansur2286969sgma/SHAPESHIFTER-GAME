class_name FormJournal
extends PanelContainer

## Pause-menu "Forms" page: every form with its icon, hearts, strength,
## what it can do (with keys) and which upgrades you already own.

const FormRegistryClass = preload("res://scripts/forms/form_registry.gd")
const FormWheelClass = preload("res://scripts/ui/form_wheel.gd")

signal closed()

const ABILITIES := {
	"human": "Punch [J]. Picks up sticks and stones [E]; with THROW they fly [K].",
	"bear": "Smash [J] breaks cracked walls. Pushes heavy crates. Lots of hearts.",
	"fox": "Fast. Air dash [K] across wide gaps. Fits through low tunnels.",
	"bird": "Flies freely [W] / [Space]. Dive [L] hits hard but hurts you too.",
	"fish": "Swims in deep water. Turbo [K] rams gates. Leaps out at the shore.",
	"tiger": "Climbs green walls [W]. Claws [J] cut ropes and nets.",
	"mole": "Digs through soft dirt: push into it, [S] digs down, [W] up.",
	"squirrel": "Hold [Space] in the air to glide, even through storm winds. Small and fragile.",
}

static func open(parent: Node) -> FormJournal:
	var j := FormJournal.new()
	parent.add_child(j)
	return j

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 30
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -170
	offset_right = 170
	offset_top = -125
	offset_bottom = 125
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.1, 0.98)
	sb.border_color = Color(0.95, 0.78, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	add_theme_stylebox_override("panel", sb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	add_child(vb)
	var t := Label.new()
	t.text = "FORMS"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 10)
	t.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	vb.add_child(t)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 196)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	var forms: Dictionary = FormRegistryClass.create_all_forms()
	var ups: Array = GameState.upgrade_catalog.get_all_upgrades()
	for fid in FormRegistryClass.FORM_ORDER:
		if not forms.has(fid):
			continue
		var f = forms[fid]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		list.add_child(row)
		var icon := TextureRect.new()
		icon.texture = FormWheelClass.form_icon(f)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(30, 26)
		row.add_child(icon)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var head := Label.new()
		head.text = "%s   %s   %s" % [tr(f.display_name), tr("HP %d · STR %d") % [f.max_hp, f.power], tr("Cost: %d") % int(f.stamina_cost)]
		head.add_theme_font_size_override("font_size", 7)
		head.add_theme_color_override("font_color", f.form_color.lightened(0.3))
		col.add_child(head)
		var ab := Label.new()
		ab.text = ABILITIES.get(fid, "")
		ab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ab.custom_minimum_size = Vector2(270, 0)
		ab.add_theme_font_size_override("font_size", 6)
		ab.add_theme_color_override("font_color", Color(0.85, 0.87, 0.92))
		col.add_child(ab)
		var owned: Array = []
		for u in ups:
			if u.form_id == fid and GameState.has_upgrade(u.id):
				owned.append(tr(u.title))
		if not owned.is_empty():
			var ol := Label.new()
			ol.text = tr("Upgrades: %s") % ", ".join(owned)
			ol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ol.custom_minimum_size = Vector2(270, 0)
			ol.add_theme_font_size_override("font_size", 6)
			ol.add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
			col.add_child(ol)
	var back := Button.new()
	back.text = "Back"
	back.add_theme_font_size_override("font_size", 8)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size = Vector2(60, 14)
	back.pressed.connect(_close)
	vb.add_child(back)
	back.grab_focus.call_deferred()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_close()
		get_viewport().set_input_as_handled()

func _close() -> void:
	closed.emit()
	queue_free()
