class_name UpgradePanel
extends CanvasLayer

## Skill tree (the village "Upgrade Master"). Animals on the left; on the right each animal's tree:
##   Fighting branch     Tricks branch
##        [1]                 [1]
##         |                   |
##        [2]                 [2]
##           \               /
##             [ Capstone ]
## Lines light up as skills are learned. Works with mouse, keyboard and gamepad.

const FormRegistryClass = preload("res://scripts/forms/form_registry.gd")

@onready var panel: PanelContainer = $Panel
@onready var token_label: Label = $Panel/Margin/VBox/Header/TokenLabel
@onready var close_btn: Button = $Panel/Margin/VBox/Header/CloseButton
@onready var list_vbox: VBoxContainer = $Panel/Margin/VBox/Scroll/ListVBox

var _form_id := "human"
var _selected := ""
var _tabs: VBoxContainer
var _tree: Control
var _info: Label
var _buy: Button
var _built := false
var _node_buttons: Dictionary = {}

const GOLD := Color(0.95, 0.78, 0.35)
const TREE_W := 340.0
const OWNED := Color(0.45, 1.0, 0.6)
const DIM := Color(0.45, 0.45, 0.52)

func _ready() -> void:
	if panel:
		panel.visible = false
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.07, 0.11, 0.97)
		sb.border_color = GOLD
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		panel.add_theme_stylebox_override("panel", sb)
		panel.offset_left = -228
		panel.offset_right = 228
		panel.offset_top = -128
		panel.offset_bottom = 128
	var title := get_node_or_null("Panel/Margin/VBox/Header/Title") as Label
	if title:
		title.text = tr("SKILL TREE")
	if close_btn:
		close_btn.pressed.connect(close_panel)
	GameState.tokens_changed.connect(func(_t): if panel and panel.visible: refresh())
	GameState.upgrades_changed.connect(func(): if panel and panel.visible: refresh())

func _build() -> void:
	if _built:
		return
	_built = true
	var scroll := get_node_or_null("Panel/Margin/VBox/Scroll")
	var vbox := get_node("Panel/Margin/VBox") as VBoxContainer
	if scroll:
		scroll.visible = false
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	vbox.add_child(body)
	_tabs = VBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 2)
	_tabs.custom_minimum_size = Vector2(78, 0)
	body.add_child(_tabs)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	body.add_child(right)
	_tree = Control.new()
	_tree.custom_minimum_size = Vector2(TREE_W, 138)
	_tree.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tree.draw.connect(_draw_links)
	right.add_child(_tree)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 6)
	right.add_child(bottom)
	_info = Label.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.custom_minimum_size = Vector2(250, 40)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_theme_font_size_override("font_size", 7)
	bottom.add_child(_info)
	_buy = Button.new()
	_buy.custom_minimum_size = Vector2(70, 22)
	_buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_buy.add_theme_font_size_override("font_size", 7)
	_buy.pressed.connect(func():
		if _selected != "" and GameState.purchase_upgrade(_selected):
			_play_learn_fx(_selected))
	bottom.add_child(_buy)

func open_panel() -> void:
	_build()
	if panel:
		panel.visible = true
	PlayerInput.locked = true
	# start on the animal the hero is right now
	var ps := get_tree().get_nodes_in_group("player")
	if not ps.is_empty() and ps[0].current_form:
		_form_id = ps[0].current_form.form_id
	_selected = ""
	refresh()

func close_panel() -> void:
	if panel:
		if not panel.visible:
			return
		panel.visible = false
	var fo := get_viewport().gui_get_focus_owner()
	if fo:
		fo.release_focus()
	# unlock a moment later so the closing key doesn't reach the player
	get_tree().create_timer(0.12, true, false, true).timeout.connect(func():
		if not (panel and panel.visible):
			PlayerInput.locked = false)

func _exit_tree() -> void:
	if panel and panel.visible:
		PlayerInput.locked = false

func _input(event: InputEvent) -> void:
	if panel and panel.visible and (event.is_action_pressed("pause") or event.is_action_pressed("interact")):
		close_panel()
		get_viewport().set_input_as_handled()

