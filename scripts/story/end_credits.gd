class_name EndCredits
extends CanvasLayer

## The titles of the story. Holding any key makes them quicker.

signal finished()

var _c: Control
var _y := 280.0
var _rows: Array = []
var _over := false

func _ready() -> void:
	layer = 51
	var d := {"spare": "The red dragon flew away. The forest is quiet.", "kill": "The red dragon will burn nothing any more."}
	var w := {"calm": "The she-wolf sometimes comes for soup.", "kill": "At night the wolves still howl for her."}
	var burnt := int(NightRaid.data().get("burnt", 0))
	_rows = [
		["SHAPESHIFTER", 24, "ffd873"], ["", 12, ""], ["The end of the first story", 12, "f4ead0"], ["", 24, ""],
		[d.get(str(DragonLair.data().get("end", "spare")), d["spare"]), 12, "ffc8a0"], [w.get(WolfHunt.choice(), "The road is quiet again."), 12, "c8d4f0"],
		["Not a single house burnt that night." if burnt == 0 else "The carpenter has already fixed the roofs.", 12, "e0cfa8"],
		["The blacksmith sleeps with the door open.", 12, "e2d4ff"], ["The bear man isn't afraid to sleep any more.", 12, "ffb49a"], ["The white-winged one teaches the young ones to fly.", 12, "bfe4ff"],
		["The guide has cooked too much soup again.", 12, "c8e6a0"], ["", 24, ""],
		["Idea, story, characters", 8, "a89a8a"], ["Mansur", 12, "ffffff"], ["", 12, ""],
		["Heroes", 8, "a89a8a"], ["The boy who is a home", 12, "ffffff"], ["The warrior's daughter, who is scared of heights", 12, "ffffff"], ["The bear who broke the sword", 12, "ffffff"], ["The black cat, who was working", 12, "ffffff"], ["", 12, ""],
		["time", 8, "c8b8a0"], ["", 24, ""], ["Thank you for playing!", 12, "ffd873"], ["", 24, ""],
	]
	_c = Control.new()
	_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_c.draw.connect(_paint)
	add_child(_c)

func _process(delta: float) -> void:
	if _over:
		return
	_y -= delta * (120.0 if Input.is_anything_pressed() else 26.0)
	_c.queue_redraw()
	if _y < -_height() - 10.0:
		_over = true
		finished.emit()
		queue_free()

func _height() -> float:
	var h := 0.0
	for r in _rows:
		h += float(r[1]) + 9.0
	return h

func _paint() -> void:
	var y := _y
	for r in _rows:
		y += float(r[1]) + 9.0
		if r[0] == "" or y < -10.0 or y > 290.0:
			continue
		var t := tr(r[0])
		if r[0] == "time":
			t = tr("Time played: %d min") % maxi(1, int(GameState.stat("play_time")) / 60) + "     " + tr("Enemies beaten: %d") % int(GameState.stat("enemies"))
		var a := clampf(minf(y / 40.0, (270.0 - y) / 40.0), 0.0, 1.0)
		UIStyle.draw_text(_c, Vector2(20, y), t, r[1], Color(Color(r[2]), a), HORIZONTAL_ALIGNMENT_CENTER, 440)
