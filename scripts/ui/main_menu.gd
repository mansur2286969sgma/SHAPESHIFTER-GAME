class_name MainMenu
extends Control

## Simple gray-box Main Menu: Title, New Game (with overwrite confirmation), Continue, Quit.

@onready var new_game_btn: Button = $Center/VBox/NewGameButton
@onready var continue_btn: Button = $Center/VBox/ContinueButton
@onready var anim_viewer_btn: Button = get_node_or_null("Center/VBox/AnimViewerButton")
@onready var quit_btn: Button = $Center/VBox/QuitButton
@onready var confirm_panel: PanelContainer = $ConfirmDialog
@onready var confirm_yes_btn: Button = $ConfirmDialog/Margin/VBox/Buttons/YesButton
@onready var confirm_no_btn: Button = $ConfirmDialog/Margin/VBox/Buttons/NoButton

func _ready() -> void:
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_music_state"):
		am.set_music_state("menu")
	_add_menu_background()
	_add_extra_buttons()
	if continue_btn:
		continue_btn.disabled = not SaveManager.has_save()
	
	if confirm_panel:
		confirm_panel.visible = false
	
	if new_game_btn:
		new_game_btn.pressed.connect(_on_new_game_pressed)
	if continue_btn:
		continue_btn.pressed.connect(_on_continue_pressed)
	if anim_viewer_btn:
		anim_viewer_btn.pressed.connect(_on_anim_viewer_pressed)
		# Developer tool: only in the editor / debug builds
		anim_viewer_btn.visible = OS.is_debug_build()
	if quit_btn:
		quit_btn.pressed.connect(_on_quit_pressed)
	if confirm_yes_btn:
		confirm_yes_btn.pressed.connect(_on_confirm_yes)
	if confirm_no_btn:
		confirm_no_btn.pressed.connect(_on_confirm_no)

func _on_new_game_pressed() -> void:
	if SaveManager.has_save() and confirm_panel:
		confirm_panel.visible = true
	else:
		_start_new_game()

func _on_confirm_yes() -> void:
	if confirm_panel:
		confirm_panel.visible = false
	_start_new_game()

func _on_confirm_no() -> void:
	if confirm_panel:
		confirm_panel.visible = false

func _start_new_game() -> void:
	GameState.start_new_game()
	SceneLoader.change_scene(GameState.HUB_SCENE)

func _on_continue_pressed() -> void:
	GameState.continue_game()
	SceneLoader.change_scene(GameState.HUB_SCENE)

func _on_anim_viewer_pressed() -> void:
	SceneLoader.change_scene("res://scenes/debug/anim_viewer.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()

## Night forest behind the menu, with fireflies
func _add_menu_background() -> void:
	var loader = preload("res://scripts/core/sprite_loader.gd")
	var idx := 1 if get_node_or_null("Background") else 0
	for i in 3:
		var tex = loader.load_texture_safe("res://assets/backgrounds/forest/layer%d.png" % (i + 1))
		if tex == null:
			continue
		var tr := TextureRect.new()
		tr.texture = tex
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE if i == 0 else TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		move_child(tr, idx + i)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.05, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	move_child(shade, idx + 3)
	var fx := AmbientFX.new()
	fx.kind = "fireflies"
	fx.count = 26
	fx.z_as_relative = false
	add_child(fx)
	fx.set_deferred("z_index", 0)
	move_child(fx, idx + 4)

## "Settings" and "Achievements" buttons (added in code, styled like the others)
func _add_extra_buttons() -> void:
	var vbox = get_node_or_null("Center/VBox")
	if vbox == null or quit_btn == null:
		return
	var settings_btn: Button = quit_btn.duplicate()
	settings_btn.name = "SettingsButton"
	settings_btn.text = "Settings"
	vbox.add_child(settings_btn)
	vbox.move_child(settings_btn, quit_btn.get_index())
	settings_btn.pressed.connect(func(): SettingsPanel.open(self).closed.connect(_refresh_achievements_button))
	var ach_btn: Button = quit_btn.duplicate()
	ach_btn.name = "AchievementsButton"
	ach_btn.text = tr("Achievements (%d/%d)") % [_achievements_unlocked_count(), GameState.ACHIEVEMENTS.size()]
	vbox.add_child(ach_btn)
	vbox.move_child(ach_btn, quit_btn.get_index())
	ach_btn.pressed.connect(_show_achievements)

func _refresh_achievements_button() -> void:
	var b = get_node_or_null("Center/VBox/AchievementsButton")
	if b:
		b.text = tr("Achievements (%d/%d)") % [_achievements_unlocked_count(), GameState.ACHIEVEMENTS.size()]

func _achievements_unlocked_count() -> int:
	var data = SaveManager.load_game() if SaveManager.has_save() else {}
	var arr: Array = data.get("achievements", GameState.achievements)
	return arr.size()

func _show_achievements() -> void:
	var data = SaveManager.load_game() if SaveManager.has_save() else {}
	var have: Array = data.get("achievements", GameState.achievements)
	var panel := PanelContainer.new()
	panel.z_index = 20
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.09, 1.0)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	panel.add_child(vb)
	var t := Label.new()
	t.text = tr("ACHIEVEMENTS  %d / %d") % [have.size(), GameState.ACHIEVEMENTS.size()]
	t.add_theme_font_size_override("font_size", 10)
	t.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	vb.add_child(t)
	for id in GameState.ACHIEVEMENTS:
		var got: bool = id in have
		var l := Label.new()
		l.text = ("🏆 " if got else "🔒 ") + tr(GameState.ACHIEVEMENTS[id][0]) + "  —  " + tr(GameState.ACHIEVEMENTS[id][1])
		l.add_theme_font_size_override("font_size", 7)
		l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8) if got else Color(0.5, 0.52, 0.58))
		vb.add_child(l)
	var back := Button.new()
	back.text = "Back"
	back.add_theme_font_size_override("font_size", 8)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(panel.queue_free)
	vb.add_child(back)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.grab_focus()