func _skills_of(fid: String) -> Array:
	var out: Array = []
	for u in GameState.upgrade_catalog.get_all_upgrades():
		if u.form_id == fid:
			out.append(u)
	return out

## Where a skill sits in the tree area
func _slot_rect(u) -> Rect2:
	var w := 112.0
	var h := 26.0
	if u.branch == 2:
		return Rect2(TREE_W * 0.5 - w * 0.5, 104, w, h)
	var x := 14.0 if u.branch == 0 else TREE_W - 14.0 - w
	return Rect2(x, 14 + u.tier * 44, w, h)

func refresh() -> void:
	if not _built:
		return
	if token_label:
		token_label.text = tr("Nature Tokens: %d") % GameState.tokens
	var forms = FormRegistryClass.create_all_forms()
	# --- animal tabs (built once so keyboard / gamepad focus survives refreshes)
	if _tabs.get_child_count() == 0:
		for fid in FormRegistryClass.FORM_ORDER:
			var b := Button.new()
			b.name = fid
			b.add_theme_font_size_override("font_size", 7)
			b.custom_minimum_size = Vector2(78, 15)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.toggle_mode = true
			b.pressed.connect(func(): _pick_form(fid))
			b.focus_entered.connect(func(): _pick_form(fid))
			_tabs.add_child(b)
	var first_tab: Button = null
	for b in _tabs.get_children():
		var fid: String = b.name
		var form = forms[fid]
		var learned := 0
		for u in _skills_of(fid):
			if GameState.has_upgrade(u.id):
				learned += 1
		b.text = "%s  %d/5" % [tr(form.display_name), learned]
		b.add_theme_color_override("font_color", form.form_color if fid == _form_id else form.form_color.darkened(0.35))
		b.set_pressed_no_signal(fid == _form_id)
		if fid == _form_id:
			first_tab = b
	# --- tree nodes
	for c in _tree.get_children():
		c.queue_free()
	_node_buttons.clear()
	var skills := _skills_of(_form_id)
	var hdr := Label.new()
	hdr.text = tr("FIGHTING")
	hdr.add_theme_font_size_override("font_size", 6)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
	hdr.position = Vector2(14, 1)
	_tree.add_child(hdr)
	var hdr2 := Label.new()
	hdr2.text = tr("TRICKS")
	hdr2.add_theme_font_size_override("font_size", 6)
	hdr2.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	hdr2.position = Vector2(TREE_W - 126, 1)
	_tree.add_child(hdr2)
	for u in skills:
		var r := _slot_rect(u)
		var b := Button.new()
		b.position = r.position
		b.size = r.size
		b.text = tr(u.title)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 7)
		var owned := GameState.has_upgrade(u.id)
		var ready := GameState.missing_requirements(u.id).is_empty()
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(4)
		sb.set_border_width_all(2 if u.branch == 2 else 1)
		if owned:
			sb.bg_color = Color(0.12, 0.3, 0.18)
			sb.border_color = OWNED
			b.add_theme_color_override("font_color", OWNED)
		elif ready:
			sb.bg_color = Color(0.18, 0.15, 0.08)
			sb.border_color = GOLD if GameState.tokens >= u.cost else GOLD.darkened(0.45)
			b.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
		else:
			sb.bg_color = Color(0.1, 0.1, 0.13)
			sb.border_color = DIM
			b.add_theme_color_override("font_color", DIM)
		var sbh := sb.duplicate() as StyleBoxFlat
		sbh.border_color = sb.border_color.lightened(0.4)
		sbh.bg_color = sb.bg_color.lightened(0.12)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sbh)
		b.add_theme_stylebox_override("focus", sbh)
		b.add_theme_stylebox_override("pressed", sbh)
		var uid: String = u.id
		b.pressed.connect(func(): _select(uid))
		b.focus_entered.connect(func(): _select(uid))
		b.mouse_entered.connect(func(): _select(uid))
		_tree.add_child(b)
		_node_buttons[uid] = b
		# cost badge
		if not owned:
			var cl := Label.new()
			cl.text = str(u.cost)
			cl.add_theme_font_size_override("font_size", 6)
			cl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.85))
			cl.position = r.position + Vector2(r.size.x - 8, -8)
			_tree.add_child(cl)
	if _selected == "" or not _node_buttons.has(_selected):
		# preselect the first skill you can learn
		_selected = skills[0].id if not skills.is_empty() else ""
		for u in skills:
			if not GameState.has_upgrade(u.id) and GameState.missing_requirements(u.id).is_empty():
				_selected = u.id
				break
	_update_info()
	_tree.queue_redraw()
	if first_tab and get_viewport().gui_get_focus_owner() == null:
		first_tab.grab_focus.call_deferred()

