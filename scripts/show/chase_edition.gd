class_name ChaseEdition
extends RefCounted

## "SHAPESHIFTER: The Chase": the browser build for itch.io. It is the presentation alone, with its
## own short menu. Switched on by the "chase" feature of the export preset "Web: The Chase";
## the full game never sees any of this.

static func on() -> bool:
	return OS.has_feature("chase")

static func build_menu(menu: MainMenu) -> void:
	var box := menu.get_node("Center/VBox") as VBoxContainer
	for c in box.get_children():
		if c is Button:
			c.visible = false
	(box.get_node("Subtitle") as Label).text = "The Chase"
	(box.get_node("Subtitle") as Label).add_theme_font_size_override("font_size", 12)
	var first: Button = null
	for spec in [
		["Play", func(): _start("show_forest", 0)],
		["Choose a part", func(): menu._show_presentation(box.get_node("ChaseParts"))],
		["Settings", func(): SettingsPanel.open(menu)],
		["English / Русский", func():
			Settings.set_language("en" if TranslationServer.get_locale().begins_with("ru") else "ru")
			menu.get_tree().reload_current_scene()],
	]:
		var b := menu.quit_btn.duplicate() as Button
		b.name = "ChaseParts" if spec[0] == "Choose a part" else "Chase%d" % box.get_child_count()
		b.text = spec[0]
		b.visible = true
		b.pressed.connect(spec[1])
		box.add_child(b)
		if first == null:
			first = b
			b.add_theme_color_override("font_color", Color(1.0, 0.72, 0.4))
	for text in ["Move: A D   Jump: Space   Dash: Shift", "Attack: LMB   Heavy: RMB   Lynx: 4   Pause: Esc"]:
		var l := GamePopup.label(text, 7, UIStyle.CREAM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", UIStyle.DARK)
		l.add_theme_constant_override("outline_size", 3)
		box.add_child(l)
	first.grab_focus.call_deferred()

static func _start(stage: String, checkpoint: int) -> void:
	GameState.start_show(stage, checkpoint)
	SceneLoader.change_scene(GameState.story_scene(stage))
