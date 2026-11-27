class_name UpgradePanel
extends CanvasLayer

## Simple Hub UI listing all 6 forms and their 2 upgrades (12 total).

const FormRegistryClass = preload("res://scripts/forms/form_registry.gd")

@onready var panel: PanelContainer = $Panel
@onready var token_label: Label = $Panel/Margin/VBox/Header/TokenLabel
@onready var close_btn: Button = $Panel/Margin/VBox/Header/CloseButton
@onready var list_vbox: VBoxContainer = $Panel/Margin/VBox/Scroll/ListVBox

func _ready() -> void:
	if panel:
		panel.visible = false
	if close_btn:
		close_btn.pressed.connect(close_panel)
	GameState.tokens_changed.connect(func(_t): if panel and panel.visible: refresh())
	GameState.upgrades_changed.connect(func(): if panel and panel.visible: refresh())

func open_panel() -> void:
	if panel:
		panel.visible = true
	refresh()

func close_panel() -> void:
	if panel:
		panel.visible = false

func refresh() -> void:
	if token_label:
		token_label.text = "Nature Tokens: %d" % GameState.tokens
	if not list_vbox:
		return
	for c in list_vbox.get_children():
		c.queue_free()
	
	var forms = FormRegistryClass.create_all_forms()
	var all_upgrades = GameState.upgrade_catalog.get_all_upgrades()
	
	for fid in FormRegistryClass.FORM_ORDER:
		var form = forms[fid]
		var header = Label.new()
		header.text = "— %s —" % form.display_name.to_upper()
		header.add_theme_color_override("font_color", form.form_color)
		header.add_theme_font_size_override("font_size", 8)
		list_vbox.add_child(header)
		
		for upg in all_upgrades:
			if upg.form_id != fid:
				continue
			var row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			
			var info = Label.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_font_size_override("font_size", 7)
			
			var bought = GameState.has_upgrade(upg.id)
			var can_afford = GameState.tokens >= upg.cost
			var state_str = "BOUGHT" if bought else ("OK" if can_afford else "LOCKED")
			info.text = "%s (%dT) [%s] - %s" % [upg.title, upg.cost, state_str, upg.description]
			if bought:
				info.add_theme_color_override("font_color", Color(0.4, 1.0, 0.55))
			elif not can_afford:
				info.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))
			row.add_child(info)
			
			var btn = Button.new()
			btn.custom_minimum_size = Vector2(46, 18)
			btn.add_theme_font_size_override("font_size", 7)
			btn.text = "Owned" if bought else "Buy(%d)" % upg.cost
			btn.disabled = bought or not can_afford
			btn.pressed.connect(func(): GameState.purchase_upgrade(upg.id))
			row.add_child(btn)
			
			list_vbox.add_child(row)
