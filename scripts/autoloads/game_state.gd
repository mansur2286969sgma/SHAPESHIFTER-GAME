extends Node

## Autoload singleton holding runtime progression state and level registry.

const UpgradeCatalogClass = preload("res://scripts/upgrades/upgrade_catalog.gd")

const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"
const HUB_SCENE: String = "res://scenes/levels/hub_village.tscn"

const LEVEL_ORDER: Array[String] = ["forest", "level_2", "level_3"]

const LEVEL_SCENES: Dictionary = {
	"forest": "res://scenes/levels/forest_level.tscn",
	"level_2": "res://scenes/levels/coast_level.tscn",
	"level_3": "res://scenes/levels/level_3.tscn",
	"water_climb": "res://scenes/levels/water_climb_room.tscn",
}

const LEVEL_NAMES: Dictionary = {
	"forest": "1. Forest",
	"level_2": "2. Coast",
	"level_3": "3. Peak",
}

const LEVEL_TOTAL_COLLECTIBLES: Dictionary = {
	"forest": 5,
	"level_2": 6,
	"level_3": 8,
}

## Target times (seconds) for the third star
const LEVEL_PAR_TIMES: Dictionary = {
	"forest": 150.0,
	"level_2": 210.0,
	"level_3": 200.0,
}

signal quick_slots_changed(slots: Array)
signal tokens_changed(new_amount: int)
signal upgrades_changed()

var unlocked_levels: Array = ["forest"]
var completed_levels: Array = []
var collected_ids: Dictionary = {}
var best_times: Dictionary = {}
var best_stars: Dictionary = {}
var last_stars: int = 0
var quick_slots: Array = ["human", "bear", "fox", "bird"]
var tokens: int = 0
var unlocked_upgrades: Array = []
var seen_forms: Array = ["human"]
var reduce_screen_shake: bool = false
var music_volume: float = 0.8
var sfx_volume: float = 0.85
var upgrade_catalog: Resource = UpgradeCatalogClass.new()
var current_level_id: String = ""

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
	quick_slots = defaults["quick_slots"].duplicate()
	tokens = defaults["tokens"]
	unlocked_upgrades = defaults["unlocked_upgrades"].duplicate()
	seen_forms = defaults["seen_forms"].duplicate()
	reduce_screen_shake = bool(defaults.get("reduce_screen_shake", false))
	music_volume = float(defaults.get("music_volume", 0.8))
	sfx_volume = float(defaults.get("sfx_volume", 0.85))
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
	quick_slots = data.get("quick_slots", ["human", "bear", "fox", "bird"]).duplicate()
	tokens = int(data.get("tokens", 0))
	unlocked_upgrades = data.get("unlocked_upgrades", []).duplicate()
	seen_forms = data.get("seen_forms", ["human"]).duplicate()
	reduce_screen_shake = bool(data.get("reduce_screen_shake", false))
	music_volume = float(data.get("music_volume", 0.8))
	sfx_volume = float(data.get("sfx_volume", 0.85))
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
	if SaveManager.has_save():
		save_progress()

func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_sfx_volume"):
		am.set_sfx_volume(sfx_volume)
	if SaveManager.has_save():
		save_progress()

func set_reduce_screen_shake(enabled: bool) -> void:
	reduce_screen_shake = enabled
	if SaveManager.has_save():
		save_progress()

func has_seen_form(form_id: String) -> bool:
	return form_id in seen_forms

func mark_form_seen(form_id: String) -> void:
	if not (form_id in seen_forms):
		seen_forms.append(form_id)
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
	quick_slots[idx] = form_id
	quick_slots_changed.emit(quick_slots)
	if SaveManager.has_save():
		save_progress()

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
