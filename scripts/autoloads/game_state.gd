extends Node

## Autoload singleton holding runtime progression state and level registry.

const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"
const HUB_SCENE: String = "res://scenes/levels/hub_village.tscn"

const LEVEL_ORDER: Array[String] = ["forest", "level_2", "level_3"]

const LEVEL_SCENES: Dictionary = {
	"forest": "res://scenes/levels/forest_level.tscn",
	"level_2": "res://scenes/levels/level_2.tscn",
	"level_3": "res://scenes/levels/level_3.tscn",
	"water_climb": "res://scenes/levels/water_climb_room.tscn",
}

const LEVEL_NAMES: Dictionary = {
	"forest": "1. Forest",
	"level_2": "2. Cavern",
	"level_3": "3. Peak",
}

const LEVEL_TOTAL_COLLECTIBLES: Dictionary = {
	"forest": 5,
	"level_2": 0,
	"level_3": 0,
}

signal quick_slots_changed(slots: Array)

var unlocked_levels: Array = ["forest"]
var completed_levels: Array = []
var collected_ids: Dictionary = {}
var best_times: Dictionary = {}
var quick_slots: Array = ["human", "bear", "fox", "bird"]
var current_level_id: String = ""

func _ready() -> void:
	# Initialize with default state (or load if needed)
	reset_runtime_state()

# Debug hotkey (F9) to unlock all levels — easy to remove later.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_unlock_all"):
		unlock_all_levels()
		var cur = get_tree().current_scene
		if cur and cur.has_method("refresh_doors"):
			cur.refresh_doors()

func reset_runtime_state() -> void:
	var defaults = SaveManager.get_default_data()
	unlocked_levels = defaults["unlocked_levels"].duplicate()
	completed_levels = defaults["completed_levels"].duplicate()
	collected_ids = defaults["collected_ids"].duplicate(true)
	best_times = defaults["best_times"].duplicate(true)
	quick_slots = defaults["quick_slots"].duplicate()
	current_level_id = ""
	quick_slots_changed.emit(quick_slots)

func start_new_game() -> void:
	reset_runtime_state()
	save_progress()

func continue_game() -> void:
	var data = SaveManager.load_game()
	unlocked_levels = data["unlocked_levels"]
	completed_levels = data["completed_levels"]
	collected_ids = data["collected_ids"]
	best_times = data["best_times"]
	quick_slots = data.get("quick_slots", ["human", "bear", "fox", "bird"]).duplicate()
	current_level_id = ""
	quick_slots_changed.emit(quick_slots)

func save_progress() -> void:
	var data = {
		"unlocked_levels": unlocked_levels,
		"completed_levels": completed_levels,
		"collected_ids": collected_ids,
		"best_times": best_times,
		"quick_slots": quick_slots,
	}
	SaveManager.save_game(data)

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
	
	# Merge unique collectible IDs
	var existing: Array = get_collected_for_level(level_id).duplicate()
	for cid in newly_collected:
		if not (cid in existing):
			existing.append(cid)
	collected_ids[level_id] = existing
	
	# Update best time
	if not best_times.has(level_id) or time_taken < float(best_times[level_id]):
		best_times[level_id] = time_taken
	
	save_progress()

func unlock_all_levels() -> void:
	for lvl_id in LEVEL_ORDER:
		if not (lvl_id in unlocked_levels):
			unlocked_levels.append(lvl_id)
	save_progress()
	print("[GameState] DEBUG: All levels unlocked!")
