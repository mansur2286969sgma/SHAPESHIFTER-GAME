extends Node

## Autoload singleton holding runtime progression state and level registry.

const UpgradeCatalogClass = preload("res://scripts/upgrades/upgrade_catalog.gd")

const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"
const HUB_SCENE: String = "res://scenes/levels/hub_village.tscn"

const LEVEL_ORDER: Array[String] = ["forest", "level_2", "level_3", "level_4", "level_5"]

const LEVEL_SCENES: Dictionary = {
	"forest": "res://scenes/levels/forest_level.tscn",
	"level_2": "res://scenes/levels/coast_level.tscn",
	"level_3": "res://scenes/levels/level_3.tscn",
	"level_4": "res://scenes/levels/level_4.tscn",
	"level_5": "res://scenes/levels/level_5.tscn",
	"boss_rush": "res://scenes/levels/boss_rush.tscn",
	"water_climb": "res://scenes/levels/water_climb_room.tscn",
}

const LEVEL_NAMES: Dictionary = {
	"forest": "1. Forest",
	"level_2": "2. Coast",
	"level_3": "3. Peak",
	"level_4": "4. Caves",
	"level_5": "5. Sky Ruins",
	"boss_rush": "Boss Rush",
}

const LEVEL_TOTAL_COLLECTIBLES: Dictionary = {
	"forest": 5,
	"level_2": 6,
	"level_3": 8,
	"level_4": 6,
	"level_5": 6,
}

## Target times (seconds) for the third star
const LEVEL_PAR_TIMES: Dictionary = {
	"forest": 200.0,
	"level_2": 270.0,
	"level_3": 200.0,
	"level_4": 300.0,
	"level_5": 300.0,
}

## id -> [title, description]
const ACHIEVEMENTS: Dictionary = {
	"first_stomp": ["Boing!", "Stomp an enemy by landing on its head."],
	"spark_chain": ["Spark Chain", "Grab 10 sparks in a row."],
	"heart_of_stone": ["Heart of Stone", "Finish the story of the stone giant."],
	"spirits": ["Five Voices", "Win the trials of all five animals."],
	"all_forms": ["True Shapeshifter", "Unlock every form."],
	"forest_done": ["Into the Woods", "Finish the Forest."],
	"coast_done": ["Sea Legs", "Finish the Coast."],
	"peak_done": ["Summit", "Finish the Peak."],
	"caves_done": ["Deep Down", "Finish the Caves."],
	"three_stars": ["Perfectionist", "Get 3 stars on a level."],
	"untouchable": ["Untouchable", "Finish a level without falling or fainting."],
	"big_spender": ["Big Spender", "Buy 5 upgrades."],
	"boar": ["Thorn in the Side", "Defeat Thornback in the Forest."],
	"crab": ["Crab Cracker", "Defeat Shelljaw on the Coast."],
	"yeti": ["Yeti Tamer", "Defeat the Yeti on the summit."],
	"burrower": ["Worm Wrangler", "Defeat the Great Burrower deep in the caves."],
	"digger": ["Tunnel Vision", "Dig through 10 dirt blocks as the Mole."],
	"shadow": ["Light Bringer", "Defeat the Shadow in the Sky Ruins."],
	"sky": ["Above the Clouds", "Finish the Sky Ruins."],
	"hardened": ["Hardened", "Finish the Sky Ruins in Hard mode."],
	"boss_rush": ["Champion", "Beat the Boss Rush."],
	"collector": ["Crystal Hoarder", "Find all 31 crystals."],
	"ng_plus": ["Once More", "Start New Game+."],
	"ng_clear": ["Full Circle", "Finish the Sky Ruins in New Game+."],
	"wild_style": ["Wild Style", "Reach rank S in a combo by mixing animals."],
	"trial_first": ["Daredevil", "Clear a platforming trial."],
	"trial_all": ["Peak Performance", "Clear every platforming trial."],
}

signal achievement_unlocked(id: String, title: String)
signal quick_slots_changed(slots: Array)
signal tokens_changed(new_amount: int)
signal upgrades_changed()

