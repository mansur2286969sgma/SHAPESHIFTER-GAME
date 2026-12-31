class_name TestPanel
extends GamePopup

## Test Mode control panel (Tab): cheats, tuning, spawning, travel.
## Works in the test room and in every level opened from it.

const ENEMIES := [
	["Walker", "res://scenes/objects/patrol_enemy.tscn"], ["Frog", "res://scenes/objects/frog_enemy.tscn"],
	["Bat", "res://scenes/objects/flying_enemy.tscn"], ["Spitter", ""], ["Dummy", "res://scenes/objects/dummy_target.tscn"],
]
const FOES := [["Wolf", "wolf"], ["Bandit", "rogue"], ["Archer", "archer"], ["Brute", "brute"], ["Boar", "boar"]]
const VALUES := [["damage", "Damage"], ["speed", "Speed"], ["gravity", "Gravity"]]
const STEPS := [0.5, 0.75, 1.0, 1.5, 2.0, 5.0]

var player: Player

static func open(host: Node, p: Node) -> TestPanel:
	var t := TestPanel.new()
	t.player = p
	host.add_child(t)
	return t

func _ready() -> void:
	close_action = "test_panel"
	build_frame("Test Mode", 360)
	var cheats := _row("Cheats")
	for spec in [["god", "No damage"], ["stamina", "Endless stamina"]]:
		var key: String = spec[0]
		var c := button(spec[1], func(): pass)
		c.toggle_mode = true
		c.button_pressed = GameState.cheats[key]
		c.toggled.connect(func(on: bool): GameState.cheats[key] = on)
		cheats.add_child(c)
	cheats.add_child(button("Heal", func(): player.heal_full()))
	for spec in VALUES:
		var key: String = spec[0]
		var r := _row(spec[1])
		var group := ButtonGroup.new()
		for v: float in STEPS:
			var b := button("x%s" % str(v).trim_suffix(".0"), func(): GameState.cheats[key] = v)
			b.toggle_mode = true
			b.button_group = group
			b.button_pressed = is_equal_approx(GameState.cheats[key], v)
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.custom_minimum_size = Vector2(32, 0)
			r.add_child(b)
	var en := _row("Enemies")
	for spec in ENEMIES:
		en.add_child(button(spec[0], _spawn.bind(spec[1])))
	en.add_child(button("Clear", _clear_enemies))
	var fo := _row("Bandits")
	for spec in FOES:
		fo.add_child(button(spec[0], _spawn_foe.bind(spec[1])))
	fo.add_child(button("Stick", _spawn_item.bind("stick")))
	fo.add_child(button("Stone", _spawn_item.bind("stone")))
	var wp := _row("Weapons")
	for id in WeaponRegistry.ALL:
		wp.add_child(button(WeaponRegistry.ALL[id]["name"], func(): player.weapons.take(WeaponRegistry.make(id, true))))
	wp.add_child(button("Worn", func():
		for w in GameState.weapon_slots:
			if not w.is_empty():
				w["left"] = 3
		GameState.weapons_changed.emit()))
	var eyes := button("Cat eyes", func(): pass)
	eyes.toggle_mode = true
	eyes.button_pressed = GameState.has_ability("cat_eyes")
	eyes.toggled.connect(func(on: bool):
		GameState.abilities.erase("cat_eyes")
		if on:
			GameState.abilities.append("cat_eyes"))
	cheats.add_child(eyes)
	var br := _row("Bear")
	br.add_child(button("Turn into the Bear", func():
		player.beast.reset()
		player.free_switching = true
		player.request_transformation_by_id("bear")
		player.free_switching = false
		queue_free()))
	br.add_child(button("Great Bear", func():
		player.beast.reset()
		player.global_position.y -= 4.0
		player.apply_form(RageBearForm.new(), false)
		queue_free()))
	var will := button("Rage", func(): pass)
	will.toggle_mode = true
	will.button_pressed = GameState.cheats["bear_rage"]
	will.toggled.connect(func(on: bool):
		GameState.cheats["bear_rage"] = on
		player.beast.reset())
	br.add_child(will)
	br.add_child(button("Fill rage", func(): player.beast.rage = 95.0))
	br.add_child(label("Control:", 7, UIStyle.SAND))
	for v: float in [0.0, 0.35, 1.0]:
		var cb := button("%d%%" % int(v * 100.0), func(): GameState.bear_control = v)
		cb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		br.add_child(cb)
	var room := get_tree().current_scene
	if room is TestModeLevel:
		var bs := _row("Bosses")
		for i in TestModeLevel.BOSSES.size():
			bs.add_child(button(TestModeLevel.BOSSES[i][0], func():
				room.spawn_boss(i)
				queue_free()))
	var lv := _row("Go to")
	lv.add_child(button("Test room", _go.bind(GameState.TEST_SCENE)))
	lv.add_child(button("Village", _go.bind(GameState.HUB_SCENE)))
	for id in GameState.LEVEL_ORDER:
		var b := button(str(GameState.LEVEL_ORDER.find(id) + 1), _go.bind(GameState.LEVEL_SCENES[id]))
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.custom_minimum_size = Vector2(16, 0)
		lv.add_child(b)
	lv.add_child(button("Boss Rush", _go.bind(GameState.LEVEL_SCENES["boss_rush"])))
	var st := _row("Story")
	for spec in [["Prologue", "prologue"], ["Chapter 2", "chapter2"], ["Cave", "chapter2_cave"], ["Ruins", "chapter2_ruins"]]:
		st.add_child(button(spec[0], _go.bind(GameState.story_scene(spec[1]))))
	st = _row("Chapter 3")
	for spec in [["Forest", "chapter3"], ["Crowns", "chapter3_canopy"], ["Ambush", "chapter3_ambush"], ["Camp", "chapter3_camp"], ["Pass", "chapter3_pass"], ["Outpost", "chapter3_tower"], ["Cellar", "chapter3_cellar"], ["Village", "chapter3_home"], ["Inner world", "chapter3_inner"], ["Beast", "chapter3_beast"], ["Finale", "chapter3_end"], ["World", "demo_world"], ["Sky", "demo_sky"], ["Under the sea", "demo_cave"], ["Lair", "demo_lair"], ["Two dragons", "demo_dragon"]]:
		st.add_child(button(spec[0], _go_story.bind(spec[1])))
	for row in ["Runs", "Trials"]:
		st = _row(row)
		for id: String in Runs.LIST:
			if Runs.LIST[id].has("spirit") == (row == "Trials"):
				st.add_child(button(id.capitalize() if row == "Trials" else str(Runs.LIST[id]["name"]), func():
					GameState.start_run(id)
					_go(GameState.story_scene(Runs.LIST[id]["stage"]))))
	st = _row("DLC")
	for i in Dlc.PARTS.size():
		st.add_child(button(["Road", "Chapel", "Burrows", "Crag", "Giant", "Mask"][i], _go_story.bind(Dlc.PARTS[i][0])))
	st = _row("World")
	st.add_child(button("Building", _go_world.bind({"carpenter": 1, "wood": 60, "stone": 40})))
	st.add_child(button("Bear man", _go_world.bind({"carpenter": 1, "friends": {"bear_man": {"step": 1, "day": 1}}})))
	st.add_child(button("Sawmill", _go_world.bind({"carpenter": 1, "wood": 60, "stone": 40, "built": ["tavern"]})))
	st.add_child(button("Tavern games", _go_world.bind({"carpenter": 1, "built": ["tavern"], "friends": {"bear_man": {"step": 6, "day": 1}}})))
	st.add_child(button("White wings", _go_world.bind({"carpenter": 1, "built": ["tavern"], "friends": {"bear_man": {"step": 6, "day": 1}, "carpenter": {"step": 5, "day": 1, "items": []}, "birdman": {"step": 2, "day": 1, "items": [], "hide": 0, "taken": false}}})))
	st.add_child(button("Blacksmith", _go_world.bind({"carpenter": 1, "wood": 40, "stone": 40, "built": ["tavern"], "friends": {"bear_man": {"step": 6, "day": 1}, "carpenter": {"step": 5, "day": 1, "items": []}, "smith": {"step": 2, "day": 1}}})))
	st.add_child(button("Excalibur", _go_world.bind({"carpenter": 1, "wood": 40, "stone": 40, "built": ["tavern"], "friends": {"bear_man": {"step": 6, "day": 1}, "carpenter": {"step": 5, "day": 1, "items": []}, "smith": {"step": 6, "day": 1}}})))
	st.add_child(button("She-wolf", _go_world.bind({"carpenter": 1, "wood": 40, "stone": 40, "built": ["tavern"], "friends": {"bear_man": {"step": 6, "day": 1}, "carpenter": {"step": 5, "day": 1, "items": []}, "smith": {"step": 7, "day": 1, "omen": 2}}})))
	st.add_child(button("Blue dragon", _go_world.bind({"carpenter": 1, "wood": 40, "stone": 40, "built": ["tavern"], "friends": {"bear_man": {"step": 6, "day": 1}, "carpenter": {"step": 5, "day": 1, "items": []}, "smith": {"step": 7, "day": 1, "omen": 2}, "hunt": {"step": 4, "day": 1, "clue": 3, "choice": "calm"}, "blue": {"step": 0, "thorns": []}}})))
	st.add_child(button("Night of fire", _go_world.bind({"carpenter": 1, "wood": 40, "stone": 40, "built": ["tavern", "house2"], "friends": {"bear_man": {"step": 6, "day": 1}, "carpenter": {"step": 5, "day": 1, "items": []}, "smith": {"step": 7, "day": 1, "omen": 2}, "birdman": {"step": 7, "day": 1, "items": [], "hide": 0, "taken": false}, "hunt": {"step": 4, "day": 1, "clue": 3, "choice": "calm"}, "blue": {"step": 4, "thorns": [], "breath": true}}})))
	st.add_child(button("The last door", _go_world.bind({"carpenter": 1, "wood": 40, "stone": 40, "built": ["tavern", "house2"], "friends": {"bear_man": {"step": 6, "day": 1}, "carpenter": {"step": 5, "day": 1, "items": []}, "smith": {"step": 7, "day": 1, "omen": 2}, "birdman": {"step": 7, "day": 1, "items": [], "hide": 0, "taken": false}, "hunt": {"step": 4, "day": 1, "clue": 3, "choice": "calm"}, "blue": {"step": 4, "thorns": [], "breath": true}, "raid": {"step": 4, "wave": 3, "burnt": 0, "sword": true}}})))
	st.add_child(button("Tree", _go_world.bind({"carpenter": 1, "wood": 40, "stone": 40, "built": ["tavern"], "friends": {"bear_man": {"step": 6, "day": 1}, "carpenter": {"step": 5, "day": 1, "items": []}, "smith": {"step": 7, "day": 1, "omen": 2}, "hunt": {"step": 4, "day": 1, "clue": 3, "choice": "calm"}, "blue": {"step": 4, "day": 1}, "raid": {"step": 4, "day": 1}}})))
	st.add_child(button("Village rebuilt", _go_world.bind({"carpenter": 1, "wood": 60, "stone": 40, "built": ["tavern", "house2"]})))
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 10)
	box.add_child(bottom)
	bottom.add_child(button("Body parts", func():
		var host := get_parent()
		queue_free()
		await tree_exited
		BodyPanel.open(host)))
	var done := button("Done", queue_free)
	bottom.add_child(done)
	done.grab_focus.call_deferred()

