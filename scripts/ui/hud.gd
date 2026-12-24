class_name HUD
extends CanvasLayer

## Minimal prototype HUD displaying stamina, current form, quick-slots,
## chain window countdown, and refund debug notifications.

@onready var hp_bar: ProgressBar = $Margin/VBox/HPContainer/HPBar
@onready var hp_val_label: Label = $Margin/VBox/HPContainer/HPValLabel
@onready var stamina_bar: ProgressBar = $Margin/VBox/StaminaContainer/StaminaBar
@onready var stamina_val_label: Label = $Margin/VBox/StaminaContainer/StaminaValLabel
@onready var form_label: Label = $Margin/VBox/FormLabel
@onready var slot1_panel: PanelContainer = $Margin/VBox/SlotsHBox/Slot1
@onready var slot2_panel: PanelContainer = $Margin/VBox/SlotsHBox/Slot2
@onready var slot3_panel: PanelContainer = $Margin/VBox/SlotsHBox/Slot3
@onready var slot4_panel: PanelContainer = $Margin/VBox/SlotsHBox/Slot4
@onready var chain_status_label: Label = $Margin/VBox/ChainStatusLabel
@onready var chain_progress_bar: ProgressBar = $Margin/VBox/ChainProgressBar
@onready var refund_label: Label = $Margin/VBox/RefundLabel
@onready var warning_label: Label = $Margin/VBox/WarningLabel
@onready var free_switch_label: Label = $Margin/VBox/FreeSwitchLabel
@onready var flight_label: Label = $Margin/VBox/FlightLabel
@onready var flight_bar: ProgressBar = $Margin/VBox/FlightBar
@onready var goal_banner: Label = $GoalBanner
@onready var collectible_label: Label = $CollectibleLabel
@onready var token_label: Label = $TokenLabel
@onready var end_screen: PanelContainer = $EndScreen
@onready var end_time_label: Label = $EndScreen/Margin/VBox/EndTime
@onready var end_collectibles_label: Label = $EndScreen/Margin/VBox/EndCollectibles
@onready var restart_button: Button = $EndScreen/Margin/VBox/RestartButton
@onready var return_village_button: Button = $EndScreen/Margin/VBox/ReturnToVillageButton
@onready var pause_menu: PanelContainer = $PauseMenu
@onready var music_slider: HSlider = get_node_or_null("PauseMenu/Margin/VBox/MusicBox/MusicSlider")
@onready var sfx_slider: HSlider = get_node_or_null("PauseMenu/Margin/VBox/SFXBox/SFXSlider")
@onready var reduce_shake_check: CheckBox = get_node_or_null("PauseMenu/Margin/VBox/ReduceShakeCheck")
@onready var resume_button: Button = $PauseMenu/Margin/VBox/ResumeButton
@onready var pause_return_village_button: Button = $PauseMenu/Margin/VBox/PauseReturnVillageButton
@onready var pause_main_menu_button: Button = $PauseMenu/Margin/VBox/PauseMainMenuButton
@onready var form_wheel: Control = $FormWheel

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

var player_ref: CharacterBody2D = null
var _hearts: Array = []
var _heart_full: Texture2D = null
var _heart_empty: Texture2D = null
var _heart_half: Texture2D = null
var _slot_icons: Array = []
var _slot_styles: Array = []

var refund_tween: Tween
var warning_tween: Tween

