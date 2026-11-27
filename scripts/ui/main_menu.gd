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
