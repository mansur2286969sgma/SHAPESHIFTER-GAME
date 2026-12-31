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
	GameState.leave_test_mode()
	GameState.leave_show()
	_add_menu_background()
	if ChaseEdition.on():
		ChaseEdition.build_menu(self)
		return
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
	_focus_default()

## Keyboard / gamepad: something is always focused in the menu.
func _focus_default() -> void:
	if continue_btn and not continue_btn.disabled:
		continue_btn.grab_focus.call_deferred()
	elif new_game_btn:
		new_game_btn.grab_focus.call_deferred()

func _on_new_game_pressed() -> void:
	if SaveManager.has_save() and confirm_panel:
		confirm_panel.visible = true
		if confirm_no_btn:
			confirm_no_btn.grab_focus.call_deferred()
	else:
		_choose_difficulty()

func _on_confirm_yes() -> void:
	if confirm_panel:
		confirm_panel.visible = false
	_choose_difficulty()

func _on_confirm_no() -> void:
	if confirm_panel:
		confirm_panel.visible = false
	_focus_default()

## Normal / Hard picker shown before a new game starts.
func _choose_difficulty() -> void:
	var old := get_node_or_null("DifficultyPanel")
	if old:
		old.queue_free()
	var dim_old := get_node_or_null("DifficultyDim")
	if dim_old:
		dim_old.queue_free()
	var dim := ColorRect.new()
	dim.name = "DifficultyDim"
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.z_index = 19
	add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "DifficultyPanel"
	panel.tree_exited.connect(func(): if is_instance_valid(dim): dim.queue_free())
	panel.z_index = 20
	var sb := UIStyle.board(14, 8)
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -120
	panel.offset_right = 120
	panel.offset_top = -62
	panel.offset_bottom = 62
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)
	var t := Label.new()
	t.text = "Choose difficulty"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 11)
	t.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	vb.add_child(t)
	var specs := [
		["Normal", "The game as intended. Berries heal you.", false],
		["Hard", "Tougher enemies and bosses, they hit harder. No berries.", true],
	]
	var first: Button = null
	for spec in specs:
		var b := Button.new()
		b.text = spec[0]
		b.add_theme_font_size_override("font_size", 9)
		var hard: bool = spec[2]
		b.pressed.connect(func():
			panel.queue_free()
			_start_new_game(hard))
		vb.add_child(b)
		var d := Label.new()
		d.text = spec[1]
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.add_theme_font_size_override("font_size", 6)
		d.add_theme_color_override("font_color", Color(0.7, 0.72, 0.8))
		vb.add_child(d)
		if first == null:
			first = b
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.add_theme_font_size_override("font_size", 8)
	cancel.pressed.connect(func():
		panel.queue_free()
		_focus_default())
	vb.add_child(cancel)
	first.grab_focus.call_deferred()

## Explains New Game+ and asks for confirmation.
func _show_ng_plus_panel() -> void:
	if get_node_or_null("NGPanel"):
		return
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.z_index = 19
	add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "NGPanel"
	panel.tree_exited.connect(func(): if is_instance_valid(dim): dim.queue_free())
	panel.z_index = 20
	var sb := UIStyle.board(14, 8)
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -140
	panel.offset_right = 140
	panel.offset_top = -78
	panel.offset_bottom = 78
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)
	var t := Label.new()
	t.text = "New Game+"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 12)
	t.add_theme_color_override("font_color", Color(1.0, 0.65, 0.95))
	vb.add_child(t)
	var d := Label.new()
	d.text = "Start the journey again from the Forest.\nYou KEEP: all 8 forms, upgrades, tokens, skins, achievements and records.\nLevels lock again and crystals can be found again (new tokens!).\nEnemies have more health and hit harder, bosses are tougher.\nFinish the Sky Ruins again to unlock the Prism skin."
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_theme_font_size_override("font_size", 7)
	d.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	vb.add_child(d)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	var go := Button.new()
	go.text = "Start New Game+"
	go.add_theme_font_size_override("font_size", 9)
	go.pressed.connect(func():
		panel.queue_free()
		GameState.continue_game()
		GameState.start_new_game_plus()
		SceneLoader.change_scene(GameState.HUB_SCENE))
	row.add_child(go)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.add_theme_font_size_override("font_size", 9)
	cancel.pressed.connect(func():
		panel.queue_free()
		_focus_default())
	row.add_child(cancel)
	go.grab_focus.call_deferred()