var unlocked_levels: Array = ["forest"]
var completed_levels: Array = []
var collected_ids: Dictionary = {}
var best_times: Dictionary = {}
var best_stars: Dictionary = {}
var last_stars: int = 0
var achievements: Array = []
var tutorial_seen: bool = false
var level_deaths: int = 0
var dirt_dug: int = 0
## Hard mode (chosen at New Game): tougher enemies and bosses, no healing berries
var hard_mode: bool = false
## New Game+ cycle (0 = first playthrough). Keeps forms, upgrades, tokens and skins;
## levels lock again and enemies and bosses get tougher every cycle.
var ng_plus: int = 0
## Platforming trials already cleared (trial id -> true)
var trials_done: Dictionary = {}
## How many trials exist (hub + one per level)
const TRIAL_COUNT := 6
## Player skin id ("" = normal); see SKINS
var skin: String = ""
## Lifetime statistics: enemies, falls, switches, berries, form_<id>, play_time (seconds)
var stats: Dictionary = {}
var quick_slots: Array = ["human", "bear", "fox", "bird"]
var tokens: int = 0
var unlocked_upgrades: Array = []
var seen_forms: Array = ["human"]
## Body parts of animals (partial transformations): owned ids, and what is worn (slot -> id)
signal body_changed()
var body_parts: Array = BodyPartRegistry.STARTING.duplicate()
var body_equipped: Dictionary = BodyPartRegistry.default_equipped()
## New campaign: chapter ("" = old campaign save), checkpoint inside it, animals opened so far
const PROLOGUE_SCENE := "res://scenes/levels/prologue.tscn"
var story_stage: String = ""
var story_checkpoint: int = 0
var story_forms: Array = []
var tips_seen: Array = []         # tips already shown in this game (StoryLevel._hint)
## Weapon slots 1-3: {} or {id, left, max} (hits left before it breaks)
signal weapons_changed()
var weapon_slots: Array = [{}, {}, {}]
var chests_opened: Dictionary = {}
## Lasting gifts of the marks ("cat_eyes"); eyes get used to the dark in eye_adapt_time seconds
var abilities: Array = []
var eye_adapt_time: float = 4.0
## How well the hero holds the Bear back, 0..1. Grows from useful blows, see BeastRage.
var bear_control: float = 0.0
var world: Dictionary = SaveManager.default_world()
const BEAR_CONTROL_ALONE := 0.35      # the rest only a trainer can teach
## Test Mode: everything unlocked, own save file, cheats from the test panel
const TEST_SCENE := "res://scenes/levels/test_mode.tscn"
const CHEAT_DEFAULTS := {"god": false, "stamina": false, "damage": 1.0, "speed": 1.0, "gravity": 1.0, "bear_rage": true}
var test_mode: bool = false
var test_stage := ""             # the story part picked in the test panel
var cheats: Dictionary = CHEAT_DEFAULTS.duplicate()
var reduce_screen_shake: bool = false
var music_volume: float = 0.8
var sfx_volume: float = 0.85
var upgrade_catalog: Resource = UpgradeCatalogClass.new()
var current_level_id: String = ""
## Set when the final level is cleared for the first time: the village then plays the ending.
var pending_ending: bool = false

## Difficulty per level: enemy health multiplier, contact damage, speed multiplier.
const LEVEL_DIFFICULTY: Dictionary = {
	"forest": {"hp": 1.0, "dmg": 1, "speed": 1.0},
	"level_2": {"hp": 1.25, "dmg": 1, "speed": 1.1},
	"level_3": {"hp": 1.5, "dmg": 2, "speed": 1.15},
	"level_4": {"hp": 1.75, "dmg": 2, "speed": 1.2},
	"level_5": {"hp": 2.0, "dmg": 2, "speed": 1.25},
}

## Difficulty for the level a node belongs to (looks at the scene root's level_id).
func difficulty_for(node: Node) -> Dictionary:
	var root: Node = node.owner if node.owner else node.get_tree().current_scene
	var lid: String = ""
	if root and "level_id" in root:
		lid = str(root.level_id)
	if lid == "":
		lid = current_level_id
	var d: Dictionary = LEVEL_DIFFICULTY.get(lid, {"hp": 1.0, "dmg": 1, "speed": 1.0}).duplicate()
	if hard_mode:
		d["hp"] = float(d["hp"]) * 1.5
		d["dmg"] = int(d["dmg"]) + 1
		d["speed"] = float(d["speed"]) * 1.15
	if ng_plus > 0:
		var k := mini(ng_plus, 3)
		d["hp"] = float(d["hp"]) * (1.0 + 0.4 * k)
		d["dmg"] = int(d["dmg"]) + (1 if k >= 1 else 0)
		d["speed"] = float(d["speed"]) * (1.0 + 0.08 * k)
	return d

## Boss health multiplier for New Game+ cycles (capped at NG+3)
func boss_hp_mult() -> float:
	return 1.0 + 0.35 * mini(ng_plus, 3)

## Extra boss contact damage from NG+2 on
func boss_dmg_bonus() -> int:
	return 1 if ng_plus >= 2 else 0

## "NG+2" etc, or "" on the first playthrough
func ng_label() -> String:
	return ("NG+%d" % ng_plus) if ng_plus > 0 else ""

func can_start_new_game_plus() -> bool:
	return is_level_completed("level_5")

