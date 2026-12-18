extends Node

## Autoload singleton holding runtime progression state and level registry.

const UpgradeCatalogClass = preload("res://scripts/upgrades/upgrade_catalog.gd")

const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"
const HUB_SCENE: String = "res://scenes/levels/hub_village.tscn"

const LEVEL_ORDER: Array[String] = ["forest", "level_2", "level_3", "level_4"]

const LEVEL_SCENES: Dictionary = {
	"forest": "res://scenes/levels/forest_level.tscn",
	"level_2": "res://scenes/levels/coast_level.tscn",
	"level_3": "res://scenes/levels/level_3.tscn",
	"level_4": "res://scenes/levels/level_4.tscn",
	"water_climb": "res://scenes/levels/water_climb_room.tscn",
}

const LEVEL_NAMES: Dictionary = {
	"forest": "1. Forest",
	"level_2": "2. Coast",
	"level_3": "3. Peak",
	"level_4": "4. Caves",
}

const LEVEL_TOTAL_COLLECTIBLES: Dictionary = {
	"forest": 5,
	"level_2": 6,
	"level_3": 8,
	"level_4": 6,
}

## Target times (seconds) for the third star
const LEVEL_PAR_TIMES: Dictionary = {
	"forest": 150.0,
	"level_2": 210.0,
	"level_3": 200.0,
	"level_4": 240.0,
}

## id -> [title, description]
const ACHIEVEMENTS: Dictionary = {
	"first_stomp": ["Boing!", "Stomp an enemy by landing on its head."],
	"spark_chain": ["Spark Chain", "Grab 10 sparks in a row."],
	"all_forms": ["True Shapeshifter", "Unlock every form."],
	"forest_done": ["Into the Woods", "Finish the Forest."],
	"coast_done": ["Sea Legs", "Finish the Coast."],
	"peak_done": ["Summit", "Finish the Peak."],
	"caves_done": ["Deep Down", "Finish the Caves."],
	"three_stars": ["Perfectionist", "Get 3 stars on a level."],
	"untouchable": ["Untouchable", "Finish a level without falling or fainting."],
	"big_spender": ["Big Spender", "Buy 5 upgrades."],
	"yeti": ["Yeti Tamer", "Defeat the Yeti on the summit."],
	"digger": ["Tunnel Vision", "Dig through 10 dirt blocks as the Mole."],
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
var quick_slots: Array = ["human", "bear", "fox", "bird"]
var tokens: int = 0
var unlocked_upgrades: Array = []
var seen_forms: Array = ["human"]
var reduce_screen_shake: bool = false
var music_volume: float = 0.8
var sfx_volume: float = 0.85
var upgrade_catalog: Resource = UpgradeCatalogClass.new()
var current_level_id: String = ""

## Difficulty per level: enemy health multiplier, contact damage, speed multiplier.
const LEVEL_DIFFICULTY: Dictionary = {
	"forest": {"hp": 1.0, "dmg": 1, "speed": 1.0},
	"level_2": {"hp": 1.25, "dmg": 1, "speed": 1.1},
	"level_3": {"hp": 1.5, "dmg": 2, "speed": 1.15},
	"level_4": {"hp": 1.75, "dmg": 2, "speed": 1.2},
}

## Difficulty for the level a node belongs to (looks at the scene root's level_id).
func difficulty_for(node: Node) -> Dictionary:
	var root: Node = node.owner if node.owner else node.get_tree().current_scene
	var lid: String = ""
	if root and "level_id" in root:
		lid = str(root.level_id)
	if lid == "":
		lid = current_level_id
	return LEVEL_DIFFICULTY.get(lid, {"hp": 1.0, "dmg": 1, "speed": 1.0})

func _ready() -> void:
	# Initialize with default state (or load if needed)
	reset_runtime_state()

# Debug hotkey (F9) to unlock all levels and grant +10 Nature Tokens — easy to remove later.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_unlock_all"):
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
	quick_slots = defaults["quick_slots"].duplicate()
	tokens = defaults["tokens"]
	unlocked_upgrades = defaults["unlocked_upgrades"].duplicate()
	seen_forms = defaults["seen_forms"].duplicate()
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

func start_new_game() -> void:
	reset_runtime_state()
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
	quick_slots = data.get("quick_slots", ["human", "bear", "fox", "bird"]).duplicate()
	normalize_quick_slots()
	tokens = int(data.get("tokens", 0))
	unlocked_upgrades = data.get("unlocked_upgrades", []).duplicate()
	seen_forms = data.get("seen_forms", ["human"]).duplicate()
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

func save_progress() -> void:
	var data = {
		"unlocked_levels": unlocked_levels,
		"completed_levels": completed_levels,
		"collected_ids": collected_ids,
		"best_times": best_times,
		"best_stars": best_stars,
		"achievements": achievements,
		"tutorial_seen": tutorial_seen,
		"dirt_dug": dirt_dug,
		"quick_slots": quick_slots,
		"tokens": tokens,
		"unlocked_upgrades": unlocked_upgrades,
		"seen_forms": seen_forms,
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

func purchase_upgrade(upgrade_id: String) -> bool:
	if has_upgrade(upgrade_id):
		return false
	var upg = upgrade_catalog.get_upgrade_by_id(upgrade_id)
	if upg == null or tokens < upg.cost:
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

func get_slot_form_id(slot_index: int) -> String:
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
	var done_ids := {"forest": "forest_done", "level_2": "coast_done", "level_3": "peak_done", "level_4": "caves_done"}
	if done_ids.has(level_id):
		unlock_achievement(done_ids[level_id])
	if stars >= 3:
		unlock_achievement("three_stars")
	if level_deaths == 0:
		unlock_achievement("untouchable")
	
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
const FormRegistryAll: Array = ["human", "bear", "fox", "bird", "fish", "tiger", "mole"]

func has_achievement(id: String) -> bool:
	return id in achievements

func unlock_achievement(id: String) -> void:
	if id in achievements or not ACHIEVEMENTS.has(id):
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
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.12, 0.92)
	sb.border_color = Color(1.0, 0.82, 0.3)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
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
