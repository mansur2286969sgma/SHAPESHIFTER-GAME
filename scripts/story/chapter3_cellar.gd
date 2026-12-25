class_name Chapter3Cellar
extends StoryLevel

## The cellar of the old tower. The hero sees in the dark, the guards do not: put out a torch
## and walk past them. At the end the jailer and the old warrior's daughter.

const CELL_L := 1900.0
const CELL_R := 2080.0
const TORCHES := [[190.0, 238.0], [640.0, 298.0], [905.0, 298.0], [1190.0, 298.0], [1500.0, 238.0], [1770.0, 238.0]]
const GUARDS := [
	["rogue", 610.0, 800.0, 360.0, -1.0],
	["rogue", 930.0, 1130.0, 360.0, 1.0],
	["archer", 1390.0, 1560.0, 300.0, -1.0],
]

var _dark: Darkness
var _lamps: Array = []
var _torches: Array = []
var _guards: Array = []
var _jailer: Foe
var _girl: AnimatedSprite2D
var _bars: Array = []
var _busy := false
var _met := false
var _freed := false

func _setup() -> void:
	level_id = "chapter3_cellar"
	stage = "chapter3_cellar"
	biome = "caves"
	background = "caves"
	level_end = 2120.0
	camera_top = 20
	camera_bottom = 440
	solids = [
		[Vector2(-60, -100), Vector2(0, 520), false],
		[Vector2(0, -100), Vector2(480, 170), false],            # ceiling
		[Vector2(480, -100), Vector2(1300, 190), false],
		[Vector2(1300, -100), Vector2(2180, 170), false],
		[Vector2(0, 300), Vector2(480, 520), false],
		[Vector2(480, 360), Vector2(1260, 520), false],          # the wine cellar, lower
		[Vector2(1260, 330), Vector2(1310, 520), false],
		[Vector2(1310, 300), Vector2(2180, 520), false],
		[Vector2(2120, -100), Vector2(2180, 520), false],
	]
	spawns = [Vector2(70, 270), Vector2(1340, 270)]
	if GameState.story_stage == "chapter3_home":
		stage = "chapter3_home"
		GameState.story_checkpoint = 1
		_freed = true

func _build_checkpoints() -> void: pass

func _decorate() -> void:
	CampProps.wall(self, "cellar_wall", Rect2(0, 160, 2120, 220))
	# beams over the heads of the guards
	CampProps.planks(self, 480.0, 590.0, 300.0)
	CampProps.planks(self, 700.0, 850.0, 288.0, 360.0)
	CampProps.planks(self, 960.0, 1080.0, 276.0, 360.0)
	for x in [340.0, 1460.0, 1640.0]:
		_prop("mine_support", x, 302.0)
	for q in [["barrel", 60.0, 300.0], ["barrel", 420.0, 300.0], ["wine_rack", 260.0, 300.0], ["wine_rack", 540.0, 360.0], ["wine_rack", 775.0, 360.0], ["wine_rack", 1020.0, 360.0], ["barrel", 860.0, 360.0], ["barrel", 1215.0, 360.0], ["camp_table", 1430.0, 300.0], ["weapon_rack", 1580.0, 300.0], ["log_pile", 1690.0, 300.0]]:
		_prop(q[0], q[1], q[2])
	CampProps.crates(self, [[880.0, 1], [1150.0, 1]], 360.0)
	for t in TORCHES:
		var w := WallTorch.make(Vector2(t[0], t[1]))
		add_child(w)
		_torches.append(w)
		_lamps.append(w.lamp)
	add_child(WeaponChest.make("tower_cellar", "mace", Vector2(1015, 276)))
	WeaponPickup.spawn(self, Vector2(1425, 270), Food.make("meat"))
	CampProps.sleeper(self, 1620.0, 300.0, true)
	for i in 8:
		var b := CampProps.picture("cell_bars", Vector2(CELL_L + i * 25.0, 256.0), 2)
		add_child(b)
		_bars.append(b)
	_girl = _person("daughter", 2010.0, 300.0, "sit")
	_girl.flip_h = true