func _start_new_game(hard: bool = false) -> void:
	GameState.start_story(hard)
	SceneLoader.change_scene(GameState.PROLOGUE_SCENE)

func _on_continue_pressed() -> void:
	GameState.continue_game()
	SceneLoader.change_scene(GameState.continue_scene())

func _on_anim_viewer_pressed() -> void:
	SceneLoader.change_scene("res://scenes/debug/anim_viewer.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()

## Evening forest slowly passing behind the menu, with fireflies
func _add_menu_background() -> void:
	var flat := get_node_or_null("Background") as CanvasItem
	if flat:
		flat.visible = false
	var bd := Backdrop.apply(self, "forest", "evening", 300.0)
	bd.rise = 230.0
	# a strip of ground for the animals to run on
	var place := Node2D.new()
	place.name = "Place"
	add_child(place)
	move_child(place, 0)
	var terrain := Node2D.new()
	terrain.name = "Terrain"
	place.add_child(terrain)
	var body := StaticBody2D.new()
	body.position = Vector2(240, 302)
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var box := RectangleShape2D.new()
	box.size = Vector2(620, 80)
	cs.shape = box
	body.add_child(cs)
	terrain.add_child(body)
	TerrainArt.build(place, "forest_evening", 340.0, true)
	var title := get_node_or_null("Center/VBox/Title") as Label
	if title:
		title.add_theme_font_size_override("font_size", 24)
		title.add_theme_color_override("font_color", Color("ffe6b0"))
		title.add_theme_color_override("font_outline_color", UIStyle.DARK)
		title.add_theme_constant_override("outline_size", 4)
	var sub := get_node_or_null("Center/VBox/Subtitle") as Label
	if sub:
		sub.add_theme_color_override("font_color", UIStyle.CREAM)
		sub.add_theme_color_override("font_outline_color", UIStyle.DARK)
		sub.add_theme_constant_override("outline_size", 3)
	var fx := AmbientFX.new()
	fx.kind = "fireflies"
	fx.count = 26
	fx.z_as_relative = false
	add_child(fx)
	fx.set_deferred("z_index", 0)
	move_child(fx, 2)
	var parade := MenuParade.new()
	parade.name = "Parade"
	add_child(parade)
	move_child(parade, 3)

## "Settings" and "Achievements" buttons (added in code, styled like the others)
func _add_extra_buttons() -> void:
	var vbox = get_node_or_null("Center/VBox")
	if vbox == null or quit_btn == null:
		return
	# New Game+ (after the Sky Ruins were cleared on this save)
	if SaveManager.has_save():
		var data: Dictionary = SaveManager.load_game()
		if "level_5" in data.get("completed_levels", []):
			var ng_btn: Button = quit_btn.duplicate()
			ng_btn.name = "NewGamePlusButton"
			ng_btn.text = tr("New Game+ (NG+%d)") % (int(data.get("ng_plus", 0)) + 1)
			ng_btn.add_theme_color_override("font_color", Color(1.0, 0.6, 0.95))
			vbox.add_child(ng_btn)
			vbox.move_child(ng_btn, continue_btn.get_index() + 1 if continue_btn else 1)
			ng_btn.pressed.connect(_show_ng_plus_panel)
	var show_btn: Button = quit_btn.duplicate()
	show_btn.name = "ShowButton"
	show_btn.text = "Presentation"
	show_btn.add_theme_color_override("font_color", Color(1.0, 0.72, 0.4))
	vbox.add_child(show_btn)
	vbox.move_child(show_btn, continue_btn.get_index() + 1 if continue_btn else 1)
	show_btn.pressed.connect(func(): _show_presentation(show_btn))
	var dlc_btn: Button = quit_btn.duplicate()
	dlc_btn.name = "DlcButton"
	dlc_btn.text = "DLC: Heart of Stone"
	dlc_btn.add_theme_color_override("font_color", Color("c98aff"))
	vbox.add_child(dlc_btn)
	vbox.move_child(dlc_btn, show_btn.get_index() + 1)
	dlc_btn.pressed.connect(func():
		var t := Dlc.Tab.new()
		add_child(t)
		t.closed.connect(func(): dlc_btn.grab_focus()))
	var test_btn: Button = quit_btn.duplicate()
	test_btn.name = "TestModeButton"
	test_btn.text = "Test Mode"
	test_btn.tooltip_text = "Everything unlocked. Does not touch your story save."
	vbox.add_child(test_btn)
	vbox.move_child(test_btn, quit_btn.get_index())
	test_btn.pressed.connect(func():
		GameState.start_test_mode()
		SceneLoader.change_scene(GameState.TEST_SCENE))
	var settings_btn: Button = quit_btn.duplicate()
	settings_btn.name = "SettingsButton"
	settings_btn.text = "Settings"
	vbox.add_child(settings_btn)
	vbox.move_child(settings_btn, quit_btn.get_index())
	settings_btn.pressed.connect(func(): SettingsPanel.open(self).closed.connect(func():
		_refresh_achievements_button()
		settings_btn.grab_focus.call_deferred()))
	var ach_btn: Button = quit_btn.duplicate()
	ach_btn.name = "AchievementsButton"
	ach_btn.text = tr("Achievements (%d/%d)") % [_achievements_unlocked_count(), GameState.ACHIEVEMENTS.size()]
	vbox.add_child(ach_btn)
	vbox.move_child(ach_btn, quit_btn.get_index())
	ach_btn.pressed.connect(_show_achievements)
	var stats_btn: Button = quit_btn.duplicate()
	stats_btn.name = "StatsButton"
	stats_btn.text = "Statistics"
	vbox.add_child(stats_btn)
	vbox.move_child(stats_btn, quit_btn.get_index())
	stats_btn.pressed.connect(func(): _show_stats(stats_btn))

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
	var sb := UIStyle.board(30, 12)
	panel.add_theme_stylebox_override("panel", sb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	panel.add_child(vb)
	var t := Label.new()
	t.text = tr("ACHIEVEMENTS  %d / %d") % [have.size(), GameState.ACHIEVEMENTS.size()]
	t.add_theme_font_size_override("font_size", 10)
	t.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	vb.add_child(t)
	var list := ScrollContainer.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(list)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 2)
	list.add_child(rows)
	for id in GameState.ACHIEVEMENTS:
		var got: bool = id in have
		var l := Label.new()
		l.text = ("🏆 " if got else "🔒 ") + tr(GameState.ACHIEVEMENTS[id][0]) + "  —  " + tr(GameState.ACHIEVEMENTS[id][1])
		l.add_theme_font_size_override("font_size", 7)
		l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8) if got else Color("8a7866"))
		rows.add_child(l)
	var back := Button.new()
	back.text = "Back"
	back.add_theme_font_size_override("font_size", 8)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(panel.queue_free)
	# up / down scroll the list while "Back" keeps the focus
	back.gui_input.connect(func(e: InputEvent):
		for d in [["ui_down", 28], ["ui_up", -28]]:
			if e.is_action_pressed(d[0], true):
				list.scroll_vertical += d[1]
				back.accept_event())
	vb.add_child(back)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.grab_focus()