func _ready() -> void:
	add_to_group("hud")
	_restyle_hud()
	if refund_label:
		refund_label.visible = false
	if warning_label:
		warning_label.visible = false
	if chain_progress_bar:
		chain_progress_bar.visible = false
	if free_switch_label:
		free_switch_label.visible = false
	if flight_label:
		flight_label.visible = false
	if flight_bar:
		flight_bar.visible = false
	if goal_banner:
		goal_banner.visible = false
	if collectible_label:
		collectible_label.visible = false
	if end_screen:
		end_screen.visible = false
	if restart_button:
		restart_button.pressed.connect(func(): get_tree().reload_current_scene())
	if return_village_button:
		return_village_button.pressed.connect(func(): SceneLoader.change_scene(GameState.HUB_SCENE))
	
	if pause_menu:
		pause_menu.visible = false
	if music_slider:
		music_slider.value = GameState.music_volume
		music_slider.value_changed.connect(func(v: float): GameState.set_music_volume(v))
	if sfx_slider:
		sfx_slider.value = GameState.sfx_volume
		sfx_slider.value_changed.connect(func(v: float): GameState.set_sfx_volume(v))
	if reduce_shake_check:
		reduce_shake_check.button_pressed = GameState.reduce_screen_shake
		reduce_shake_check.toggled.connect(func(val: bool): GameState.set_reduce_screen_shake(val))
	if resume_button:
		resume_button.pressed.connect(_toggle_pause)
	if pause_return_village_button:
		pause_return_village_button.pressed.connect(func():
			get_tree().paused = false
			SceneLoader.change_scene(GameState.HUB_SCENE)
		)
	if pause_main_menu_button:
		pause_main_menu_button.pressed.connect(func():
			get_tree().paused = false
			SceneLoader.change_scene(GameState.MAIN_MENU_SCENE)
		)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		# Don't pause if level end screen is already open
		if end_screen and end_screen.visible:
			return
		_toggle_pause()
		get_viewport().set_input_as_handled()
	elif get_tree().paused or player_ref == null or PlayerInput.locked:
		return
	elif event.is_action_pressed("body_menu"):
		BodyPanel.open(self)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("test_panel") and GameState.test_mode:
		TestPanel.open(self, player_ref)
		get_viewport().set_input_as_handled()

func _toggle_pause() -> void:
	var will_pause = not get_tree().paused
	get_tree().paused = will_pause
	if pause_menu:
		pause_menu.visible = will_pause
	if will_pause:
		_refresh_pause_stats()
		if resume_button:
			resume_button.grab_focus.call_deferred()
	if music_slider:
		music_slider.value = GameState.music_volume
	if sfx_slider:
		sfx_slider.value = GameState.sfx_volume
	if reduce_shake_check:
		reduce_shake_check.button_pressed = GameState.reduce_screen_shake
	if pause_return_village_button:
		pause_return_village_button.visible = GameState.current_level_id != "" and (GameState.story_stage == "" or GameState.test_mode)

func setup_player(player: CharacterBody2D) -> void:
	if not player:
		return
	player_ref = player
	if form_wheel and form_wheel.has_method("setup_player"):
		form_wheel.setup_player(player)
	if not GameState.quick_slots_changed.is_connected(_on_quick_slots_changed):
		GameState.quick_slots_changed.connect(_on_quick_slots_changed)
	if not GameState.tokens_changed.is_connected(update_tokens):
		GameState.tokens_changed.connect(update_tokens)
	
	if player.has_signal("hp_changed"):
		player.hp_changed.connect(update_hp)
	if player.has_signal("stamina_changed"):
		player.stamina_changed.connect(update_stamina)
	if player.has_signal("form_changed"):
		player.form_changed.connect(update_form)
	if player.has_signal("chain_window_updated"):
		player.chain_window_updated.connect(update_chain_window)
	if player.has_signal("refund_triggered"):
		player.refund_triggered.connect(show_refund)
	if player.has_signal("transformation_refused"):
		player.transformation_refused.connect(show_warning)
	if player.has_signal("free_switching_changed"):
		player.free_switching_changed.connect(update_free_switching)
	if player.has_signal("flight_status_changed"):
		player.flight_status_changed.connect(update_flight_status)
	if player.has_signal("spark_collected"):
		player.spark_collected.connect(_on_spark_streak)
	if get_node_or_null("StyleMeter") == null:
		var sm := StyleMeter.new()
		sm.name = "StyleMeter"
		add_child(sm)
		sm.bind_player(player)
	
	if GameState.test_mode:
		_add_test_badge()
	if player is Player and get_node_or_null("WeaponBar") == null:
		var wb := WeaponBar.new()
		wb.name = "WeaponBar"
		wb.position = Vector2(5, 48)
		add_child(wb)
		wb.bind_player(player)
	
	# Initial updates
	if "current_hp" in player and "max_hp" in player:
		update_hp(player.current_hp, player.max_hp)
	if "current_stamina" in player and "max_stamina" in player:
		update_stamina(player.current_stamina, player.max_stamina)
	refresh_quick_slots()
	update_tokens(GameState.tokens)
	if "current_form" in player and player.current_form != null:
		update_form(player.current_form)