func _row(title: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var l := label(title, 7, Color(0.55, 0.85, 1.0))
	l.custom_minimum_size = Vector2(52, 0)
	h.add_child(l)
	box.add_child(h)
	return h

func _spot() -> Vector2:
	return player.global_position + Vector2(player.facing_direction * 90.0, -10.0)

func _spawn(path: String) -> void:
	var e: Node2D = SpitterPlant.new() if path == "" else (load(path) as PackedScene).instantiate()
	e.position = _spot()
	e.set_meta("test_spawn", true)
	player.get_parent().add_child(e)

func _spawn_foe(kind: String) -> void:
	var e := Foe.create(kind)
	e.position = _spot()
	e.set_meta("test_spawn", true)
	player.get_parent().add_child(e)

func _clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.has_meta("test_spawn"):
			e.queue_free()

func _spawn_item(kind: String) -> void:
	var it = (load("res://scenes/objects/pickup_item.tscn") as PackedScene).instantiate()
	it.item_type = kind
	if kind == "stone":
		it.item_name = "Stone"
		it.item_color = Color(0.55, 0.55, 0.62)
		it.item_size = Vector2(10, 8)
	it.position = player.global_position + Vector2(player.facing_direction * 24.0, 0)
	player.get_parent().add_child(it)

func _go_story(part: String) -> void:
	GameState.test_stage = part
	_go(GameState.story_scene(part))

func _go_world(setup: Dictionary) -> void:
	GameState.world = SaveManager.default_world()
	GameState.world["day"] = 2
	for k in setup:
		GameState.world[k] = setup[k].duplicate() if setup[k] is Array or setup[k] is Dictionary else setup[k]
	_go_story("demo_world")

func _go(scene: String) -> void:
	SceneLoader.change_scene(scene)