## New Game+: start over from the Forest with everything you own, against tougher foes.
func start_new_game_plus() -> void:
	ng_plus += 1
	var had_rush := "boss_rush" in unlocked_levels
	unlocked_levels = ["forest"]
	if had_rush:
		unlocked_levels.append("boss_rush")
	completed_levels = []
	collected_ids = {}
	trials_done = {}
	pending_ending = false
	tutorial_seen = true
	# every form is yours from the start in NG+
	for f in ["human", "bear", "fox", "bird", "fish", "tiger", "mole", "squirrel"]:
		if not (f in seen_forms):
			seen_forms.append(f)
	stat_add("ng_cycles")
	unlock_achievement("ng_plus")
	current_level_id = ""
	quick_slots_changed.emit(quick_slots)
	save_progress()

## Skins: id -> [name, unlock description, shader index]
const SKINS: Dictionary = {
	"": ["Classic", "", 0],
	"snow": ["Snow", "Defeat the Yeti.", 3],
	"star": ["Starlight", "Collect 10 stars.", 4],
	"shadow": ["Shadowy", "Defeat the Shadow.", 2],
	"gold": ["Golden", "Find all 31 crystals.", 1],
	"prism": ["Prism", "Finish New Game+.", 5],
}

func stat_add(key: String, amount: float = 1.0) -> void:
	stats[key] = float(stats.get(key, 0.0)) + amount

func stat(key: String) -> float:
	return float(stats.get(key, 0.0))

## Most used form (by switches into it)
func favorite_form() -> String:
	var best := ""
	var n := 0.0
	for k in stats:
		if str(k).begins_with("form_") and float(stats[k]) > n:
			n = float(stats[k])
			best = str(k).substr(5)
	return best

func total_stars() -> int:
	var n := 0
	for lid in LEVEL_ORDER:
		n += get_best_stars(lid)
	return n

func total_crystals() -> Array:
	var have := 0
	var all := 0
	for lid in LEVEL_ORDER:
		have += get_collected_for_level(lid).size()
		all += int(LEVEL_TOTAL_COLLECTIBLES.get(lid, 0))
	return [have, all]

func is_skin_unlocked(id: String) -> bool:
	match id:
		"":
			return true
		"snow":
			return has_achievement("yeti")
		"star":
			return total_stars() >= 10
		"shadow":
			return has_achievement("shadow")
		"gold":
			var c := total_crystals()
			return (c[0] >= c[1] and c[1] > 0) or has_achievement("collector")
		"prism":
			return has_achievement("ng_clear")
	return false

signal skin_changed(id: String)

func set_skin(id: String) -> void:
	if not SKINS.has(id) or not is_skin_unlocked(id):
		return
	skin = id
	skin_changed.emit(id)
	save_progress()

func _ready() -> void:
	# Initialize with default state (or load if needed)
	reset_runtime_state()
	process_mode = Node.PROCESS_MODE_ALWAYS

## Play time counts while a level or the village is running (not menus, not paused).
func _process(delta: float) -> void:
	var cur := get_tree().current_scene
	if cur is Node2D and not get_tree().paused:
		stats["play_time"] = float(stats.get("play_time", 0.0)) + delta

# Debug hotkey (F9) to unlock all levels and grant +10 Nature Tokens — editor / debug builds only.
func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event.is_action_pressed("debug_unlock_all"):
		unlock_all_levels()
		add_tokens(10)
		var cur = get_tree().current_scene
		if cur and cur.has_method("refresh_doors"):
			cur.refresh_doors()

func reset_runtime_state() -> void:
	var defaults = SaveManager.get_default_data()
	unlocked_levels = defaults["unlocked_levels"].duplicate()
	completed_levels = defaults["completed_levels"].duplicate()
	collected_ids = defaults["collected_ids"].duplicate(true)
	best_times = defaults["best_times"].duplicate(true)
	best_stars = defaults.get("best_stars", {}).duplicate(true)
	achievements = []
	tutorial_seen = false
	dirt_dug = 0
	hard_mode = false
	ng_plus = 0
	trials_done = {}
	skin = ""
	stats = {}
	quick_slots = defaults["quick_slots"].duplicate()
	tokens = defaults["tokens"]
	unlocked_upgrades = defaults["unlocked_upgrades"].duplicate()
	seen_forms = defaults["seen_forms"].duplicate()
	story_stage = ""
	story_checkpoint = 0
	story_forms = []
	tips_seen = []
	weapon_slots = [{}, {}, {}]
	chests_opened = {}
	abilities = []
	bear_control = 0.0
	world = SaveManager.default_world()
	eye_adapt_time = 4.0
	body_parts = defaults["body_parts"].duplicate()
	body_equipped = defaults["body_equipped"].duplicate()
	reduce_screen_shake = bool(defaults.get("reduce_screen_shake", false))
	music_volume = float(defaults.get("music_volume", 0.8))
	sfx_volume = float(defaults.get("sfx_volume", 0.85))
	# settings.cfg (Settings autoload) wins over values stored in the save game
	var st = get_node_or_null("/root/Settings")
	if st and FileAccess.file_exists(st.PATH):
		st.call_deferred("load_settings")
	current_level_id = ""
	quick_slots_changed.emit(quick_slots)
	tokens_changed.emit(tokens)
	upgrades_changed.emit()

