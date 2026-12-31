class_name Dlc

## "Heart of Stone": the story after the finale. The necromancer has found people who believe him,
## and a spirit has entered a mountain. It goes on in the same save; the main menu has its own tab.

## stage -> the name in the menu
const PARTS := [["dlc_road", "1. The road that shakes"], ["dlc_chapel", "2. The drowned chapel"], ["dlc_burrow", "3. The burrows"], ["dlc_crag", "4. The crag"], ["dlc_giant", "5. The stone giant"], ["dlc_mask", "6. The mask"]]

static func data() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("dlc") is Dictionary:
		f["dlc"] = {"step": 0, "done": false}
	return f["dlc"]

## Open after the last fight of the first story
static func open_for(friends: Dictionary) -> bool:
	return friends.get("lair") is Dictionary and str(friends["lair"].get("end", "")) != ""

static func start(stage: String) -> void:
	GameState.set_story_stage(stage)
	SceneLoader.change_scene(GameState.story_scene(stage))


## The tab in the main menu
class Tab extends CanvasLayer:
	signal closed()

	func _ready() -> void:
		layer = 20
		var veil := ColorRect.new()
		veil.color = Color(0.03, 0.02, 0.05, 0.75)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(veil)
		var cc := CenterContainer.new()
		cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(cc)
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UIStyle.sign_board(16, 10))
		cc.add_child(panel)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		panel.add_child(vb)
		var world: Dictionary = SaveManager.load_game().get("world", {}) if SaveManager.has_save() else {}
		var friends: Dictionary = world.get("friends", {})
		var open := Dlc.open_for(friends)
		var mine: Dictionary = friends.get("dlc", {"step": 0, "done": false})
		for spec in [["Heart of Stone", 12, Color("c98aff")], ["The necromancer has found those who believe him. And something in the mountains has opened its eyes." if open else "The story goes on after the finale. First finish the main game.", 8, Color(0.95, 0.9, 0.8)]]:
			var l := GamePopup.label(spec[0], spec[1], spec[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 250
			vb.add_child(l)
		var first: Button = null
		if open:
			for i in Dlc.PARTS.size():
				if i > int(mine.get("step", 0)):
					break
				var stage: String = Dlc.PARTS[i][0]
				var b := GamePopup.button(Dlc.PARTS[i][1], func():
					GameState.continue_game()
					Dlc.start(stage))
				b.custom_minimum_size = Vector2(190, 18)
				b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				vb.add_child(b)
				first = b
			var home := GamePopup.button("Back to the village", func():
				GameState.continue_game()
				Dlc.start("demo_world"))
			home.custom_minimum_size = Vector2(190, 18)
			home.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			vb.add_child(home)
		var back := GamePopup.button("Back", _close)
		back.custom_minimum_size = Vector2(190, 18)
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(back)
		(first if first else back).grab_focus.call_deferred()

	func _close() -> void:
		closed.emit()
		queue_free()

	func _unhandled_input(e: InputEvent) -> void:
		if e.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_close()