func update_hp(current: int, max_val: int) -> void:
	if hp_bar:
		hp_bar.max_value = max_val
		hp_bar.value = current
	if hp_val_label:
		hp_val_label.text = "%d / %d" % [current, max_val]
	# Heart icons
	var row: HBoxContainer = get_node_or_null("Margin/VBox/HPContainer")
	if row == null or _heart_full == null:
		return
	while _hearts.size() < max_val:
		var tr := TextureRect.new()
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.stretch_mode = TextureRect.STRETCH_KEEP
		row.add_child(tr)
		_hearts.append(tr)
	# Health is a fraction shared between forms: show it in half hearts.
	var halves := current * 2
	if player_ref and "hp_frac" in player_ref:
		halves = 0 if player_ref.hp_frac <= 0.0 else maxi(1, int(floor(player_ref.hp_frac * max_val * 2.0 + 0.001)))
	for i in _hearts.size():
		var h: TextureRect = _hearts[i]
		h.visible = i < max_val
		var was_full: bool = h.texture == _heart_full
		var tex := _heart_empty
		if halves >= (i + 1) * 2:
			tex = _heart_full
		elif halves == i * 2 + 1 and _heart_half:
			tex = _heart_half
		h.texture = tex
		if was_full and tex != _heart_full:
			# Lost heart: little pop
			h.pivot_offset = Vector2(4, 4)
			h.scale = Vector2(1.6, 1.6)
			create_tween().tween_property(h, "scale", Vector2.ONE, 0.25)

func update_stamina(current: float, max_val: float) -> void:
	if stamina_bar:
		stamina_bar.max_value = max_val
		stamina_bar.value = current
	if stamina_val_label:
		stamina_val_label.text = "%d / %d" % [int(current), int(max_val)]

func _on_quick_slots_changed(_slots: Array) -> void:
	refresh_quick_slots()

func refresh_quick_slots() -> void:
	var panels = [slot1_panel, slot2_panel, slot3_panel, slot4_panel]
	var forms_map = player_ref.available_forms if (player_ref and "available_forms" in player_ref) else {}
	for i in range(4):
		var panel: PanelContainer = panels[i]
		if not panel:
			continue
		var fid = GameState.get_slot_form_id(i + 1)
		var color_rect = panel.get_node_or_null("Color")
		var lbl = panel.get_node_or_null("Label")
		if forms_map.has(fid):
			var f = forms_map[fid]
			panel.visible = f.unlocked   # animals the story has not opened yet are not shown
			if color_rect:
				color_rect.color = f.form_color
			if lbl:
				lbl.text = Settings.binding_text("transform_%d" % (i + 1)) if i > 0 else ""
			if i < _slot_icons.size():
				var icon_tex = _form_icon(f)
				_slot_icons[i].texture = icon_tex
				if color_rect:
					color_rect.visible = icon_tex == null
		elif lbl:
			lbl.text = Settings.binding_text("transform_%d" % (i + 1)) if i > 0 else ""
	if player_ref and "current_form" in player_ref and player_ref.current_form != null:
		update_form(player_ref.current_form)

func update_form(form: Resource) -> void:
	if form_label and form:
		form_label.text = tr("Form: %s (Cost: %d)") % [tr(form.display_name), int(form.stamina_cost)]
	
	# Highlight any quick-slot assigned to the active form
	var slot_id = form.form_id if form else ""
	_set_slot_active(slot1_panel, GameState.get_slot_form_id(1) == slot_id)
	_set_slot_active(slot2_panel, GameState.get_slot_form_id(2) == slot_id)
	_set_slot_active(slot3_panel, GameState.get_slot_form_id(3) == slot_id)
	_set_slot_active(slot4_panel, GameState.get_slot_form_id(4) == slot_id)

func _set_slot_active(panel: PanelContainer, is_active: bool) -> void:
	if not panel:
		return
	panel.modulate = Color.WHITE if is_active else Color(0.7, 0.7, 0.75, 0.75)
	var sb = panel.get_theme_stylebox("panel")
	if sb is StyleBoxFlat:
		(sb as StyleBoxFlat).border_color = Color(1.0, 0.84, 0.35) if is_active else Color(0.35, 0.38, 0.46)