func start_new_game(hard: bool = false) -> void:
	reset_runtime_state()
	hard_mode = hard
	save_progress()

func continue_game() -> void:
	var data = SaveManager.load_game()
	unlocked_levels = data["unlocked_levels"]
	completed_levels = data["completed_levels"]
	collected_ids = data["collected_ids"]
	best_times = data["best_times"]
	best_stars = data.get("best_stars", {}).duplicate(true)
	achievements = data.get("achievements", []).duplicate()
	tutorial_seen = bool(data.get("tutorial_seen", false))
	dirt_dug = int(data.get("dirt_dug", 0))
	hard_mode = bool(data.get("hard_mode", false))
	ng_plus = int(data.get("ng_plus", 0))
	trials_done = data.get("trials_done", {}) if data.get("trials_done", {}) is Dictionary else {}
	skin = str(data.get("skin", ""))
	stats = data.get("stats", {}).duplicate()
	quick_slots = data.get("quick_slots", ["human", "bear", "fox", "bird"]).duplicate()
	normalize_quick_slots()
	tokens = int(data.get("tokens", 0))
	unlocked_upgrades = data.get("unlocked_upgrades", []).duplicate()
	seen_forms = data.get("seen_forms", ["human"]).duplicate()
	story_stage = data["story_stage"]
	story_checkpoint = data["story_checkpoint"]
	story_forms = data["story_forms"].duplicate()
	tips_seen = data["tips_seen"].duplicate()
	weapon_slots = data["weapon_slots"].duplicate(true)
	chests_opened = data["chests_opened"].duplicate()
	abilities = data["abilities"].duplicate()
	bear_control = data.get("bear_control", 0.0)
	world = (data.get("world", SaveManager.default_world()) as Dictionary).duplicate(true)
	eye_adapt_time = data["eye_adapt_time"]
	body_parts = data["body_parts"].duplicate()
	body_equipped = data["body_equipped"].duplicate()
	body_changed.emit()
	reduce_screen_shake = bool(data.get("reduce_screen_shake", false))
	music_volume = float(data.get("music_volume", 0.8))
	sfx_volume = float(data.get("sfx_volume", 0.85))
	# settings.cfg (Settings autoload) wins over values stored in the save game
	var st = get_node_or_null("/root/Settings")
	if st and FileAccess.file_exists(st.PATH):
		st.call_deferred("load_settings")
	if Engine.has_singleton("AudioManager") or get_node_or_null("/root/AudioManager") != null:
		get_node("/root/AudioManager").apply_saved_volumes()
	current_level_id = ""
	quick_slots_changed.emit(quick_slots)
	tokens_changed.emit(tokens)
	upgrades_changed.emit()

# ------------------------------------------------------------------ story

func start_story(hard: bool = false) -> void:
	reset_runtime_state()
	hard_mode = hard
	story_stage = "prologue"
	save_progress()

## Story stage -> its level
const STORY_SCENES := {
	"show_forest": "res://scenes/levels/show_forest.tscn",
	"show_pass": "res://scenes/levels/show_pass.tscn",
	"show_rocks": "res://scenes/levels/show_rocks.tscn",
	"show_cave": "res://scenes/levels/show_cave.tscn",
	"demo_lair": "res://scenes/levels/dragon_lair.tscn",
	"demo_dragon": "res://scenes/levels/dragon_sky.tscn",
	"demo_cave": "res://scenes/levels/sea_cave.tscn",
	"demo_sky": "res://scenes/levels/sky_islands.tscn",
	"prologue": PROLOGUE_SCENE,
	"chapter1_done": "res://scenes/levels/chapter2.tscn",
	"chapter2": "res://scenes/levels/chapter2.tscn",
	"chapter2_cave": "res://scenes/levels/chapter2_cave.tscn",
	"chapter2_ruins": "res://scenes/levels/chapter2_ruins.tscn",
	"chapter2_done": "res://scenes/levels/chapter3.tscn",
	"chapter3": "res://scenes/levels/chapter3.tscn",
	"dlc_road": "res://scenes/levels/dlc_road.tscn",
	"dlc_chapel": "res://scenes/levels/dlc_chapel.tscn",
	"dlc_burrow": "res://scenes/levels/dlc_burrow.tscn",
	"dlc_crag": "res://scenes/levels/dlc_crag.tscn",
	"dlc_giant": "res://scenes/levels/dlc_giant.tscn",
	"dlc_mask": "res://scenes/levels/dlc_mask.tscn",
	"trial_fox": "res://scenes/levels/trial_fox.tscn",
	"trial_tiger": "res://scenes/levels/trial_tiger.tscn",
	"trial_squirrel": "res://scenes/levels/trial_squirrel.tscn",
	"trial_mole": "res://scenes/levels/trial_mole.tscn",
	"trial_fish": "res://scenes/levels/trial_fish.tscn",
	"run_chain": "res://scenes/levels/run_chain.tscn",
	"run_boar": "res://scenes/levels/run_boar.tscn",
	"run_river": "res://scenes/levels/run_river.tscn",
	"run_eagle": "res://scenes/levels/run_eagle.tscn",
	"run_arena": "res://scenes/levels/run_arena.tscn",
	"chapter3_canopy": "res://scenes/levels/chapter3_canopy.tscn",
	"chapter3_pass": "res://scenes/levels/chapter3_pass.tscn",
	"chapter3_ambush": "res://scenes/levels/chapter3_ambush.tscn",
	"chapter3_camp": "res://scenes/levels/chapter3_camp.tscn",
	"chapter3_tower": "res://scenes/levels/chapter3_outpost.tscn",
	"chapter3_cellar": "res://scenes/levels/chapter3_cellar.tscn",
	"chapter3_home": "res://scenes/levels/chapter3_home.tscn",
	"chapter3_inner": "res://scenes/levels/chapter3_inner.tscn",
	"chapter3_beast": "res://scenes/levels/chapter3_inner.tscn",
	"chapter3_end": "res://scenes/levels/chapter3_end.tscn",
	"demo_end": "res://scenes/levels/world.tscn",
	"demo_world": "res://scenes/levels/world.tscn",
}

