class_name Runs

## The board of runs in the village: movement against the clock, with a ghost of the best try.
## Nothing here is needed for the story.

## Those with "spirit" are the trials of the animals (SpiritTrial): they start at the stones in the free world.
const LIST := {
	"boar": {"name": "The boar", "text": "Catch it before the forest ends", "stage": "run_boar", "gold": 32.0, "silver": 40.0, "bronze": 60.0},
	"river": {"name": "The river", "text": "Down the river on loose rafts", "stage": "run_river", "gold": 36.0, "silver": 44.0, "bronze": 65.0},
	"crowns": {"name": "Crowns", "text": "Through the crowns, against the clock", "stage": "chapter3_canopy", "gold": 42.0, "silver": 52.0, "bronze": 75.0},
	"pass": {"name": "Pass", "text": "Over the mountain, against the clock", "stage": "chapter3_pass", "gold": 58.0, "silver": 70.0, "bronze": 100.0},
	"eagle": {"name": "The eagle", "text": "Through all the rings of cloud", "stage": "run_eagle", "gold": 28.0, "silver": 36.0, "bronze": 55.0, "form": "bird"},
	"chain": {"name": "The dance", "text": "Seven animals, one road", "stage": "run_chain", "gold": 38.0, "silver": 50.0, "bronze": 80.0},
	"arena": {"name": "The circle", "text": "Four old enemies, one after another", "stage": "run_arena", "gold": 100.0, "silver": 140.0, "bronze": 220.0},
	"fox": {"name": "The trail of the fox", "stage": "trial_fox", "gold": 24.0, "silver": 32.0, "bronze": 55.0, "spirit": "fox"},
	"tiger": {"name": "The mountain of the tiger", "stage": "trial_tiger", "gold": 34.0, "silver": 44.0, "bronze": 75.0, "spirit": "tiger"},
	"squirrel": {"name": "The wind of the squirrel", "stage": "trial_squirrel", "gold": 31.0, "silver": 40.0, "bronze": 70.0, "spirit": "squirrel"},
	"mole": {"name": "The burrow of the mole", "stage": "trial_mole", "gold": 36.0, "silver": 46.0, "bronze": 80.0, "spirit": "mole"},
	"fish": {"name": "The river of the pike", "stage": "trial_fish", "gold": 25.0, "silver": 34.0, "bronze": 60.0, "spirit": "fish"},
}
const MEDALS := {"gold": Color("ffd24a"), "silver": Color("d4dce8"), "bronze": Color("d8935a")}

static func records() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("runs") is Dictionary:
		f["runs"] = {}
	return f["runs"]

static func best(id: String) -> float:
	return float(records().get(id, {}).get("t", 0.0))

static func medal(id: String, t: float) -> String:
	if t > 0.0:
		for m in ["gold", "silver", "bronze"]:
			if t <= float(LIST[id][m]):
				return m
	return ""

static func open(id: String) -> bool:
	return not LIST[id].has("form") or LIST[id]["form"] in GameState.story_forms

static func clock(t: float) -> String:
	return "%d:%04.1f" % [int(t / 60.0), fmod(t, 60.0)]


## The panel on the board
class Board extends CanvasLayer:
	static func show_for(level: Node) -> void:
		level.add_child(Board.new())

	func _ready() -> void:
		layer = 40
		PlayerInput.locked = true
		var dim := ColorRect.new()
		dim.color = Color(0.03, 0.02, 0.03, 0.6)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(dim)
		var cc := CenterContainer.new()
		cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(cc)
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UIStyle.board(14, 9))
		cc.add_child(panel)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		panel.add_child(vb)
		var head := GamePopup.label("Runs", 12, Color(1.0, 0.88, 0.5))
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(head)
		var first: Button = null
		for id: String in Runs.LIST:
			if Runs.LIST[id].has("spirit"):
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			vb.add_child(row)
			var open_now := Runs.open(id)
			var b := GamePopup.button(Runs.LIST[id]["name"], func():
				PlayerInput.locked = false
				GameState.run_from = Vector2(5930, 300)
				GameState.start_run(id)
				SceneLoader.change_scene(GameState.story_scene(Runs.LIST[id]["stage"])))
			b.custom_minimum_size = Vector2(92, 18)
			b.disabled = not open_now
			row.add_child(b)
			var text := GamePopup.label(Runs.LIST[id]["text"] if open_now else "First you need the Eagle", 8, Color(0.95, 0.9, 0.8))
			text.custom_minimum_size.x = 186
			row.add_child(text)
			var t := Runs.best(id)
			var m := Runs.medal(id, t)
			var time := GamePopup.label(Runs.clock(t) if t > 0.0 else "-", 8, Runs.MEDALS.get(m, Color(0.7, 0.65, 0.6)))
			time.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			time.custom_minimum_size.x = 36
			row.add_child(time)
			if first == null:
				first = b
		var back := GamePopup.button("Back", _close)
		back.custom_minimum_size = Vector2(92, 18)
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(back)
		first.grab_focus.call_deferred()

	func _close() -> void:
		PlayerInput.locked = false
		queue_free()

	func _unhandled_input(e: InputEvent) -> void:
		if e.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_close()