func update_chain_window(active: bool, time_left: float, max_time: float) -> void:
	if not chain_status_label or not chain_progress_bar:
		return
	
	if active and time_left > 0.0:
		chain_status_label.visible = true
		chain_status_label.text = tr("COMBO %.1fs") % time_left
		chain_status_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
		chain_progress_bar.visible = true
		chain_progress_bar.max_value = max_time
		chain_progress_bar.value = time_left
	else:
		# Nothing to show when no combo window is running
		chain_status_label.visible = false
		chain_progress_bar.visible = false

func show_refund(amount: float, source: String) -> void:
	if not refund_label:
		return
	
	if refund_tween and refund_tween.is_valid():
		refund_tween.kill()
	
	refund_label.text = tr("★ REFUND! +%d STAMINA (%s) ★") % [int(amount), tr(source)]
	refund_label.visible = true
	refund_label.modulate.a = 1.0
	
	refund_tween = create_tween()
	refund_tween.tween_interval(1.2)
	refund_tween.tween_property(refund_label, "modulate:a", 0.0, 0.4)
	refund_tween.tween_callback(func(): refund_label.visible = false)

func show_warning(reason: String) -> void:
	if not warning_label:
		return
	
	if warning_tween and warning_tween.is_valid():
		warning_tween.kill()
	
	warning_label.text = "⚠ " + tr(reason) + " ⚠"
	warning_label.visible = true
	warning_label.modulate.a = 1.0
	
	warning_tween = create_tween()
	warning_tween.tween_interval(1.0)
	warning_tween.tween_property(warning_label, "modulate:a", 0.0, 0.3)
	warning_tween.tween_callback(func(): warning_label.visible = false)

func update_free_switching(enabled: bool) -> void:
	if free_switch_label:
		free_switch_label.visible = enabled

func update_flight_status(is_bird: bool, is_limited: bool, time_left: float, max_time: float, in_no_fly: bool) -> void:
	if not flight_label or not flight_bar:
		return
	if not is_bird:
		flight_label.visible = false
		flight_bar.visible = false
		return
	
	flight_label.visible = true
	if in_no_fly:
		flight_label.text = "WIND: can't fly here!"
		flight_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.4))
		flight_bar.visible = false
	elif is_limited:
		flight_label.text = tr("Flight Time: %.1fs") % time_left
		flight_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.25))
		flight_bar.visible = true
		flight_bar.max_value = max_time
		flight_bar.value = time_left
	else:
		flight_label.visible = false
		flight_bar.visible = false

func show_goal_reached() -> void:
	if goal_banner:
		goal_banner.visible = true

func update_collectibles(found: int, total: int) -> void:
	if collectible_label:
		collectible_label.visible = total > 0
		collectible_label.text = "◆ %d / %d" % [found, total]

func update_tokens(amount: int) -> void:
	if token_label:
		token_label.visible = GameState.story_stage == "" or GameState.test_mode
	if token_label:
		token_label.text = tr("✿ %d tokens") % amount

func show_level_complete(time_taken: float, found: int, total: int) -> void:
	if end_screen:
		end_screen.visible = true
		if return_village_button:
			return_village_button.grab_focus.call_deferred()
	if end_time_label:
		var mins = int(time_taken) / 60
		var secs = fmod(time_taken, 60.0)
		end_time_label.text = tr("Time: %02d:%04.1f") % [mins, secs]
	if end_collectibles_label:
		end_collectibles_label.text = tr("Collectibles: %d / %d") % [found, total]
		end_collectibles_label.visible = total > 0
	if total > 0:
		_show_stars()