func story_scene(for_stage: String) -> String:
	return STORY_SCENES.get(for_stage, PROLOGUE_SCENE)

## Which scene "Continue" opens
func continue_scene() -> String:
	return HUB_SCENE if story_stage == "" else story_scene(story_stage)

func set_story_stage(new_stage: String) -> void:
	story_stage = new_stage
	story_checkpoint = 0
	save_progress()

func set_story_checkpoint(index: int, for_stage: String) -> void:
	if story_stage == "":
		return   # looking at the story from Test Mode
	if story_stage != for_stage:
		story_stage = for_stage
		story_checkpoint = 0
	if index > story_checkpoint:
		story_checkpoint = index
		save_progress()

## In the new campaign the full animals open one by one; everywhere else all are available
func is_form_unlocked(form_id: String) -> bool:
	if form_id == "dragon":          # he sleeps while the hero is under the mountain
		return form_id in story_forms and not story_stage.begins_with("dlc_")
	if form_id in lent:
		return true
	return test_mode or story_stage == "" or form_id == "human" or form_id in story_forms

## Open a full animal for good and put it on its key (the Bear is key 4)
func unlock_story_form(form_id: String, slot: int) -> void:
	if not (form_id in story_forms):
		story_forms.append(form_id)
	set_quick_slot(slot, form_id)
	save_progress()

## Does the Bear have a will of its own? In the new campaign and, if switched on, in Test Mode.
func bear_has_rage() -> bool:
	return cheat("bear_rage") if test_mode else story_stage != ""

func train_bear(amount: float, limit: float = BEAR_CONTROL_ALONE) -> void:
	if bear_control < limit:
		bear_control = minf(limit, bear_control + amount)

# ------------------------------------------------------------------ body parts

func unlock_body_part(id: String) -> void:
	if BodyPartRegistry.get_part(id) == null or id in body_parts:
		return
	body_parts.append(id)
	save_progress()

## Wear a part in its slot; "" takes the part in that slot off
func equip_body_part(slot: String, id: String) -> void:
	if id == "":
		body_equipped.erase(slot)
	else:
		var part := BodyPartRegistry.get_part(id)
		if part == null or part.slot != slot or not (id in body_parts):
			return
		body_equipped[slot] = id
	body_changed.emit()
	if SaveManager.has_save():
		save_progress()

# ------------------------------------------------------------------ weapons, chests, gifts

func set_weapon(slot: int, w: Dictionary) -> void:
	weapon_slots[slot] = w
	weapons_changed.emit()
	if SaveManager.has_save():
		save_progress()

func open_chest(id: String) -> void:
	if id != "":
		chests_opened[id] = true
		save_progress()

func has_ability(id: String) -> bool:
	return id in abilities

func give_ability(id: String) -> void:
	if not (id in abilities):
		abilities.append(id)
		save_progress()

# ------------------------------------------------------------------ Test Mode

func cheat(key: String) -> bool:
	return test_mode and bool(cheats.get(key, false))

func cheat_value(key: String) -> float:
	return float(cheats.get(key, 1.0)) if test_mode else 1.0

