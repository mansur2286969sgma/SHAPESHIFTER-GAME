class_name Sawmill
extends Node

## The second friend, the carpenter, and his sawmill. One story:
##   0 nothing yet (something must be built first)
##   1 he misses his three tools: the plane, the grindstone, the blade
##   2 the tools are his again                        (acquaintance), he goes to the sawmill
##   3 the sawmill is repaired and gives wood         (pal), he is back in the village
##   4 he waits at the sawmill with the saw for two
##   5 the first log is sawn together                 (friend), the sawmill gives boards too
## GameState.world.friends.carpenter = {step, day, items}; world.mill = {wood, boards, day}

const X := WorldLevel.MILL_X
const PILE := Vector2(8690, 300)
const BRIDGE_X := 11872.0
const BRIDGE_COST := 6
const REPAIR := [10, 15]                  # stone, wood
const WOOD_A_DAY := 6
const BOARDS_A_DAY := 2
const KEEP_DAYS := 3                      # it does not pile up for ever
const TOOLS := {
	"lost_plane": {"at": Vector2(8432, 190), "name": "The plane", "hint": "on the roof of the sawmill"},
	"lost_stone": {"at": Vector2(7575, 430), "name": "The grindstone", "hint": "in the forest ravine"},
	"lost_blade": {"at": Vector2(10352, 300), "name": "The blade", "hint": "in the bandit camp"},
}

var level: WorldLevel
var _pic: Sprite2D
var _blade: Sprite2D
var _worker: AnimatedSprite2D
var _work: Array = []
var _jams := 0
var _repairing := false
var _busy := false
var _dust := 0.0
var _bridge: Array = []
var _stock_pic: Sprite2D

static func make(lv: WorldLevel) -> Sawmill:
	var m := Sawmill.new()
	m.level = lv
	return m

static func data() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("carpenter") is Dictionary:
		f["carpenter"] = {"step": 0, "day": 0, "items": []}
	return f["carpenter"]

static func step_of() -> int:
	return int(data().get("step", 0))

static func stock() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("mill") is Dictionary:
		f["mill"] = {"wood": 0, "boards": 0, "day": int(GameState.world["day"])}
	return f["mill"]

static func bridge_done() -> bool:
	return "bridge" in GameState.world["built"]

func running() -> bool:
	return step_of() >= 3

## The carpenter is at the sawmill, not in the village
func away() -> bool:
	return step_of() in [2, 4]

func _set_step(n: int) -> void:
	data()["step"] = n
	data()["day"] = int(GameState.world["day"])
	GameState.save_progress()
	var full: int = {2: 1, 3: 2, 5: 3}.get(n, 0)
	if full > 0:
		BearFriend.show_rank(level, "Carpenter", full)

func _ready() -> void:
	_stock_pic = CampProps.picture("log_pile", PILE + Vector2(0, -14), -4)
	level.add_child(_stock_pic)
	for id in TOOLS:
		if step_of() == 1 and not id in data()["items"]:
			_put_tool(id)
	level.add_child(WorldSpot.make(PILE, "[E] take what is sawn", _take, func(): return running() and int(stock()["wood"]) + int(stock()["boards"]) > 0, 70.0))
	level.add_child(WorldSpot.make(Vector2(X, 300), "[E] take the hammer", _hammer, func(): return _repairing and _jams <= 0 and not _busy, 120.0))
	level.add_child(WorldSpot.make(Vector2(BRIDGE_X, 300), "[E] repair the bridge", _fix_bridge, func(): return step_of() >= 5 and not bridge_done() and not _busy, 44.0))
	redraw()
	if bridge_done():
		_lay_bridge()
	if away() and int(GameState.world["carpenter"]) == 1:
		place.call_deferred()

## The picture of the sawmill: a wreck, or whole with a turning blade and a man at work
func redraw() -> void:
	if _pic == null:
		_pic = level._mill_pic
	if not running() or _blade:
		return
	_pic.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/sawmill_1.png")
	var c := _pic.position + Vector2(0, 46)
	var back := ColorRect.new()
	back.color = Color("2a1e24")
	back.size = Vector2(56, 56)
	back.position = c - Vector2(28, 28)
	back.z_index = -8
	level.add_child(back)
	_blade = CampProps.picture("saw_blade", c, -7)
	level.add_child(_blade)
	_worker = level._people["villager"]
	_worker.position = Vector2(X + 34.0, 277)
	_worker.flip_h = true