func _show_stars() -> void:
	var vbox = get_node_or_null("EndScreen/Margin/VBox")
	if vbox == null:
		return
	var stars: int = GameState.last_stars
	var lbl: Label = vbox.get_node_or_null("StarsLabel")
	if lbl == null:
		lbl = Label.new()
		lbl.name = "StarsLabel"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		lbl.add_theme_color_override("font_outline_color", Color(0.15, 0.1, 0.02))
		lbl.add_theme_constant_override("outline_size", 3)
		vbox.add_child(lbl)
		vbox.move_child(lbl, 1)
		var hint := Label.new()
		hint.name = "StarsHint"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 6)
		hint.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
		vbox.add_child(hint)
		vbox.move_child(hint, 2)
	var par: float = float(GameState.LEVEL_PAR_TIMES.get(GameState.current_level_id, 0.0))
	(vbox.get_node("StarsHint") as Label).text = tr("★ finish   ★ all gems   ★ under %d:%02d") % [int(par) / 60, int(par) % 60]
	lbl.text = ""
	# Reveal the stars one by one
	var tw = create_tween()
	for k in 3:
		var shown := k + 1
		tw.tween_callback(func():
			lbl.text = GameState.stars_text(mini(shown, stars)) if shown <= stars else GameState.stars_text(stars)
			var am = get_node_or_null("/root/AudioManager")
			if am and shown <= stars and am.has_method("play_sfx_pitch"):
				am.play_sfx_pitch("star", 1.0 + shown * 0.12, 0.0)
		)
		tw.tween_interval(0.35)


## ---------------------------------------------------------------------------
## Visual restyle (keeps all node paths, so older code keeps working)
## ---------------------------------------------------------------------------
func _restyle_hud() -> void:
	_heart_full = _make_heart(Color(0.93, 0.27, 0.33), Color(1.0, 0.62, 0.62))
	_heart_empty = _make_heart(Color(0.22, 0.2, 0.26), Color(0.32, 0.3, 0.36))
	_heart_half = _make_heart(Color(0.93, 0.27, 0.33), Color(1.0, 0.62, 0.62), 4, Color(0.22, 0.2, 0.26))
	for n in ["Margin/VBox/HPContainer/HPLabel", "Margin/VBox/HPContainer/HPBar", "Margin/VBox/HPContainer/HPValLabel",
			"Margin/VBox/StaminaContainer/StaminaValLabel", "Margin/VBox/FormLabel"]:
		var node = get_node_or_null(n)
		if node:
			node.visible = false
	var hp_row: HBoxContainer = get_node_or_null("Margin/VBox/HPContainer")
	if hp_row:
		hp_row.add_theme_constant_override("separation", 1)
	var stm_label: Label = get_node_or_null("Margin/VBox/StaminaContainer/StaminaLabel")
	if stm_label:
		stm_label.text = "⚡"
		stm_label.custom_minimum_size = Vector2(8, 0)
		stm_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	if stamina_bar:
		stamina_bar.custom_minimum_size = Vector2(70, 5)
		var fg := StyleBoxFlat.new()
		fg.bg_color = Color(0.98, 0.78, 0.25)
		fg.set_corner_radius_all(2)
		fg.border_width_bottom = 1
		fg.border_color = Color(0.8, 0.5, 0.12)
		stamina_bar.add_theme_stylebox_override("fill", fg)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.08, 0.08, 0.12, 0.85)
		bg.set_corner_radius_all(2)
		bg.set_border_width_all(1)
		bg.border_color = Color(0.25, 0.25, 0.32)
		stamina_bar.add_theme_stylebox_override("background", bg)
	if chain_status_label:
		chain_status_label.visible = false
	# Slots: dark rounded tiles with the form's sprite and a small key number
	for i in 4:
		var panel: PanelContainer = get_node_or_null("Margin/VBox/SlotsHBox/Slot%d" % (i + 1))
		if panel == null:
			continue
		panel.custom_minimum_size = Vector2(22, 20)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.09, 0.13, 0.85)
		sb.set_border_width_all(1)
		sb.border_color = Color(0.35, 0.38, 0.46)
		sb.set_corner_radius_all(3)
		panel.add_theme_stylebox_override("panel", sb)
		var icon := TextureRect.new()
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(20, 18)
		panel.add_child(icon)
		panel.move_child(icon, 1)
		_slot_icons.append(icon)
		var lbl: Label = panel.get_node_or_null("Label")
		if lbl:
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			lbl.add_theme_font_size_override("font_size", 5)
			lbl.add_theme_constant_override("outline_size", 2)
	for l in [collectible_label, token_label]:
		if l:
			l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
			l.add_theme_constant_override("outline_size", 2)