func start_test_mode() -> void:
	test_mode = true
	cheats = CHEAT_DEFAULTS.duplicate()
	SaveManager.current_path = SaveManager.TEST_SAVE_PATH
	if SaveManager.has_save():
		continue_game()   # keeps the quick slots and body from the last test
	else:
		reset_runtime_state()
	tutorial_seen = true
	seen_forms = FormRegistryAll.duplicate()
	unlocked_levels = LEVEL_ORDER.duplicate()
	completed_levels = LEVEL_ORDER.duplicate()
	unlocked_levels.append("boss_rush")
	unlocked_upgrades = []
	for u in upgrade_catalog.get_all_upgrades():
		unlocked_upgrades.append(u.id)
	for id in BodyPartRegistry.all():       # new parts are put on at once, the rest stays as it was
		if not (id in body_parts):
			body_parts.append(id)
			var slot: String = BodyPartRegistry.get_part(id).slot
			if str(body_equipped.get(slot, "")) == "":
				body_equipped[slot] = id
	tokens = 999
	save_progress()
	tokens_changed.emit(tokens)
	upgrades_changed.emit()

## Back to the story save (called by the main menu)
func leave_test_mode() -> void:
	if not test_mode:
		return
	test_mode = false
	cheats = CHEAT_DEFAULTS.duplicate()
	SaveManager.current_path = SaveManager.SAVE_PATH
	if SaveManager.has_save():
		continue_game()
	else:
		reset_runtime_state()

## The presentation (ChaseLevel): another heroine, nothing is saved, the story save waits untouched
var show_mode := false

func start_show(stage: String, checkpoint := 0) -> void:
	reset_runtime_state()
	show_mode = true
	story_stage = stage
	story_checkpoint = checkpoint
	story_forms = ["tiger"]          # her lynx takes the tiger's place
	set_quick_slot(2, "tiger")
	body_parts = ["hare_legs"]
	body_equipped = {"legs": "hare_legs"}
	body_changed.emit()

func leave_show() -> void:
	only_form = ""
	lend([])
	end_run(-1.0, [])
	if not show_mode:
		return
	show_mode = false
	if SaveManager.has_save():
		continue_game()
	else:
		reset_runtime_state()

## A run from the board in the village (Runs): the story waits, nothing of it changes
var running := ""
var run_from := Vector2.ZERO        # where in the world it was started

func start_run(id: String) -> void:
	save_progress()
	running = id
	story_stage = Runs.LIST[id]["stage"]
	story_checkpoint = int(Runs.LIST[id].get("cp", 0))

## A trial is won: the animal stays with the hero. It takes a free key, otherwise it is on the wheel. True = it is new
func win_spirit(id: String) -> bool:
	var form: String = Runs.LIST[id].get("spirit", "")
	if form == "" or form in story_forms:
		return false
	story_forms.append(form)
	for slot in [4, 3, 2]:
		if not get_slot_form_id(slot) in story_forms:
			set_quick_slot(slot, form)
			break
	if SPIRITS.all(func(f): return f in story_forms):
		unlock_achievement("spirits")
	save_progress()
	return true

const SPIRITS := ["fox", "squirrel", "mole", "fish", "tiger"]

## Back to the story as it was; seconds < 0 = given up. Returns [best before, is it a record]
func end_run(seconds: float, trace: Array) -> Array:
	var id := running
	if id == "":
		return [0.0, false]
	running = ""
	only_form = ""
	lend([])
	continue_game()
	var r: Dictionary = Runs.records()
	var old := float(r.get(id, {}).get("t", 0.0))
	var better := seconds > 0.0 and (old <= 0.0 or seconds < old)
	if better:
		r[id] = {"t": seconds, "ghost": trace}
		save_progress()
	return [old, better]

func save_progress() -> void:
	if show_mode or running != "":
		return
	var data = {
		"unlocked_levels": unlocked_levels,
		"completed_levels": completed_levels,
		"collected_ids": collected_ids,
		"best_times": best_times,
		"best_stars": best_stars,
		"achievements": achievements,
		"tutorial_seen": tutorial_seen,
		"dirt_dug": dirt_dug,
		"hard_mode": hard_mode,
		"ng_plus": ng_plus,
		"trials_done": trials_done,
		"skin": skin,
		"stats": stats,
		"quick_slots": quick_slots,
		"tokens": tokens,
		"unlocked_upgrades": unlocked_upgrades,
		"seen_forms": seen_forms,
		"story_stage": story_stage,
		"story_checkpoint": story_checkpoint,
		"story_forms": story_forms,
		"tips_seen": tips_seen,
		"weapon_slots": weapon_slots,
		"chests_opened": chests_opened,
		"abilities": abilities,
		"bear_control": bear_control,
		"world": world,
		"eye_adapt_time": eye_adapt_time,
		"body_parts": body_parts,
		"body_equipped": body_equipped,
		"reduce_screen_shake": reduce_screen_shake,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
	}
	SaveManager.save_game(data)

func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_music_volume"):
		am.set_music_volume(music_volume)
	var st = get_node_or_null("/root/Settings")
	if st:
		st.save_settings()
	if SaveManager.has_save():
		save_progress()

func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_sfx_volume"):
		am.set_sfx_volume(sfx_volume)
	var st = get_node_or_null("/root/Settings")
	if st:
		st.save_settings()
	if SaveManager.has_save():
		save_progress()