func _pick_form(fid: String) -> void:
	if _form_id == fid:
		return
	_form_id = fid
	_selected = ""
	refresh.call_deferred()

func _select(uid: String) -> void:
	if _selected == uid:
		return
	_selected = uid
	_update_info()
	_tree.queue_redraw()

func _update_info() -> void:
	var u = GameState.upgrade_catalog.get_upgrade_by_id(_selected)
	if u == null:
		_info.text = ""
		_buy.disabled = true
		return
	var owned := GameState.has_upgrade(u.id)
	var missing := GameState.missing_requirements(u.id)
	var txt := "%s — %s" % [tr(u.title).to_upper(), Settings.format_keys(tr(u.description))]
	if owned:
		txt += "\n" + tr("Learned.")
	elif not missing.is_empty():
		var names: Array = []
		for m in missing:
			var mu = GameState.upgrade_catalog.get_upgrade_by_id(m)
			names.append(tr(mu.title) if mu else m)
		txt += "\n" + tr("Needs: %s") % ", ".join(names)
	_info.text = txt
	if owned:
		_buy.text = tr("Learned")
		_buy.disabled = true
	else:
		_buy.text = tr("Learn (%d)") % u.cost
		_buy.disabled = not missing.is_empty() or GameState.tokens < u.cost

func _draw_links() -> void:
	var skills := _skills_of(_form_id)
	var by_id := {}
	for u in skills:
		by_id[u.id] = u
	for u in skills:
		var r := _slot_rect(u)
		for req in u.requires:
			if not by_id.has(req):
				continue
			var rr := _slot_rect(by_id[req])
			var a := Vector2(rr.get_center().x, rr.end.y)
			var b := Vector2(r.get_center().x, r.position.y)
			if u.branch == 2:
				b.x += -20.0 if by_id[req].branch == 0 else 20.0
			var lit := GameState.has_upgrade(req)
			var col := OWNED if lit else Color(0.35, 0.35, 0.42)
			var mid := Vector2(a.x, (a.y + b.y) * 0.5)
			var mid2 := Vector2(b.x, (a.y + b.y) * 0.5)
			_tree.draw_line(a, mid, col, 2.0 if lit else 1.0)
			_tree.draw_line(mid, mid2, col, 2.0 if lit else 1.0)
			_tree.draw_line(mid2, b, col, 2.0 if lit else 1.0)
	# selection glow
	if _node_buttons.has(_selected) and by_id.has(_selected):
		var r := _slot_rect(by_id[_selected]).grow(3)
		_tree.draw_rect(r, Color(1, 0.95, 0.6, 0.8), false, 1.0)

func _play_learn_fx(uid: String) -> void:
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("refund")
	if _node_buttons.has(uid):
		var b: Button = _node_buttons[uid]
		var c := b.get_global_rect().get_center()
		var fx := Label.new()
		fx.text = tr("LEARNED!")
		fx.add_theme_font_size_override("font_size", 8)
		fx.add_theme_color_override("font_color", OWNED)
		fx.position = c - Vector2(18, 20)
		panel.add_child(fx)
		fx.top_level = true
		var tw := fx.create_tween()
		tw.tween_property(fx, "position:y", fx.position.y - 14, 0.6)
		tw.parallel().tween_property(fx, "modulate:a", 0.0, 0.6)
		tw.tween_callback(fx.queue_free)
