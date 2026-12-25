class_name Chapter3Outpost
extends StoryLevel

## The far bank of the river: three watchtowers sweep the ground with their lanterns.
## Run between the lights, hide in the grass and behind crates, or climb up and put them out.

const RIVER_L := 430.0
const RIVER_R := 810.0
const WATER := 322.0
const DOOR := 2902.0
## [x of the tower, light from, light to, side of the lantern]
const TOWERS := [[1130.0, 900.0, 1400.0, -1.0], [1700.0, 1440.0, 1960.0, 1.0], [2250.0, 2030.0, 2480.0, -1.0]]
const GUARDS := [
	["rogue", 1470.0, 1630.0, 300.0, 1.0],
	["brute", 1890.0, 2060.0, 300.0, -1.0],
	["rogue", 2330.0, 2460.0, 300.0, -1.0],
	["rogue", 2640.0, 2820.0, 300.0, 1.0],
	["archer", 2700.0, 2770.0, 300.0, -1.0],
]
const GRASS := [[950.0, 1], [1055.0, 1], [1265.0, 2], [1420.0, 1], [1560.0, 1], [1810.0, 2], [2140.0, 2], [2400.0, 1], [2600.0, 1]]

var _guards: Array = []
var _busy := false
var _leaving := false
var _warned := false

func _setup() -> void:
	level_id = "chapter3_outpost"
	stage = "chapter3_tower"
	time = "night"
	level_end = 3160.0
	solids = [
		[Vector2(-60, -500), Vector2(0, 380), false],
		[Vector2(0, 300), Vector2(RIVER_L, 460), false],
		[Vector2(RIVER_L, 400), Vector2(RIVER_R, 460), false],    # the river bed
		[Vector2(RIVER_R, 300), Vector2(3160, 460), false],
		[Vector2(3160, -500), Vector2(3220, 380), false],
	]
	spawns = [Vector2(70, 270), Vector2(850, 270), Vector2(2560, 270)]

func _decorate() -> void:
	# what is left of the bridge
	CampProps.planks(self, 400.0, 470.0, 294.0, 400.0)
	CampProps.planks(self, 525.0, 580.0, 284.0, 400.0)
	CampProps.planks(self, 640.0, 690.0, 268.0, 400.0)
	CampProps.planks(self, 748.0, 840.0, 292.0, 400.0)
	var w := CampProps.picture("water_deep", Vector2((RIVER_L + RIVER_R) * 0.5, (WATER + 400.0) * 0.5), 2)
	w.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	w.region_enabled = true
	w.region_rect = Rect2(0, 0, RIVER_R - RIVER_L, 400.0 - WATER)
	w.modulate = Color(0.5, 0.85, 0.75, 0.62)
	add_child(w)
	var fx := WaterSurfaceFX.new()
	fx.size = w.region_rect.size
	fx.position = w.position
	add_child(fx)
	fx.z_index = 3
	for x in [120.0, 330.0, 1010.0, 1520.0, 2010.0, 2520.0, 3080.0]:
		_prop("big_tree_night", x, 304.0).z_index = -7
	for x in [905.0, 1345.0, 2075.0, 2170.0, 2690.0, 2786.0]:
		_prop("palisade", x, 300.0).z_index = -6
	for x in [870.0, 2640.0, 3040.0]:
		_prop("bandit_banner", x, 300.0)
	for t in [[1380.0, false], [1600.0, true], [1930.0, false], [2440.0, true]]:
		_prop("tent", t[0], 300.0, t[1])
	for s in [[1310.0, false], [1650.0, true], [1880.0, false], [2380.0, true]]:
		CampProps.sleeper(self, s[0], 300.0, s[1])
	for q in [["broken_cart", 230.0], ["barrel", 1190.0], ["barrel", 1212.0], ["weapon_rack", 1745.0], ["camp_table", 1690.0], ["log_pile", 2010.0], ["barrel", 2290.0], ["camp_table", 2660.0], ["weapon_rack", 2745.0], ["barrel", 2990.0], ["barrel", 3014.0]]:
		_prop(q[0], q[1], 300.0)
	for x in [2590.0, 2830.0, 2976.0]:
		CampProps.lantern(self, x, 300.0)
	_fire(2545.0, 300.0, 16.0, 18.0)
	CampProps.crates(self, [[1340.0, 2], [1500.0, 1], [1985.0, 2], [2310.0, 1], [2495.0, 2]])
	_prop("old_tower", DOOR, 301.0).z_index = -6
	for g in GRASS:
		add_child(HidingGrass.make(g[0], 301.0, g[1], time))

func _begin() -> void:
	AudioManager.set_music_state("exploration", "forest")
	_place_guards()
	if spawn_index == 0:
		_opening.call_deferred()

func _place_guards() -> void:
	for g in _guards:
		if is_instance_valid(g):
			g.queue_free()
	_guards.clear()
	var from: float = spawns[spawn_index].x
	for t in TOWERS:
		if t[2] < from:
			continue
		_guards.append(TowerWatch.tower(self, t[0], 300.0, t[1], t[2], t[3]) if not _built.has(t[0]) else TowerWatch.sentry(self, t[0], 300.0, t[1], t[2], t[3]))
		_built[t[0]] = true
	for t in TOWERS:
		if not _built.has(t[0]):       # behind us: an empty tower
			var f := TowerWatch.tower(self, t[0], 300.0, t[1], t[2], t[3])
			f.queue_free()
			_built[t[0]] = true
	for g in GUARDS:
		if g[2] < from - 40.0:
			continue
		var f := Watch.guard(g[0], g[1], g[2], g[3], g[4])
		add_child(f)
		_guards.append(f)

var _built := {}

func _opening() -> void:
	PlayerInput.locked = true
	await _wait(0.8)
	await DialogueBox.say(self, [
		["hero", "Hero", "The river. And the tower is on the other side."],
		["hero", "Hero", "Watchtowers, lanterns... Someone really doesn't like guests."],
	])
	_hint("The bridge is broken. Jump from plank to plank.", func(): return player.global_position.x > 800.0)
	_hint("The light of the towers sweeps the ground. Grass and tall crates hide you from it.", func(): return player.global_position.x > 1080.0 or _alarm())
	_hint("You can climb up to the sentry. Without him the light goes out.", func(): return player.global_position.x > 1500.0 or _dark_tower())

func _alarm() -> bool:
	return _guards.any(func(f): return is_instance_valid(f) and not f.is_dead and f.watch.alarmed)

func _dark_tower() -> bool:
	return _guards.any(func(f): return is_instance_valid(f) and f.is_dead and f.post)

func _tick(_delta: float) -> void:
	if player.global_position.y > WATER + 26.0 and player.global_position.x > RIVER_L and player.global_position.x < RIVER_R:
		player.hazard_hit(1)
	if _leaving or _busy or absf(player.global_position.x - DOOR) > 26.0 or not player.is_on_floor():
		return
	if not _warned:
		_warned = true
		_hint("[E]: go down into the tower.", func(): return absf(player.global_position.x - DOOR) > 90.0)
	if PlayerInput.is_action_just_pressed("interact"):
		if _alarm():
			player._show_feedback(tr("Not while they're after me"), Color(1.0, 0.8, 0.5))
			return
		_leaving = true
		PlayerInput.locked = true
		_clear_hints()
		go_to_stage("chapter3_cellar")

func _after_fall() -> void:
	_warned = false
	_place_guards()