func _process(delta: float) -> void:
	if _blade == null:
		return
	_stock_pic.visible = int(stock()["wood"]) + int(stock()["boards"]) > 0
	if level.sky.phase == "night":
		return
	_blade.rotation += delta * 9.0
	_dust -= delta
	if _dust <= 0.0 and absf(level.player.global_position.x - X) < 420.0:
		_dust = 0.12
		ParticleBurst.spawn_at(level, _blade.position + Vector2(-6, -4), 2, Color("e0bf8c"), Color("c09a6a"), 20.0, 70.0, 0.5, 2, 160.0)

func place() -> void:
	var c := level._carpenter
	if c == null or not is_instance_valid(c):
		return
	c.position = Vector2(X - 112.0 if away() else 5716.0, 277.0)
	c.flip_h = not away()

## Every morning: what was sawn during the days that have passed
func morning() -> void:
	if not running():
		return
	var s := stock()
	var days := clampi(int(GameState.world["day"]) - int(s["day"]), 0, KEEP_DAYS)
	s["day"] = int(GameState.world["day"])
	s["wood"] = mini(int(s["wood"]) + days * WOOD_A_DAY, WOOD_A_DAY * KEEP_DAYS)
	if step_of() >= 5:
		s["boards"] = mini(int(s["boards"]) + days * BOARDS_A_DAY, BOARDS_A_DAY * KEEP_DAYS)

func _take() -> void:
	var s := stock()
	var got: Array = []
	for k in ["wood", "boards"]:
		var n := int(s[k])
		if n > 0:
			GameState.world[k] = int(GameState.world[k]) + n
			got.append("+%d %s" % [n, tr(k)])
			level.ui.got(k)
			s[k] = 0
	level.player._show_feedback("  ".join(got), Color(1.0, 0.93, 0.7))
	AudioManager.play_sfx("collect")
	GameState.save_progress()
	level._site_changed()

func errand() -> String:
	match step_of():
		0: return "The carpenter wants to say something" if _can_begin() else ""
		1:
			for id in TOOLS:
				if not id in data()["items"]:
					return tr("Find for the carpenter: %s, %s") % [tr(TOOLS[id]["name"]), tr(TOOLS[id]["hint"])]
			return "Bring the tools to the carpenter"
		2:
			if _repairing:
				return "Clear the jammed logs at the sawmill" if _jams > 0 else "Now the hammer: come to the building"
			return "The carpenter waits at the sawmill"
		3: return "" if _today() else "The carpenter wants to say something"
		4: return "The carpenter waits at the sawmill"
		5:
			if not bridge_done() and int(GameState.world["boards"]) >= BRIDGE_COST:
				return "There are enough boards for the bridge over the river"
			if int(stock()["wood"]) + int(stock()["boards"]) > 0:
				return "The sawmill has sawn something: come and take it"
	return ""

func _today() -> bool:
	return int(data()["day"]) >= int(GameState.world["day"])

func _can_begin() -> bool:
	return int(GameState.world["carpenter"]) == 1 and not GameState.world["built"].is_empty() and not level.site.working()

# ------------------------------------------------------------------ the tools

func _put_tool(id: String) -> void:
	var at: Vector2 = TOOLS[id]["at"]
	var s := CampProps.picture(id, at + Vector2(0, -10), 1)
	level.add_child(s)
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "position:y", at.y - 14.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "position:y", at.y - 9.0, 0.8).set_trans(Tween.TRANS_SINE)
	if Settings.lighting:
		Lighting.add_light(s, Color(1.0, 0.85, 0.5), 0.5, 0.6)
	var spot := WorldSpot.make(at, "[E] pick up", Callable(), Callable(), 40.0)
	spot.act = func():
		data()["items"].append(id)
		GameState.save_progress()
		AudioManager.play_sfx("star")
		level.player._show_feedback(tr(TOOLS[id]["name"]), Color(1.0, 0.93, 0.7))
		s.queue_free()
		spot.queue_free()
		level._site_changed()
	level.add_child(spot)

