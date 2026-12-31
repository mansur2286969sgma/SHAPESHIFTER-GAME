class_name RunClock
extends CanvasLayer

## Time, medals and the ghost of the best try in a run (Runs)

var level: StoryLevel
var time := 0.0
var id := ""
var over := false
var _trace: Array = []
var _best: Array = []
var _n := 0
var _box: Control
var _ghost: Sprite2D

func _ready() -> void:
	layer = 8
	id = GameState.running
	_best = Runs.records().get(id, {}).get("ghost", [])
	_box = Control.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.draw.connect(_paint)
	add_child(_box)
	if not _best.is_empty():
		_ghost = Sprite2D.new()
		_ghost.texture = StoryLevel.SpriteLoaderClass.load_texture_safe("res://assets/sprites/human/run.png")
		_ghost.hframes = 8
		_ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_ghost.modulate = Color(0.6, 0.85, 1.0, 0.45)
		_ghost.z_index = 1
		level.add_child(_ghost)

func _physics_process(delta: float) -> void:
	if over or level.player == null or PlayerInput.locked:
		return
	time += delta
	_n += 1
	var p := level.player.global_position
	if _n % 6 == 0 and _trace.size() < 4000:
		_trace.append(int(p.x))
		_trace.append(int(p.y))
	if _ghost:
		var k := _n / 6.0
		var i := int(k) * 2
		_ghost.visible = i + 3 < _best.size()
		if _ghost.visible:
			var a := Vector2(_best[i], _best[i + 1])
			var b := Vector2(_best[i + 2], _best[i + 3])
			if b.distance_to(a) > 90.0:
				a = b
			_ghost.position = a.lerp(b, k - int(k)) + Vector2(0, 2)
			_ghost.flip_h = b.x < a.x
			_ghost.frame = int(_n / 4.0) % 8
	_box.queue_redraw()

func _paint() -> void:
	var text := Runs.clock(time)
	_box.draw_style_box(UIStyle.board(), Rect2(200, 8, 80, 22))
	UIStyle.draw_text(_box, Vector2(240 - UIStyle.big.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x * 0.5, 24), text, 12, UIStyle.CREAM)
	var x := 204.0
	for m in ["gold", "silver", "bronze"]:
		var left: bool = time <= float(Runs.LIST[id][m])
		_box.draw_circle(Vector2(x, 36), 3.0, Runs.MEDALS[m] if left else Color(0.2, 0.18, 0.2))
		UIStyle.draw_text(_box, Vector2(x + 6, 39), str(int(Runs.LIST[id][m])), 8, Color(1, 1, 1, 0.9 if left else 0.3))
		x += 27.0

## The end of the run: a card with the time
func finish() -> void:
	if over:
		return
	over = true
	PlayerInput.locked = true
	var was := id
	var r := GameState.end_run(time, _trace)
	var m := Runs.medal(was, time)
	var won := GameState.win_spirit(was)
	AudioManager.play_sfx("level_complete" if m != "" else "checkpoint")
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.board(22, 12))
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	var medal_name: String = {"gold": "Gold!", "silver": "Silver", "bronze": "Bronze", "": "No medal this time"}[m]
	for spec in [[Runs.LIST[was]["name"], 12, Color(1.0, 0.88, 0.5)], [Runs.clock(time), 24, Color.WHITE], [medal_name, 12, Runs.MEDALS.get(m, Color(0.8, 0.75, 0.7))],
			["New record!" if r[1] else tr("Best: %s") % Runs.clock(r[0]), 8, Color(0.8, 1.0, 0.75) if r[1] else Color(0.9, 0.85, 0.75)]]:
		var l := GamePopup.label(spec[0], spec[1], spec[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
	if won:
		var l := GamePopup.label(Settings.format_keys(tr("%s is with you now. It waits on the wheel: hold [Q]") % tr(Runs.LIST[was]["spirit"].capitalize())), 8, Color("b8f0ff"))
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
	var first: Button = null
	for spec in [["Once more", func():
			GameState.start_run(was)
			SceneLoader.change_scene(GameState.story_scene(Runs.LIST[was]["stage"]))], ["Back", func(): SceneLoader.change_scene(GameState.continue_scene())]]:
		var go: Callable = spec[1]
		var b := GamePopup.button(spec[0], func():
			PlayerInput.locked = false
			go.call())
		b.custom_minimum_size = Vector2(130, 18)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(b)
		if first == null:
			first = b
	first.grab_focus()
