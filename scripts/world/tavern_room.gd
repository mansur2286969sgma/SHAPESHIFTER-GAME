class_name TavernRoom
extends Node2D

## The inside of the tavern. It is a room far under the world (nobody walks there), so going in
## needs no loading. Everyone who is a guest sits here; the same people outside are not seen then.

const O := Vector2(5520, 1400)          # left top corner of the room picture, 640x360
const FLOOR := 1700.0
const DOOR := 5520.0 + 470.0
const ARM_X := 5520.0 + 378.0
const AXE_X := 5520.0 + 548.0

var level: WorldLevel
var inside := false
var _sky: Polygon2D
var _table: Sprite2D
var _guests := {}
var _busy := false

static func make(lv: WorldLevel) -> TavernRoom:
	var t := TavernRoom.new()
	t.level = lv
	return t

static func record() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("tavern") is Dictionary:
		f["tavern"] = {"arm": 0, "axe": 0}
	return f["tavern"]

func _ready() -> void:
	for r in [Rect2(O.x - 40, O.y, 44, 360), Rect2(O.x + 636, O.y, 44, 360), Rect2(O.x - 40, FLOOR, 720, 80), Rect2(O.x - 40, O.y - 60, 720, 60)]:
		var b := CampProps._body(r.size, false)
		b.position = r.get_center()
		add_child(b)
	# the sky in the windows, then the wall with holes for them
	_sky = Polygon2D.new()
	_sky.polygon = PackedVector2Array([O + Vector2(50, 90), O + Vector2(480, 90), O + Vector2(480, 170), O + Vector2(50, 170)])
	_sky.z_index = -12
	add_child(_sky)
	for x in [66.0, 100.0, 370.0, 402.0]:
		var tree := Polygon2D.new()
		tree.polygon = PackedVector2Array([O + Vector2(x, 158), O + Vector2(x + 11, 124 + fmod(x, 9.0)), O + Vector2(x + 22, 158)])
		tree.color = Color(0.1, 0.24, 0.3, 0.8)
		tree.z_index = -11
		add_child(tree)
	var room := CampProps.picture("tavern_room", O + Vector2(320, 180), -10)
	add_child(room)
	var fire := FireFX.make(28.0, 26.0, true)
	fire.position = O + Vector2(207, 296)
	fire.z_index = -8
	add_child(fire)
	if Settings.lighting:
		for q in [Vector2(400, 90), Vector2(560, 110), Vector2(70, 200)]:
			var h := Node2D.new()
			h.position = O + q
			add_child(h)
			Lighting.add_light(h, Color(1.0, 0.78, 0.45), 0.35, 1.6)
	var target := CampProps.picture("axe_target", O + Vector2(576, 214), -9)
	target.scale = Vector2(0.55, 0.55)
	add_child(target)
	_table = CampProps.picture("arm_table_0", Vector2(ARM_X, FLOOR - 19.0), -4)
	add_child(_table)
	level.add_child(WorldSpot.make(Vector2(BuildingSite.PLANS["tavern"]["door"], 300), "[E] go into the tavern", enter, func(): return "tavern" in GameState.world["built"] and not inside, 34.0))
	level.add_child(WorldSpot.make(Vector2(DOOR, FLOOR), "[E] go out", leave, func(): return inside, 30.0))
	level.add_child(WorldSpot.make(Vector2(ARM_X, FLOOR), "[E] arm wrestling", _arm, func(): return inside and not _busy, 44.0))
	level.add_child(WorldSpot.make(Vector2(AXE_X, FLOOR), "[E] axe throwing", _axe, func(): return inside and not _busy, 60.0))

func _guest(id: String, x: float, anim: String, left: bool, lines: Array) -> void:
	var a := level._person(id, O.x + x, FLOOR + (7.0 if anim == "sit" else 0.0), anim)
	a.flip_h = left
	_guests[id] = a
	if not lines.is_empty():
		var t := StoryTalk.make(level, a, lines)
		a.set_meta("talk", t)
		level.add_child(t)