# ------------------------------------------------------------------ talking to him

## Asked before the usual talk about building. True = this was about the sawmill.
func talk() -> bool:
	match step_of():
		0:
			if not _can_begin():
				return false
			await level._say([
				["carpenter", "Carpenter", "Good house. Only I built it with somebody else's tools. My hands feel it."],
				["carpenter", "Carpenter", "I had a plane from my father, a grindstone and a blade. A blade as big as a cartwheel!"],
				["hero", "Hero", "And where is all that?"],
				["carpenter", "Carpenter", "I left the plane on the roof when I was waiting for you. The grindstone rolled into the forest ravine. The bandits took the blade."],
				["carpenter", "Carpenter", "I'm not asking. I'm just saying it out loud. Near you."],
			])
			_set_step(1)
			for id in TOOLS:
				_put_tool(id)
			return true
		1:
			if TOOLS.keys().any(func(id): return not id in data()["items"]):
				return false
			await level._say([
				["carpenter", "Carpenter", "That's... yes. That's father's plane. Here's where I chewed it when I was three."],
				["carpenter", "Carpenter", "You know, I built this whole village. Every roof. And then I watched from far away how they burned."],
				["carpenter", "Carpenter", "I thought: why build, if it burns. So I just stayed at the sawmill until the wolves came."],
				["hero", "Hero", "And now?"],
				["carpenter", "Carpenter", "And now I have a blade. Come to the sawmill. Bring fifteen logs and ten stones."],
			])
			await _move(2)
			return true
		2: return await _at_the_mill()
		3:
			if _today() or level.site.working():
				return false
			await level._say([
				["carpenter", "Carpenter", "It's humming! Hear it? No? Well, I hear it from here."],
				["carpenter", "Carpenter", "There's one more thing. A saw for two. It has hung on the wall for years. There was nobody to hold the other end."],
				["carpenter", "Carpenter", "Come. I'll be at the sawmill."],
			])
			await _move(4)
			return true
		4:
			await _saw()
			return true
	return false

func _move(n: int) -> void:
	_busy = true
	PlayerInput.locked = true
	var veil := level.friend._veil()
	await create_tween().tween_property(veil, "color:a", 1.0, 0.6).finished
	_set_step(n)
	place()
	redraw()
	await create_tween().tween_property(veil, "color:a", 0.0, 0.6).finished
	veil.get_parent().queue_free()
	PlayerInput.locked = false
	_busy = false
	level._site_changed()

func _at_the_mill() -> bool:
	if _repairing:
		await level._say([["carpenter", "Carpenter", "The jammed logs first. A bear would help here. Then the hammer."]])
		return true
	var need := [maxi(0, REPAIR[0] - int(GameState.world["stone"])), maxi(0, REPAIR[1] - int(GameState.world["wood"]))]
	if need[0] + need[1] > 0:
		await level._say([["carpenter", "Carpenter", "Fifteen logs, ten stones. There are trees right behind you. I'll wait, I'm good at that."]])
		level.player._show_feedback(tr("Still needed: %d stone, %d wood") % need, Color(1.0, 0.85, 0.5))
		return true
	await level._say([["carpenter", "Carpenter", "Good. The shaft is jammed with old logs. Knock them out, and I'll patch the roof. From below!"]])
	GameState.world["stone"] = int(GameState.world["stone"]) - REPAIR[0]
	GameState.world["wood"] = int(GameState.world["wood"]) - REPAIR[1]
	_repairing = true
	_jams = 3
	for i in 3:
		var r := BuildingSite.Rubble.new()
		r.look = i
		r.position = Vector2(X - 58.0 + i * 56.0, 301.0)
		r.cleared.connect(func():
			_jams -= 1
			level._site_changed())
		level.add_child(r)
		_work.append(r)
	level._site_changed()
	return true

