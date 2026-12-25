class_name BodyPanel
extends GamePopup

## "Body" screen: one part per slot (head, arms, back, legs), animals mix freely.
## The figure on the left shows the result right away.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const EMPTY_NAMES := {"arms": "Fists", "back": "None", "head": "None", "shell": "None", "legs": "None"}

var _figure: Control
var _rows: VBoxContainer
var _info: Label
var _t := 0.0

static func open(host: Node) -> BodyPanel:
	var p := BodyPanel.new()
	host.add_child(p)
	return p

func _ready() -> void:
	close_action = "body_menu"
	build_frame("Body", 350)
	var sub := label("Parts work while you are Human. Full animals are on the form wheel.", 6, Color(0.78, 0.8, 0.88))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_figure = Control.new()
	_figure.custom_minimum_size = Vector2(130, 120)
	_figure.clip_contents = true
	_figure.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_figure.draw.connect(_draw_figure)
	row.add_child(_figure)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 3)
	row.add_child(_rows)
	_info = label("", 7, Color(0.95, 0.9, 0.75))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(0, 22)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_info)
	var done := button("Done", queue_free)
	done.custom_minimum_size = Vector2(60, 14)
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(done)
	_refresh("arms", str(GameState.body_equipped.get("arms", "")))

func _process(delta: float) -> void:
	_t += delta
	_figure.queue_redraw()

func _refresh(focus_slot: String, focus_id: String) -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for slot in BodyPartRegistry.SLOTS:
		_rows.add_child(label(BodyPartRegistry.SLOT_NAMES[slot], 7, Color(0.55, 0.85, 1.0)))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 4)
		_rows.add_child(line)
		var owned: Array = BodyPartRegistry.for_slot(slot).filter(func(p): return p.id in GameState.body_parts)
		if owned.is_empty():
			line.add_child(label("Nothing found yet", 7, Color(0.5, 0.52, 0.6)))
			continue
		var ids: Array = [""]
		for p in owned:
			ids.append(p.id)
		for id in ids:
			var part := BodyPartRegistry.get_part(id)
			var worn: bool = str(GameState.body_equipped.get(slot, "")) == id
			var b := button(part.display_name if part else EMPTY_NAMES[slot], _pick.bind(slot, id))
			b.custom_minimum_size = Vector2(66, 14)
			b.add_theme_stylebox_override("normal", UIStyle.button_box("button_on" if worn else "button"))
			b.focus_entered.connect(_show_info.bind(part))
			b.mouse_entered.connect(_show_info.bind(part))
			line.add_child(b)
			if slot == focus_slot and id == focus_id:
				b.grab_focus()

func _pick(slot: String, id: String) -> void:
	GameState.equip_body_part(slot, id)
	_refresh(slot, id)

func _show_info(part: BodyPart) -> void:
	_info.text = part.description if part else ""

## The figure stands as a normal human and shows each worn part in action, one after another
func _draw_figure() -> void:
	_figure.draw_rect(Rect2(Vector2.ZERO, _figure.size), Color(0.11, 0.13, 0.2))
	var form := HumanForm.new()
	var show: Array = [["idle", 1.2]]
	if GameState.body_equipped.has("arms"):
		show.append_array([["claw_r", 0.45], ["claw_l", 0.45], ["claw_heavy", 0.6], ["idle", 0.8]])
	if GameState.body_equipped.has("head"):
		show.append_array([["bite", 0.35], ["bite_hold", 0.9], ["idle", 0.6]])
	if GameState.body_equipped.has("shell"):
		show.append_array([["shell", 1.2], ["shell_slam", 0.6], ["idle", 0.5]])
	if GameState.body_equipped.has("back"):
		show.append(["glide", 1.4])
	var total := 0.0
	for s in show:
		total += s[1]
	var t := fmod(_t, total)
	var anim: String = "idle"
	for s in show:
		if t < s[1]:
			anim = s[0]
			break
		t -= s[1]
	var spec: Dictionary = form.animations[anim]
	var frame := int(t * minf(float(spec["fps"]), 12.0))
	frame = frame % int(spec["frames"]) if spec["loop"] else mini(frame, int(spec["frames"]) - 1)
	var z := 2.0
	var at := Vector2(_figure.size.x * 0.5 - 40.0 * z, _figure.size.y * 0.5 - 34.0 * z)
	_part_layer("back", anim, frame, at, z)
	var tex := SpriteLoaderClass.load_texture_safe("res://assets/sprites/human/%s.png" % anim)
	if tex:
		_figure.draw_texture_rect_region(tex, Rect2(at + Vector2(20, 12) * z, Vector2(40, 44) * z), Rect2(frame * 40, 0, 40, 44))
	_part_layer("front", anim, frame, at, z)

func _part_layer(layer: String, anim: String, frame: int, at: Vector2, z: float) -> void:
	for slot in BodyPartRegistry.SLOTS:
		var part := BodyPartRegistry.get_part(str(GameState.body_equipped.get(slot, "")))
		if part and layer in part.layers and BodyParts._has_sheet(part.id, layer, anim):
			var size := Vector2(BodyParts.FRAME)
			_figure.draw_texture_rect_region(BodyParts.sheet(part.id, layer, anim), Rect2(at, size * z), Rect2(Vector2(frame * size.x, 0), size))