func _begin() -> void:
	AudioManager.set_music_state("exploration", "caves")
	_lamps.append([Vector2(2010, 270), 60.0])
	_dark = Darkness.new()
	_dark.player = player
	_dark.lamps = _lamps
	add_child(_dark)
	if _freed:
		_open_cell()
		_girl.visible = false
		_hint("The way home opens in the next part.", func(): return false)
		return
	# the bars are closed
	var wall := StaticBody2D.new()
	wall.name = "Cell"
	wall.collision_layer = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(10, 140)
	cs.shape = r
	wall.add_child(cs)
	wall.position = Vector2(CELL_L, 230)
	add_child(wall)
	_place_guards()
	if spawn_index == 0:
		_opening.call_deferred()

func _place_guards() -> void:
	for g in _guards:
		if is_instance_valid(g):
			g.queue_free()
	_guards.clear()
	for g in GUARDS:
		if g[2] < spawns[spawn_index].x:
			continue
		var f := Watch.guard(g[0], g[1], g[2], g[3], g[4])
		f.watch.lamps = _lamps
		add_child(f)
		_guards.append(f)
	_jailer = Watch.guard("brute", 1720.0, 1850.0, 300.0, 1.0)
	_jailer.extra_hp = 14
	_jailer.watch.lamps = _lamps
	_jailer.watch.tough = true
	_jailer.watch.pause = 2.2
	add_child(_jailer)
	_guards.append(_jailer)

func _opening() -> void:
	PlayerInput.locked = true
	await _wait(1.0)
	await DialogueBox.say(self, [
		["hero", "Hero", "Darkness, torches and wine. They made themselves at home."],
	])
	_hint("Hit a torch and it goes out. In the dark the guards see only what is right in front of them. You see everything.", func(): return player.global_position.x > 520.0 or _torches.any(func(t): return not t.lit))

func _tick(_delta: float) -> void:
	if _busy or _freed:
		return
	var x := player.global_position.x
	if spawn_index == 0 and x > 1330.0 and player.is_on_floor():
		spawn_index = 1
		GameState.set_story_checkpoint(1, stage)
		player.heal_full()
	if not is_instance_valid(_jailer) or _jailer.is_dead:
		if not _met:
			_met = true
			player._show_feedback(tr("The keys!"), Color(1.0, 0.9, 0.5))
			_hint("The jailer had the keys. Open the cell: [E].", func(): return _busy)
		if absf(x - CELL_L) < 40.0 and player.is_on_floor() and PlayerInput.is_action_just_pressed("interact"):
			_free_her()
	elif absf(x - CELL_L) < 40.0 and PlayerInput.is_action_just_pressed("interact"):
		player._show_feedback(tr("Locked. The jailer has the keys"), Color(1.0, 0.8, 0.5))

func _open_cell() -> void:
	for i in _bars.size():
		if i < 3:
			_bars[i].visible = false
	var c := get_node_or_null("Cell")
	if c:
		c.queue_free()

func _free_her() -> void:
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	player.facing_direction = 1.0
	player.update_facing_visuals()
	_clear_hints()
	for g in _guards:
		if is_instance_valid(g):
			g.asleep = true          # nobody interrupts
	player.story_safe = true
	player.story_anim = "pickup"
	await _wait(0.5)
	AudioManager.play_sfx("ice_break")
	_open_cell()
	player.story_anim = ""
	if player.current_form.form_id != "human":
		player.apply_form(player.available_forms["human"], true)
	await _wait(0.5)
	_girl.play("idle")
	await _wait(0.4)
	_girl.play("talk")
	await DialogueBox.say(self, [
		["daughter", "Warrior's Daughter", "Your eyes are glowing. Are you here to rescue me or to eat me?"],
		["hero", "Hero", "To rescue you. Your father sent me. Well, almost."],
		["daughter", "Warrior's Daughter", "Father's alive? Then he agreed to teach them. Stubborn old man..."],
		["hero", "Hero", "He did it for you."],
		["daughter", "Warrior's Daughter", "I know. That's why I've been filing these bars for a week. One more night and I'd have saved him myself."],
		["daughter", "Warrior's Daughter", "What's that on your neck? A mark?"],
		["hero", "Hero", "You've seen one like it?"],
		["daughter", "Warrior's Daughter", "The bandits talked about them. They were told to look for people with marks. And to bring them alive."],
		["hero", "Hero", "Told by whom?"],
		["daughter", "Warrior's Daughter", "They were afraid to say it even when drunk. Let's go. I want to see my father."],
	])
	PlayerInput.locked = true
	_girl.flip_h = false
	_freed = true
	end_chapter("chapter3_home", "Chapter three, part three")

func _after_fall() -> void:
	_met = false
	_busy = false
	_place_guards()