func _hammer() -> void:
	_busy = true
	var p := level.player
	p.velocity = Vector2.ZERO
	if p.current_form.form_id != "human":
		p.request_transformation_by_id("human")
	var g := RhythmGame.play(level)
	g.struck.connect(func(q):
		if q > 0:
			p.trigger_screen_shake(2.0 + q, 0.12))
	await g.finished
	_repairing = false
	stock()["wood"] = WOOD_A_DAY
	stock()["day"] = int(GameState.world["day"])
	PlayerInput.locked = true
	for i in 6:
		ParticleBurst.spawn_at(level, Vector2(X - 80.0 + i * 32.0, 280.0), 10, Color("e0bf8c"), Color(0.95, 0.92, 0.85), 30.0, 110.0, 0.7, 3, 40.0)
	AudioManager.play_sfx("wall_break")
	_set_step(3)
	redraw()
	await level._wait(1.4)
	await DialogueBox.say(level, [
		["carpenter", "Carpenter", "It turns! Listen how it sings! You don't hear a song? Give it time."],
		["villager", "Townsman", "Do you need a hand here? I'm strong. Well, I'm free."],
		["carpenter", "Carpenter", "You're hired. Now there will be fresh wood here every morning. Take it, it's for the village."],
		["carpenter", "Carpenter", "I thought I'd forgotten how to be glad. Thank you."],
	])
	_busy = false
	await _back()

func _back() -> void:
	PlayerInput.locked = true
	var veil := level.friend._veil()
	await create_tween().tween_property(veil, "color:a", 1.0, 0.5).finished
	place()
	await create_tween().tween_property(veil, "color:a", 0.0, 0.5).finished
	veil.get_parent().queue_free()
	PlayerInput.locked = false
	level._site_changed()

func _saw() -> void:
	_busy = true
	await level._say([
		["carpenter", "Carpenter", "Here it is. My father and I made half the village with it."],
		["carpenter", "Carpenter", "The rule is one: never push. Pull to yourself, then let me pull. Whoever pushes, jams it."],
	])
	var g := SawGame.play(level)
	var clean: int = await g.finished
	_set_step(5)
	stock()["boards"] = BOARDS_A_DAY
	await level._wait(0.6)
	await DialogueBox.say(level, [
		["carpenter", "Carpenter", "Ha! Straight as a string! Father would have found something to grumble about. But I can't." if clean >= 13 else "Crooked. Father would have laughed. And I like it: you can see that two people sawed it."],
		["carpenter", "Carpenter", "I kept asking why build if it burns. And now I know. It isn't houses I build. It's the people who live in them."],
		["hero", "Hero", "If it burns, we'll build it again."],
		["carpenter", "Carpenter", "We. Good word. Straight, like a board."],
		["carpenter", "Carpenter", "Oh, boards! From now on there will be boards too. The first thing I'd do is the bridge over the river. Six boards, and no more wet boots."],
	])
	_busy = false
	await _back()

# ------------------------------------------------------------------ the bridge

func _fix_bridge() -> void:
	if int(GameState.world["boards"]) < BRIDGE_COST:
		level.player._show_feedback(tr("Boards: %d of %d") % [int(GameState.world["boards"]), BRIDGE_COST], Color(1.0, 0.85, 0.5))
		return
	_busy = true
	level.player.velocity = Vector2.ZERO
	var g := RhythmGame.play(level)
	await g.finished
	GameState.world["boards"] = int(GameState.world["boards"]) - BRIDGE_COST
	GameState.world["built"].append("bridge")
	GameState.save_progress()
	_lay_bridge()
	for i in 14:
		ParticleBurst.spawn_at(level, Vector2(11900.0 + i * 30.0, 300.0), 6, Color("e0bf8c"), Color("c09a6a"), 20.0, 80.0, 0.6, 3, 100.0)
	AudioManager.play_sfx("wall_break")
	AudioManager.play_sfx("achievement")
	level.player.trigger_screen_shake(5.0, 0.3)
	level.player._show_feedback(tr("The bridge stands!"), Color(0.75, 1.0, 0.7))
	_busy = false
	level._site_changed()

func _lay_bridge() -> void:
	for b in level._old_bridge:
		if is_instance_valid(b):
			b.queue_free()
	level._old_bridge.clear()
	var b := CampProps._body(Vector2(408, 10), true)
	b.position = Vector2(12100, 305)
	b.z_index = -2
	level.add_child(b)
	b.add_child(CampProps.picture("bridge_whole", Vector2(0, -7), 0))