func set_reduce_screen_shake(enabled: bool) -> void:
	reduce_screen_shake = enabled
	var st = get_node_or_null("/root/Settings")
	if st:
		st.save_settings()
	if SaveManager.has_save():
		save_progress()

func has_seen_form(form_id: String) -> bool:
	return form_id in seen_forms

func mark_form_seen(form_id: String) -> void:
	if not (form_id in seen_forms):
		seen_forms.append(form_id)
		if seen_forms.size() >= FormRegistryAll.size():
			unlock_achievement("all_forms")
		if SaveManager.has_save():
			save_progress()

func has_upgrade(upgrade_id: String) -> bool:
	return upgrade_id in unlocked_upgrades

## Skills a skill still needs (empty = ready to learn)
func missing_requirements(upgrade_id: String) -> Array:
	var upg = upgrade_catalog.get_upgrade_by_id(upgrade_id)
	var out: Array = []
	if upg == null:
		return out
	for r in upg.requires:
		if not has_upgrade(r):
			out.append(r)
	return out

func purchase_upgrade(upgrade_id: String) -> bool:
	if has_upgrade(upgrade_id):
		return false
	var upg = upgrade_catalog.get_upgrade_by_id(upgrade_id)
	if upg == null or tokens < upg.cost or not missing_requirements(upgrade_id).is_empty():
		return false
	tokens -= upg.cost
	unlocked_upgrades.append(upgrade_id)
	if unlocked_upgrades.size() >= 5:
		unlock_achievement("big_spender")
	tokens_changed.emit(tokens)
	upgrades_changed.emit()
	save_progress()
	return true

func add_tokens(amount: int) -> void:
	tokens = maxi(0, tokens + amount)
	tokens_changed.emit(tokens)
	if SaveManager.has_save():
		save_progress()

## While this is set the hero has one form and no others (the dragon in the last fight). Never saved.
var only_form := "":
	set(v):
		only_form = v
		quick_slots_changed.emit(quick_slots)

## The beasts of the story on their keys: the Bear, then the Eagle
func story_slots() -> void:
	set_quick_slot(2, "bear")
	set_quick_slot(3, "bird")

## Animals that a level lends: they come first on the keys, the hero's own ones after them. Never saved.
var lent: Array = []

func lend(list: Array) -> void:
	if list.is_empty() and lent.is_empty():
		return
	lent = list.duplicate()
	quick_slots_changed.emit(quick_slots)

func _lent_slots() -> Array:
	var a := lent.duplicate()
	for f in quick_slots:
		if f != "human" and not f in a and is_form_unlocked(f):
			a.append(f)
	a.resize(3)
	return a

func get_slot_form_id(slot_index: int) -> String:
	if only_form != "":
		return only_form if slot_index == 2 else ""
	if not lent.is_empty() and slot_index > 1:
		var f = _lent_slots()[slot_index - 2] if slot_index < 5 else null
		return f if f != null else ""
	var idx = slot_index - 1
	if idx >= 0 and idx < quick_slots.size():
		return quick_slots[idx]
	return ""

func set_quick_slot(slot_index: int, form_id: String) -> void:
	var idx = slot_index - 1
	if idx < 0 or idx >= quick_slots.size():
		return
	# Slot 1 is always the Human; the Human never goes to slots 2-4.
	if idx == 0 or form_id == "human":
		return
	# If the form is already in another slot, swap the two so there are no duplicates.
	var existing := quick_slots.find(form_id)
	if existing == idx:
		return
	if existing > 0:
		quick_slots[existing] = quick_slots[idx]
	quick_slots[idx] = form_id
	quick_slots_changed.emit(quick_slots)
	if SaveManager.has_save():
		save_progress()

## Keep the loadout valid: Human on slot 1, three distinct animals on 2-4.
func normalize_quick_slots() -> void:
	var animals: Array = []
	for fid in quick_slots:
		if fid != "human" and fid != "" and not animals.has(fid):
			animals.append(fid)
	for fid in ["bear", "fox", "bird", "fish", "tiger", "mole"]:
		if animals.size() >= 3:
			break
		if not animals.has(fid):
			animals.append(fid)
	quick_slots = ["human", animals[0], animals[1], animals[2]]

func is_level_unlocked(level_id: String) -> bool:
	if level_id == "water_climb":
		return true
	if level_id == "boss_rush":
		return is_level_completed("level_5")
	return level_id in unlocked_levels

func is_level_completed(level_id: String) -> bool:
	return level_id in completed_levels

func get_collected_for_level(level_id: String) -> Array:
	if collected_ids.has(level_id):
		return collected_ids[level_id]
	return []

func get_best_time(level_id: String) -> float:
	if best_times.has(level_id):
		return float(best_times[level_id])
	return -1.0