func _form_icon(f: Resource) -> Texture2D:
	var fid: String = f.form_id
	if fid == "human" and "use_female_variant" in f and f.use_female_variant:
		fid = "human_female"
	var tex = SpriteLoaderClass.load_texture_safe("res://assets/sprites/%s/idle.png" % fid)
	if tex == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(0, 0, f.frame_size.x, f.frame_size.y)
	return at

## 8x7 pixel heart
static func _make_heart(col: Color, hi: Color, split_x: int = 99, empty_col: Color = Color.BLACK) -> Texture2D:
	var rows = [
		".##.##..",
		"#h######",
		"#h######",
		"########",
		".######.",
		"..####..",
		"...##...",
	]
	var img := Image.create(9, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline := Color(0.08, 0.05, 0.08)
	for y in rows.size():
		for x in rows[y].length():
			var ch: String = rows[y][x]
			if ch == ".":
				continue
			if x >= split_x:
				img.set_pixel(x, y, empty_col)
			else:
				img.set_pixel(x, y, hi if ch == "h" else col)
	# 1px outline around the shape
	var out := img.duplicate()
	for y in 8:
		for x in 9:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < 9 and q.y < 8 and img.get_pixel(q.x, q.y).a > 0.0:
					out.set_pixel(x, y, outline)
					break
	return ImageTexture.create_from_image(out)

var _streak_label: Label = null
var _streak_tween: Tween = null

func _on_spark_streak(streak: int) -> void:
	if streak < 2:
		return
	if _streak_label == null:
		_streak_label = Label.new()
		_streak_label.add_theme_font_size_override("font_size", 9)
		_streak_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.4))
		_streak_label.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.02))
		_streak_label.add_theme_constant_override("outline_size", 3)
		_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_streak_label.size = Vector2(80, 14)
		_streak_label.position = Vector2(200, 30)
		_streak_label.pivot_offset = Vector2(40, 7)
		add_child(_streak_label)
	_streak_label.text = "✦ x%d" % streak
	_streak_label.visible = true
	_streak_label.modulate.a = 1.0
	_streak_label.scale = Vector2(1.5, 1.5)
	if _streak_tween and _streak_tween.is_valid():
		_streak_tween.kill()
	_streak_tween = create_tween()
	_streak_tween.tween_property(_streak_label, "scale", Vector2.ONE, 0.15)
	_streak_tween.tween_interval(0.8)
	_streak_tween.tween_property(_streak_label, "modulate:a", 0.0, 0.4)


## Short dark flash + "Ouch!" when the player falls / faints and respawns
func flash_death() -> void:
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("death", 0.0)
	var r := ColorRect.new()
	r.color = Color(0.0, 0.0, 0.02, 0.85)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	var l := Label.new()
	l.text = "Ouch!"
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(1.0, 0.55, 0.5))
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(200, 120)
	l.size = Vector2(80, 20)
	r.add_child(l)
	var tw = r.create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(r, "modulate:a", 0.0, 0.45)
	tw.tween_callback(r.queue_free)

## First-time controls card (Forest). Fades out after a while or once the player has moved around.
func show_controls_tutorial() -> void:
	var panel := PanelContainer.new()
	panel.name = "ControlsTutorial"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.1, 0.88)
	sb.border_color = Color(0.95, 0.85, 0.55, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	var B := func(a: String) -> String: return Settings.binding_text(a, 0)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.text = tr("%s / %s  move     %s  jump     %s  light attack     %s  heavy attack     %s  ability / dash     %s  block\nWings: press and hold %s in the air to glide     %s  body parts     %s  pick up\nhold %s + point or scroll  form wheel     %s  next form     1-3  weapons     4-6  animals\nMix light and heavy hits into strings and switch animals mid-string: the combo carries on!") % [B.call("move_left"), B.call("move_right"), B.call("jump"), B.call("attack"), B.call("dive_attack"), B.call("dash"), B.call("block"), B.call("jump"), B.call("body_menu"), B.call("interact"), B.call("form_wheel"), B.call("form_next")]
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(l)
	add_child(panel)
	panel.position = Vector2(60, 204)
	panel.size = Vector2(360, 0)
	panel.modulate.a = 0.0
	var tw = panel.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.4)
	tw.tween_interval(9.0)
	tw.tween_property(panel, "modulate:a", 0.0, 0.6)
	tw.tween_callback(panel.queue_free)


