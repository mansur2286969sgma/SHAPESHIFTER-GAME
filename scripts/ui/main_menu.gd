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
	add_child(fx)
	move_child(fx, idx + 4)