## Lifetime statistics from the save file.
func _show_stats(return_focus: Button) -> void:
	var data: Dictionary = SaveManager.load_game() if SaveManager.has_save() else {}
	var st: Dictionary = data.get("stats", {})
	var g := func(k: String) -> int: return int(float(st.get(k, 0.0)))
	var pt := int(float(st.get("play_time", 0.0)))
	var fav := ""
	var fav_n := 0.0
	for k in st:
		if str(k).begins_with("form_") and float(st[k]) > fav_n:
			fav_n = float(st[k])
			fav = str(k).substr(5)
	var stars := 0
	for lid in GameState.LEVEL_ORDER:
		stars += int(data.get("best_stars", {}).get(lid, 0))
	var crystals := 0
	var crystals_total := 0
	for lid in GameState.LEVEL_ORDER:
		crystals += (data.get("collected_ids", {}).get(lid, []) as Array).size()
		crystals_total += int(GameState.LEVEL_TOTAL_COLLECTIBLES.get(lid, 0))
	var rows: Array = [
		[tr("Play time"), "%d:%02d:%02d" % [pt / 3600, (pt / 60) % 60, pt % 60]],
		[tr("Difficulty"), tr("Hard") if data.get("hard_mode", false) else tr("Normal")],
		[tr("Levels finished"), "%d / %d" % [(data.get("completed_levels", []) as Array).size(), GameState.LEVEL_ORDER.size()]],
		[tr("Stars"), "%d / %d" % [stars, GameState.LEVEL_ORDER.size() * 3]],
		[tr("Crystals"), "%d / %d" % [crystals, crystals_total]],
		[tr("Enemies defeated"), str(g.call("enemies"))],
		[tr("Falls"), str(g.call("falls"))],
		[tr("Form switches"), str(g.call("switches"))],
		[tr("Berries eaten"), str(g.call("berries"))],
		[tr("Favorite form"), tr(fav.capitalize()) if fav != "" else "—"],
	]
	var br := float(data.get("best_times", {}).get("boss_rush", 0.0))
	if br > 0.0:
		rows.append([tr("Boss Rush best"), "%d:%04.1f" % [int(br) / 60, fmod(br, 60.0)]])
	var panel := PanelContainer.new()
	panel.z_index = 20
	var sb := UIStyle.board(60, 14)
	panel.add_theme_stylebox_override("panel", sb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)
	var t := Label.new()
	t.text = "STATISTICS"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 11)
	t.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	vb.add_child(t)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 3)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(grid)
	for r in rows:
		var k := Label.new()
		k.text = r[0]
		k.add_theme_font_size_override("font_size", 8)
		k.add_theme_color_override("font_color", Color(0.75, 0.78, 0.88))
		grid.add_child(k)
		var v := Label.new()
		v.text = r[1]
		v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		v.add_theme_font_size_override("font_size", 8)
		v.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
		grid.add_child(v)
	var back := Button.new()
	back.text = "Back"
	back.add_theme_font_size_override("font_size", 8)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func():
		panel.queue_free()
		return_focus.grab_focus.call_deferred())
	vb.add_child(back)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.grab_focus()