## ---------------------------------------------------------------------------
## Boss health bar
## ---------------------------------------------------------------------------
var _boss_bar: ProgressBar = null
var _boss_label: Label = null

func show_boss_bar(boss_name: String, max_hp: int) -> void:
	var tut := get_node_or_null("ControlsTutorial")
	if tut:
		tut.queue_free()
	if _boss_bar == null:
		_boss_label = Label.new()
		_boss_label.add_theme_font_size_override("font_size", 8)
		_boss_label.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
		_boss_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
		_boss_label.add_theme_constant_override("outline_size", 3)
		_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_label.position = Vector2(140, 240)
		_boss_label.size = Vector2(200, 10)
		add_child(_boss_label)
		_boss_bar = ProgressBar.new()
		_boss_bar.show_percentage = false
		_boss_bar.position = Vector2(140, 252)
		_boss_bar.size = Vector2(200, 7)
		var fg := StyleBoxFlat.new()
		fg.bg_color = Color(0.55, 0.8, 1.0)
		fg.set_corner_radius_all(2)
		_boss_bar.add_theme_stylebox_override("fill", fg)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.06, 0.07, 0.12, 0.9)
		bg.set_border_width_all(1)
		bg.border_color = Color(0.3, 0.35, 0.5)
		bg.set_corner_radius_all(2)
		_boss_bar.add_theme_stylebox_override("background", bg)
		add_child(_boss_bar)
	_boss_label.text = boss_name
	_boss_bar.max_value = max_hp
	_boss_bar.value = max_hp
	_boss_label.visible = true
	_boss_bar.visible = true

func update_boss_bar(hp: int, max_hp: int) -> void:
	if _boss_bar:
		_boss_bar.max_value = max_hp
		create_tween().tween_property(_boss_bar, "value", float(hp), 0.2)

## Big boss title card ("YETI — Guardian of the Summit")
func show_boss_intro(title: String, subtitle: String) -> void:
	var box := VBoxContainer.new()
	box.name = "BossIntro"
	box.anchor_left = 0.0
	box.anchor_right = 1.0
	box.anchor_top = 0.3
	box.anchor_bottom = 0.3
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	t.add_theme_color_override("font_outline_color", Color.BLACK)
	t.add_theme_constant_override("outline_size", 5)
	box.add_child(t)
	var s := Label.new()
	s.text = subtitle
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_font_size_override("font_size", 9)
	s.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	s.add_theme_color_override("font_outline_color", Color.BLACK)
	s.add_theme_constant_override("outline_size", 3)
	box.add_child(s)
	box.modulate.a = 0.0
	box.scale = Vector2(1.0, 1.0)
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(box, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.5)
	tw.tween_property(box, "modulate:a", 0.0, 0.4)
	tw.tween_callback(box.queue_free)

func hide_boss_bar() -> void:
	if _boss_bar:
		_boss_bar.visible = false
		_boss_label.visible = false

# --- level stats in the pause menu + speedrun timer -------------------------

var _pause_stats: Label = null
var _timer_label: Label = null

func _level_node() -> Node:
	var p := get_parent()
	return p if p and "elapsed_time" in p else null

static func _fmt_time(t: float) -> String:
	return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]

