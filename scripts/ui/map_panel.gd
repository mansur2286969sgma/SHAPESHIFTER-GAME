class_name MapPanel
extends GamePopup

## Map of the open world ([M]). One map pixel is SCALE world pixels. Left / right, the mouse wheel
## or dragging move it. Gold names are places the story never showed, a tick marks visited ones.

const SCALE := 11.0
const TOP := -780.0
const SIZE := Vector2(452, 146)
const GOLD := Color("ffd873")
## [chest, x, ground]
const CHESTS := [["world_summit", 400, -640], ["world_heart", 318, -230], ["world_cave", 2440, 520], ["world_treetop", 7694, 84], ["world_mine", 11540, 640], ["world_river", 12470, 530], ["world_cellar", 13590, 560], ["world_sea", 15530, 580]]

var level: WorldLevel
var _map: Control
var _name: Label
var _text: Label
var _x := 0.0                     # world x in the middle of the picture
var _solids: Array = []
var _t := 0.0
var _go: Button

static func open(lv: WorldLevel) -> MapPanel:
	var p := MapPanel.new()
	p.level = lv
	lv.add_child(p)
	return p

func _ready() -> void:
	close_action = "map"
	build_frame("World map", 470)
	_x = level.player.global_position.x
	_solids = WorldLevel.carve()
	_map = Control.new()
	_map.custom_minimum_size = SIZE
	_map.clip_contents = true
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_drag)
	box.add_child(_map)
	_name = label("", 11, GOLD)
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_name)
	_text = label("", 8, Color(0.95, 0.9, 0.8))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(440, 22)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	if GameState.test_mode:
		_go = button("Go there (test)", func():
			level.travel_to(_zone())
			queue_free())
		row.add_child(_go)
	row.add_child(button("Close", queue_free))
	_update()

func _zone() -> int:
	var z := 0
	for i in WorldLevel.ZONES.size():
		if _x >= WorldLevel.ZONES[i][0]:
			z = i
	return z

func _seen(i: int) -> bool:
	return i in GameState.world.get("seen", [])

func _process(delta: float) -> void:
	_t += delta
	var axis := Input.get_axis("move_left", "move_right") + Input.get_axis("ui_left", "ui_right")
	if axis != 0.0:
		_scroll(signf(axis) * 3600.0 * delta)
	_map.queue_redraw()

func _scroll(by: float) -> void:
	_x = clampf(_x + by, 0.0, WorldLevel.WIDTH)
	_update()

