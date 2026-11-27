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

var player_ref: CharacterBody2D = null

var refund_tween: Tween
var warning_tween: Tween

func _ready() -> void:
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

func _toggle_pause() -> void:
	var will_pause = not get_tree().paused
	get_tree().paused = will_pause
	if pause_menu:
		pause_menu.visible = will_pause
	if music_slider:
		music_slider.value = GameState.music_volume
	if sfx_slider:
		sfx_slider.value = GameState.sfx_volume
	if reduce_shake_check:
		reduce_shake_check.button_pressed = GameState.reduce_screen_shake
	if pause_return_village_button:
		pause_return_village_button.visible = (GameState.current_level_id != "")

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
			if color_rect:
				color_rect.color = f.form_color
			if lbl:
				lbl.text = "%d\n%s" % [i + 1, f.display_name]
		elif lbl:
			lbl.text = str(i + 1)
	if player_ref and "current_form" in player_ref and player_ref.current_form != null:
		update_form(player_ref.current_form)

func update_form(form: Resource) -> void:
	if form_label and form:
		form_label.text = "Form: %s (Cost: %d)" % [form.display_name, int(form.stamina_cost)]
	
	# Highlight any quick-slot assigned to the active form
	var slot_id = form.form_id if form else ""
	_set_slot_active(slot1_panel, GameState.get_slot_form_id(1) == slot_id)
	_set_slot_active(slot2_panel, GameState.get_slot_form_id(2) == slot_id)
	_set_slot_active(slot3_panel, GameState.get_slot_form_id(3) == slot_id)
	_set_slot_active(slot4_panel, GameState.get_slot_form_id(4) == slot_id)

func _set_slot_active(panel: PanelContainer, is_active: bool) -> void:
	if not panel:
		return
	panel.modulate = Color(1.2, 1.2, 1.2, 1.0) if is_active else Color(0.65, 0.65, 0.65, 0.7)

func update_chain_window(active: bool, time_left: float, max_time: float) -> void:
	if not chain_status_label or not chain_progress_bar:
		return
	
	if active and time_left > 0.0:
		chain_status_label.text = "Chain Window: ACTIVE (%.1fs)" % time_left
		chain_status_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.4))
		chain_progress_bar.visible = true
		chain_progress_bar.max_value = max_time
		chain_progress_bar.value = time_left
	else:
		chain_status_label.text = "Chain Window: INACTIVE"
		chain_status_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
		chain_progress_bar.visible = false

func show_refund(amount: float, source: String) -> void:
	if not refund_label:
		return
	
	if refund_tween and refund_tween.is_valid():
		refund_tween.kill()
	
	refund_label.text = "★ REFUND! +%d STAMINA (%s) ★" % [int(amount), source]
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
	
	warning_label.text = "⚠ " + reason + " ⚠"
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
		flight_label.text = "Flight: NO-FLY ZONE!"
		flight_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.4))
		flight_bar.visible = false
	elif is_limited:
		flight_label.text = "Flight Time: %.1fs" % time_left
		flight_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.25))
		flight_bar.visible = true
		flight_bar.max_value = max_time
		flight_bar.value = time_left
	else:
		flight_label.text = "Flight: UNLIMITED (∞)"
		flight_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.25))
		flight_bar.visible = false

func show_goal_reached() -> void:
	if goal_banner:
		goal_banner.visible = true

func update_collectibles(found: int, total: int) -> void:
	if collectible_label:
		collectible_label.visible = total > 0
		collectible_label.text = "★ %d / %d" % [found, total]

func update_tokens(amount: int) -> void:
	if token_label:
		token_label.text = "Tokens: %d" % amount

func show_level_complete(time_taken: float, found: int, total: int) -> void:
	if end_screen:
		end_screen.visible = true
	if end_time_label:
		var mins = int(time_taken) / 60
		var secs = fmod(time_taken, 60.0)
		end_time_label.text = "Time: %02d:%04.1f" % [mins, secs]
	if end_collectibles_label:
		end_collectibles_label.text = "Collectibles: %d / %d" % [found, total]