func _refresh_pause_stats() -> void:
	var lvl := _level_node()
	if _pause_stats == null:
		var vbox := get_node_or_null("PauseMenu/Margin/VBox")
		if vbox == null:
			return
		_pause_stats = Label.new()
		_pause_stats.name = "PauseStats"
		_pause_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_pause_stats.add_theme_font_size_override("font_size", 6)
		_pause_stats.add_theme_color_override("font_color", Color(0.8, 0.85, 0.95))
		vbox.add_child(_pause_stats)
		vbox.move_child(_pause_stats, 1)
		# "Forms" journal button under Resume
		var fb := Button.new()
		fb.name = "FormsButton"
		fb.text = "Forms"
		if resume_button:
			fb.add_theme_font_size_override("font_size", resume_button.get_theme_font_size("font_size"))
		fb.pressed.connect(func():
			var j := FormJournal.open(self)
			j.closed.connect(func(): fb.grab_focus.call_deferred()))
		vbox.add_child(fb)
		if resume_button:
			vbox.move_child(fb, resume_button.get_index() + 1)
		# make room for the stats
		if pause_menu:
			pause_menu.offset_top = -122.0
			pause_menu.offset_bottom = 122.0
			pause_menu.offset_left = -104.0
			pause_menu.offset_right = 104.0
	if lvl == null:
		_pause_stats.visible = false
		return
	_pause_stats.visible = true
	var lid: String = str(lvl.level_id) if "level_id" in lvl else GameState.current_level_id
	var lines: Array = [tr(GameState.LEVEL_NAMES.get(lid, ""))]
	var row: Array = [tr("Time: %s") % _fmt_time(lvl.elapsed_time)]
	if "collectibles_found" in lvl and "total_collectibles" in lvl:
		row.append(tr("Crystals: %d / %d") % [lvl.collectibles_found, lvl.total_collectibles])
	row.append(tr("Falls: %d") % GameState.level_deaths)
	lines.append("  ·  ".join(row))
	var best := GameState.get_best_time(lid)
	if best > 0.0:
		lines.append(tr("Best: %s   %s") % [_fmt_time(best), GameState.stars_text(GameState.get_best_stars(lid))])
	_pause_stats.text = "\n".join(lines)

var _progress: LevelProgress = null
var _ng_badge: Label = null

## Small "NG+1" badge in the corner during New Game+
func _update_ng_badge() -> void:
	if GameState.ng_plus <= 0 or _ng_badge != null:
		return
	_ng_badge = Label.new()
	_ng_badge.name = "NGBadge"
	_ng_badge.text = GameState.ng_label()
	_ng_badge.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_ng_badge.anchor_left = 1.0
	_ng_badge.anchor_right = 1.0
	_ng_badge.offset_left = -60
	_ng_badge.offset_right = -6
	_ng_badge.offset_top = 28
	_ng_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ng_badge.add_theme_font_size_override("font_size", 8)
	_ng_badge.add_theme_color_override("font_color", Color(1.0, 0.55, 0.95))
	_ng_badge.add_theme_color_override("font_outline_color", Color.BLACK)
	_ng_badge.add_theme_constant_override("outline_size", 3)
	add_child(_ng_badge)

func _process(_delta: float) -> void:
	_update_ng_badge()
	var lvl := _level_node()
	if _progress == null and lvl != null and player_ref != null:
		_progress = LevelProgress.new()
		_progress.name = "LevelProgress"
		add_child(_progress)
		_progress.setup(lvl, player_ref)
	var want := Settings.show_timer and lvl != null
	if want and _timer_label == null:
		_timer_label = Label.new()
		_timer_label.name = "SpeedrunTimer"
		_timer_label.anchor_left = 0.5
		_timer_label.anchor_right = 0.5
		_timer_label.offset_left = -40
		_timer_label.offset_right = 40
		_timer_label.offset_top = 4
		_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_timer_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_timer_label.add_theme_font_size_override("font_size", 9)
		_timer_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
		_timer_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_timer_label.add_theme_constant_override("outline_size", 3)
		add_child(_timer_label)
	if _timer_label:
		_timer_label.visible = want
		if want:
			var t: float = lvl.elapsed_time
			var par: float = float(GameState.LEVEL_PAR_TIMES.get(str(lvl.level_id) if "level_id" in lvl else "", 0.0))
			_timer_label.text = _fmt_time(t)
			_timer_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75) if par <= 0.0 or t <= par else Color(1.0, 0.55, 0.5))

## Small reminder that nothing here touches the story save
func _add_test_badge() -> void:
	if get_node_or_null("TestBadge"):
		return
	var l := Label.new()
	l.name = "TestBadge"
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.text = tr("TEST MODE   %s: panel") % Settings.binding_text("test_panel", 0)
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", Color(0.55, 1.0, 0.75))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 3)
	l.position = Vector2(8, 256)
	add_child(l)