func _drag(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_scroll(-e.relative.x * SCALE)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll(-500.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll(500.0)

func _update() -> void:
	var z := _zone()
	var spec: Array = WorldLevel.ZONES[z]
	var tag := tr("new place") if spec[2] else tr("known from the story")
	_name.text = "%s  -  %s%s" % [tr(WorldLevel.zone_name(z)), tag, "" if _seen(z) else ", " + tr("not visited yet")]
	_name.add_theme_color_override("font_color", GOLD if spec[2] else Color("d8dde8"))
	_text.text = "The saw sings. Fresh wood every morning." if z == 5 and Sawmill.step_of() >= 3 else spec[3]

func _at(x: float, y: float) -> Vector2:
	return Vector2((x - _left()) / SCALE, (y - TOP) / SCALE).round()

func _left() -> float:
	return clampf(_x - SIZE.x * SCALE * 0.5, 0.0, WorldLevel.WIDTH - SIZE.x * SCALE)

func _draw_map() -> void:
	var night: bool = level.sky.phase == "night"
	_map.draw_rect(Rect2(Vector2.ZERO, SIZE), Color("22304e") if night else Color("7fb6b4"))
	_map.draw_rect(Rect2(0, SIZE.y * 0.38, SIZE.x, SIZE.y), Color("2c4562") if night else Color("a5cfbd"))
	# caves first: what is cut out of the ground stays dark
	for h in WorldLevel.HOLES:
		_map.draw_rect(Rect2(_at(h.position.x, h.position.y), _at(h.end.x, h.end.y) - _at(h.position.x, h.position.y)), Color("33304e"))
	for w in WorldLevel.WATERS:
		_map.draw_rect(Rect2(_at(w[0], w[2]), _at(w[1], w[3]) - _at(w[0], w[2])), Color("3f8fb0"))
	for s in _solids:
		if s[0].x < 0.0 or s[0].x >= WorldLevel.WIDTH:
			continue
		var a := _at(s[0].x, s[0].y)
		var b := _at(s[1].x, s[1].y)
		_map.draw_rect(Rect2(a, b - a), Color("6b4a3a"))
		if absf(s[0].y - WorldLevel.ground_at((s[0].x + s[1].x) * 0.5)) < 1.0:
			_map.draw_rect(Rect2(a, Vector2(b.x - a.x, 2)), Color("d8c47c") if s[0].x > 14700.0 else Color("6fae52"))
	# trees where there is forest
	for x in WorldLevel.PINES:
		var t := _at(x, WorldLevel.ground_at(x))
		_map.draw_colored_polygon(PackedVector2Array([t + Vector2(-3, 0), t + Vector2(0, -8), t + Vector2(3, 0)]), Color("2f7a58"))
	_house(5130, true)
	_house(4920, "house2" in GameState.world["built"])
	_house(5850, "tavern" in GameState.world["built"])
	_house(8500, true)
	for x in [12750.0, 13200.0, 13950.0]:
		var t := _at(x, 300)
		_map.draw_rect(Rect2(t + Vector2(-3, -16), Vector2(6, 16)), Color("5d5d78") if x > 13500.0 else Color("8a5a3a"))
	for i in WorldLevel.FIRES.size():
		var f := _at(WorldLevel.FIRES[i].x, WorldLevel.FIRES[i].y)
		_map.draw_rect(Rect2(f + Vector2(-2, -4), Vector2(4, 4)), Color("ff9a3c"))
		_map.draw_rect(Rect2(f + Vector2(-1, -6 + int(_t * 5.0 + i) % 2), Vector2(2, 4)), Color("ffe08a"))
	for c in CHESTS:
		var p := _at(c[1], c[2])
		var done: bool = GameState.chests_opened.has(c[0])
		_map.draw_rect(Rect2(p + Vector2(-4, -6), Vector2(8, 6)), Color("241820"))
		_map.draw_rect(Rect2(p + Vector2(-3, -5), Vector2(6, 4)), Color("6a6470") if done else GOLD)
	for k in SpiritStone.PLACES:       # spirits that still wait
		var sp := _at(SpiritStone.PLACES[k][0], SpiritStone.PLACES[k][1] - 40.0)
		_map.draw_circle(sp, 4.0, Color("241820"))
		_map.draw_circle(sp, 3.0, Color("4a5a68") if SpiritStone.won(k) else Color("6fe6ff"))
	# where to go
	var q := _at(8500, 110) if int(GameState.world["carpenter"]) == 0 else _at(5900, 210)
	if int(_t * 2.5) % 2 == 0:
		_map.draw_rect(Rect2(q + Vector2(-1, -10), Vector2(3, 7)), Color("ff6a4a"))
		_map.draw_rect(Rect2(q + Vector2(-1, -1), Vector2(3, 3)), Color("ff6a4a"))
	var fs := BearFriend.step_of()
	if fs in [1, 2, 3, 5] and int(_t * 2.5) % 2 == 1:
		var fq := _at(BearFriend.HOME, 230) if fs < 3 else (_at(BearFriend.FOREST.x, 210) if fs == 3 else _at(BearFriend.POST_X, 150))
		_map.draw_circle(fq, 4.0, Color("241820"))
		_map.draw_circle(fq, 3.0, Color("ffb49a"))
	if Sawmill.step_of() == 1:
		for id in Sawmill.TOOLS:
			if not id in Sawmill.data()["items"]:
				var tp := _at(Sawmill.TOOLS[id]["at"].x, Sawmill.TOOLS[id]["at"].y - 60.0)
				_map.draw_circle(tp, 4.0, Color("241820"))
				_map.draw_circle(tp, 3.0, Color("c8e6a0"))
	if SkyGuest.step_of() in [1, 3]:
		var hl: Dictionary = SkyGuest.LESSON if SkyGuest.step_of() == 1 else SkyGuest.RARE
		for id in hl:
			if not id in SkyGuest.data()["items"]:
				var hp := _at(hl[id].x, hl[id].y - 60.0)
				_map.draw_circle(hp, 4.0, Color("241820"))
				_map.draw_circle(hp, 3.0, Color("bfe4ff"))
	elif SkyGuest.step_of() == 2:
		var fp := _at(SkyGuest.FELL.x, 180)
		_map.draw_circle(fp, 4.0, Color("241820"))
		_map.draw_circle(fp, 3.0, Color("bfe4ff"))
	if level.smith and level.smith.map_spot() != Vector2.ZERO:
		var bp := _at(level.smith.map_spot().x, level.smith.map_spot().y)
		_map.draw_circle(bp, 4.0, Color("241820"))
		_map.draw_circle(bp, 3.0, Color("e2d4ff"))
	if level.tale and level.tale.map_spot() != Vector2.ZERO:
		var dp := _at(level.tale.map_spot().x, level.tale.map_spot().y)
		_map.draw_circle(dp, 4.0, Color("241820"))
		_map.draw_circle(dp, 3.0, Color("8fd4ff"))
	if level.hunt and level.hunt.map_spot() != Vector2.ZERO:
		var wp := _at(level.hunt.map_spot().x, level.hunt.map_spot().y)
		_map.draw_circle(wp, 4.0, Color("241820"))
		_map.draw_circle(wp, 3.0, Color("ffc4d0"))
	if Sawmill.step_of() in [2, 4]:
		var mp := _at(8500, 130)
		_map.draw_circle(mp, 4.0, Color("241820"))
		_map.draw_circle(mp, 3.0, Color("c8e6a0"))
	# names
	var zone := _zone()
	for i in WorldLevel.ZONES.size():
		var x0: float = WorldLevel.ZONES[i][0]
		var x1: float = WorldLevel.ZONES[i + 1][0] if i + 1 < WorldLevel.ZONES.size() else WorldLevel.WIDTH
		var a := _at(x0, 0).x
		if i > 0:
			for y in range(28, int(SIZE.y), 6):
				_map.draw_rect(Rect2(a, y, 1, 2), Color(1, 1, 1, 0.22))
		var n := tr(WorldLevel.zone_name(i))
		var w := UIStyle.small.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var px := roundf((a + _at(x1, 0).x - w) * 0.5)
		var py := 10.0 + (i % 2) * 11.0
		_map.draw_rect(Rect2(px - 3, py - 8, w + 6, 10), Color(0.1, 0.07, 0.1, 0.85 if i == zone else 0.55))
		UIStyle.draw_text(_map, Vector2(px, py), n, 8, GOLD if WorldLevel.ZONES[i][2] else Color("e8ecf4"))
		if _seen(i):
			_map.draw_polyline(PackedVector2Array([Vector2(px + w + 5, py - 4), Vector2(px + w + 7, py - 2), Vector2(px + w + 11, py - 7)]), Color("9be07a"), 1.0)
	# the hero
	var me := _at(level.player.global_position.x, level.player.global_position.y)
	var hop := -2.0 if int(_t * 3.0) % 2 else 0.0
	_map.draw_colored_polygon(PackedVector2Array([me + Vector2(-5, -13 + hop), me + Vector2(5, -13 + hop), me + Vector2(0, -5 + hop)]), Color("241820"))
	_map.draw_colored_polygon(PackedVector2Array([me + Vector2(-3, -12 + hop), me + Vector2(3, -12 + hop), me + Vector2(0, -7 + hop)]), Color("ff4f4a"))
	_map.draw_rect(Rect2(me + Vector2(-1, -3), Vector2(3, 4)), Color("4a86d8"))

func _house(x: float, whole: bool) -> void:
	var p := _at(x, 300)
	_map.draw_rect(Rect2(p + Vector2(-5, -6), Vector2(10, 6)), Color("e0cfa8") if whole else Color("4a4048"))
	_map.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -6), p + Vector2(0, -13), p + Vector2(8, -6)]), Color("c0533c") if whole else Color("2c2430"))