func _fill() -> void:
	_guest("woman", 90, "idle", false, [[["woman", "Townswoman", "What will you have? Soup, or soup?"]], [["woman", "Townswoman", "Break a table, and the carpenter makes a new one. He's already used to it."]]])
	_guest("villager", 278, "idle", false, [[["villager", "Townsman", "I held out four seconds against the bear man. Personal record."]]])
	_guest("carpenter", 326, "idle", false, [[["carpenter", "Carpenter", "Oak. Tested on people."]]])
	_guest("trainer", 426, "idle", true, [[["trainer", "Old Warrior", "Watch the shoulder, not the hand. The hand lies."]]])
	if not BearFriend.step_of() in [3, 5]:
		_guest("bear_man", 148, "sit", false, [[["bear_man", "Bear Man", "It's warm here. It likes it too."]] if BearFriend.step_of() >= 4 else [["bear_man", "Bear Man", "I'll sit by the wall. Just in case."]]])
	_guest("daughter", 604, "idle", true, [[["daughter", "Warrior's Daughter", "In the cellar I threw a spoon at a knot in the wall. Eleven hundred times. Your turn."]]])

func enter() -> void:
	await _through(func():
		inside = true
		_fill()
		level._clear_foes()
		level.player.global_position = Vector2(DOOR - 14.0, FLOOR - 25.0)
		level.player.set_camera_limits(int(O.x), int(O.y), int(O.x) + 640, int(O.y) + 360))
	level._hint("Arm wrestling at the table, axe throwing at the target. Just for fun.", func(): return _busy or not inside)

func leave() -> void:
	await _through(func():
		inside = false
		for id in _guests:
			if _guests[id].has_meta("talk"):
				_guests[id].get_meta("talk").queue_free()
			_guests[id].queue_free()
		_guests.clear()
		level.player.global_position = Vector2(BuildingSite.PLANS["tavern"]["door"], 275.0)
		level.player.set_camera_limits(0, level.camera_top, int(level.level_end), level.camera_bottom))

func _through(change: Callable) -> void:
	_busy = true
	PlayerInput.locked = true
	level.player.velocity = Vector2.ZERO
	AudioManager.play_sfx("gate_open")
	var veil := level.friend._veil()
	await create_tween().tween_property(veil, "color:a", 1.0, 0.3).finished
	change.call()
	level.player.camera.reset_smoothing()
	await get_tree().create_timer(0.15).timeout
	await create_tween().tween_property(veil, "color:a", 0.0, 0.35).finished
	veil.get_parent().queue_free()
	PlayerInput.locked = false
	_busy = false

func _process(_delta: float) -> void:
	if inside:
		_sky.color = {"day": Color("8fcfcc"), "evening": Color("e89a86"), "night": Color("3c5c86")}[level.sky.phase]

# ------------------------------------------------------------------ the games

func _arm() -> void:
	var ids := ["villager", "carpenter", "trainer"]
	if _guests.has("bear_man"):
		ids.append("bear_man")
	var panel := OpponentPanel.open(level, "Arm wrestling", ids, int(record()["arm"]))
	panel.chosen.connect(func(id): _play_arm.call_deferred(id))

func _play_arm(id: String) -> void:
	_busy = true
	_table.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/arm_table_0.png")
	var g := ArmGame.play(level, id)
	var won: bool = await g.finished
	if g.broke:
		_table.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/arm_table_1.png")
	if won:
		record()["arm"] = maxi(int(record()["arm"]), ArmGame.ORDER.find(id) + 1)
		GameState.save_progress()
	await DialogueBox.say(level, ArmGame.words(id, won, g.broke))
	_busy = false

func _axe() -> void:
	var panel := OpponentPanel.open(level, "Axe throwing", ["villager", "carpenter", "daughter"], int(record()["axe"]))
	panel.chosen.connect(func(id): _play_axe.call_deferred(id))

func _play_axe(id: String) -> void:
	_busy = true
	var g := AxeGame.play(level, id)
	var won: int = await g.finished
	if won > 0:
		record()["axe"] = maxi(int(record()["axe"]), AxeGame.ORDER.find(id) + 1)
		GameState.save_progress()
	await DialogueBox.say(level, AxeGame.words(id, won))
	_busy = false