func record_level_completion(level_id: String, time_taken: float, newly_collected: Array) -> void:
	if not (level_id in completed_levels):
		completed_levels.append(level_id)
	
	# Unlock next level in sequence
	var idx = LEVEL_ORDER.find(level_id)
	if idx != -1 and idx + 1 < LEVEL_ORDER.size():
		var next_id = LEVEL_ORDER[idx + 1]
		if not (next_id in unlocked_levels):
			unlocked_levels.append(next_id)
	
	# Merge unique collectible IDs & award 1 Nature Token per newly found collectible
	var existing: Array = get_collected_for_level(level_id).duplicate()
	var new_token_count: int = 0
	for cid in newly_collected:
		if not (cid in existing):
			existing.append(cid)
			new_token_count += 1
	collected_ids[level_id] = existing
	if new_token_count > 0:
		tokens += new_token_count
		tokens_changed.emit(tokens)
	
	# Update best time
	if not best_times.has(level_id) or time_taken < float(best_times[level_id]):
		best_times[level_id] = time_taken
	
	# Stars: 1 for finishing, 1 for every collectible in the level, 1 for beating the par time
	var stars := 1
	var total: int = int(LEVEL_TOTAL_COLLECTIBLES.get(level_id, 0))
	if total > 0 and existing.size() >= total:
		stars += 1
	if time_taken <= float(LEVEL_PAR_TIMES.get(level_id, 0.0)):
		stars += 1
	last_stars = stars
	if stars > int(best_stars.get(level_id, 0)):
		best_stars[level_id] = stars
	var done_ids := {"forest": "forest_done", "level_2": "coast_done", "level_3": "peak_done", "level_4": "caves_done", "level_5": "sky"}
	if done_ids.has(level_id):
		unlock_achievement(done_ids[level_id])
	if stars >= 3:
		unlock_achievement("three_stars")
	if level_deaths == 0:
		unlock_achievement("untouchable")
	if hard_mode and level_id == "level_5":
		unlock_achievement("hardened")
	if ng_plus > 0 and level_id == "level_5":
		unlock_achievement("ng_clear")
	var tc := total_crystals()
	if tc[1] > 0 and tc[0] >= tc[1]:
		unlock_achievement("collector")
	if level_id == "level_5" and not ("boss_rush" in unlocked_levels):
		unlocked_levels.append("boss_rush")
	
	save_progress()

func unlock_all_levels() -> void:
	for lvl_id in LEVEL_ORDER:
		if not (lvl_id in unlocked_levels):
			unlocked_levels.append(lvl_id)
	save_progress()
	print("[GameState] DEBUG: All levels unlocked!")

func get_best_stars(level_id: String) -> int:
	return int(best_stars.get(level_id, 0))

static func stars_text(n: int) -> String:
	return "★".repeat(clampi(n, 0, 3)) + "☆".repeat(3 - clampi(n, 0, 3))


## ---------------------------------------------------------------------------
## Achievements
## ---------------------------------------------------------------------------
const FormRegistryAll: Array = ["human", "bear", "fox", "bird", "fish", "tiger", "mole", "squirrel"]

func is_trial_done(id: String) -> bool:
	return trials_done.has(id)

## A platforming trial was cleared: tokens once, plus an achievement when all of them are done
func complete_trial(id: String, reward_tokens: int) -> void:
	if trials_done.has(id):
		return
	trials_done[id] = true
	stat_add("trials")
	add_tokens(reward_tokens)
	unlock_achievement("trial_first")
	if trials_done.size() >= TRIAL_COUNT:
		unlock_achievement("trial_all")
	save_progress()

func has_achievement(id: String) -> bool:
	return id in achievements

func unlock_achievement(id: String) -> void:
	if test_mode or show_mode or id in achievements or not ACHIEVEMENTS.has(id):
		return
	achievements.append(id)
	var title: String = ACHIEVEMENTS[id][0]
	achievement_unlocked.emit(id, title)
	_show_achievement_toast(title, ACHIEVEMENTS[id][1])
	if SaveManager.has_save():
		save_progress()

func _show_achievement_toast(title: String, desc: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	get_tree().root.add_child(layer)
	var panel := PanelContainer.new()
	var sb := UIStyle.sign_board(12, 3)
	panel.add_theme_stylebox_override("panel", sb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	panel.add_child(vb)
	var t := Label.new()
	t.text = "🏆 " + tr(title)
	t.add_theme_font_size_override("font_size", 8)
	t.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	vb.add_child(t)
	var d := Label.new()
	d.text = tr(desc)
	d.add_theme_font_size_override("font_size", 6)
	d.add_theme_color_override("font_color", Color(0.85, 0.87, 0.92))
	vb.add_child(d)
	layer.add_child(panel)
	panel.position = Vector2(480 - 170, -40)
	panel.custom_minimum_size = Vector2(160, 0)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("achievement", 0.0)
	var tw = panel.create_tween()
	tw.tween_property(panel, "position:y", 6.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.6)
	tw.tween_property(panel, "position:y", -40.0, 0.25)
	tw.tween_callback(layer.queue_free)