## The presentation: from the start or right to a part
func _show_presentation(back_to: Button) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var veil := ColorRect.new()
	veil.color = Color(0.03, 0.02, 0.05, 0.75)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(veil)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cc)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.sign_board(16, 10))
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)
	var heads := [["Presentation", 12, Color(1.0, 0.88, 0.5)], ["Another girl, another story. Your save is safe.", 8, Color(0.95, 0.9, 0.8)]]
	if ChaseEdition.on():
		heads = [["The Chase", 12, Color(1.0, 0.88, 0.5)]]
	for spec in heads:
		var l := GamePopup.label(spec[0], spec[1], spec[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
	var first: Button = null
	for spec in [["From the start", "show_forest", 0], ["Mountains: parkour", "show_pass", 0], ["Rocks: the lynx", "show_rocks", 0], ["Cave: the golem", "show_cave", 1]]:
		var stage: String = spec[1]
		var cp: int = spec[2]
		var b := GamePopup.button(spec[0], func():
			GameState.start_show(stage, cp)
			SceneLoader.change_scene(GameState.story_scene(stage)))
		b.custom_minimum_size = Vector2(170, 20)
		vb.add_child(b)
		if first == null:
			first = b
	var cancel := GamePopup.button("Back", func():
		layer.queue_free()
		back_to.grab_focus())
	cancel.custom_minimum_size = Vector2(170, 20)
	vb.add_child(cancel)
	first.grab_focus.call_deferred()
