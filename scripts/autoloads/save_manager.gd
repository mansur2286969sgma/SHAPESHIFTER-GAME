extends Node

## Autoload singleton for JSON save/load operations in user://.
## Safely handles missing or corrupted save files by falling back to defaults.

const SAVE_PATH: String = "user://save_data.json"
## Test Mode keeps its own file, so nothing done there can touch the story save
const TEST_SAVE_PATH: String = "user://test_mode.json"

var current_path: String = SAVE_PATH

func get_default_data() -> Dictionary:
	return {
		"unlocked_levels": ["forest"],
		"completed_levels": [],
		"collected_ids": {},
		"best_times": {},
		"best_stars": {},
		"achievements": [],
		"tutorial_seen": false,
		"dirt_dug": 0,
		"quick_slots": ["human", "bear", "fox", "bird"],
		"tokens": 0,
		"unlocked_upgrades": [],
		"seen_forms": ["human"],
		"reduce_screen_shake": false,
		"music_volume": 0.8,
		"sfx_volume": 0.85,
		"hard_mode": false,
		"skin": "",
		"stats": {},
		"ng_plus": 0,
		"trials_done": {},
		"story_stage": "",
		"story_checkpoint": 0,
		"story_forms": [],
		"tips_seen": [],
		"weapon_slots": [{}, {}, {}],
		"chests_opened": {},
		"abilities": [],
		"bear_control": 0.0,
		"world": default_world(),
		"eye_adapt_time": 4.0,
		"body_parts": BodyPartRegistry.STARTING.duplicate(),
		"body_equipped": BodyPartRegistry.default_equipped(),
	}

## The open world after the demo: calendar, clock (0..1), what the hero has gathered,
## what he has cut down {id: day}, how far the carpenter is
func default_world() -> Dictionary:
	return {"day": 1, "clock": 0.06, "wood": 0, "stone": 0, "boards": 0, "gone": {}, "carpenter": 0, "fire": -1, "seen": [], "build": {}, "built": [], "friends": {}}

func has_save() -> bool:
	return FileAccess.file_exists(current_path)

func save_game(data: Dictionary) -> bool:
	var file = FileAccess.open(current_path, FileAccess.WRITE)
	if file == null:
		printerr("[SaveManager] Failed to open save file for writing: ", current_path)
		return false
	
	var json_str = JSON.stringify(data, "\t")
	file.store_string(json_str)
	file.close()
	return true

func load_game() -> Dictionary:
	if not has_save():
		return get_default_data()
	
	var file = FileAccess.open(current_path, FileAccess.READ)
	if file == null:
		printerr("[SaveManager] Failed to open save file; starting fresh.")
		return get_default_data()
	
	var text = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var err = json.parse(text)
	if err != OK or not (json.data is Dictionary):
		printerr("[SaveManager] Corrupted save file detected; starting fresh.")
		return get_default_data()
	
	var raw: Dictionary = json.data
	var clean: Dictionary = get_default_data()
	
	if raw.get("unlocked_levels") is Array:
		var arr: Array = []
		for item in raw["unlocked_levels"]:
			if item is String and not item in arr:
				arr.append(item)
		if not ("forest" in arr):
			arr.insert(0, "forest")
		clean["unlocked_levels"] = arr
	
	if raw.get("completed_levels") is Array:
		var comp: Array = []
		for item in raw["completed_levels"]:
			if item is String and not item in comp:
				comp.append(item)
		clean["completed_levels"] = comp
	
	if raw.get("collected_ids") is Dictionary:
		var col_dict: Dictionary = {}
		for lvl_id in raw["collected_ids"]:
			if lvl_id is String and raw["collected_ids"][lvl_id] is Array:
				var ids: Array = []
				for cid in raw["collected_ids"][lvl_id]:
					if cid is String and not cid in ids:
						ids.append(cid)
				col_dict[lvl_id] = ids
		clean["collected_ids"] = col_dict
	
	if raw.get("best_times") is Dictionary:
		var times_dict: Dictionary = {}
		for lvl_id in raw["best_times"]:
			var val = raw["best_times"][lvl_id]
			if lvl_id is String and (val is float or val is int):
				times_dict[lvl_id] = float(val)
		clean["best_times"] = times_dict
	
	if raw.get("best_stars") is Dictionary:
		var st: Dictionary = {}
		for lvl_id in raw["best_stars"]:
			var v = raw["best_stars"][lvl_id]
			if lvl_id is String and (v is int or v is float):
				st[lvl_id] = clampi(int(v), 0, 3)
		clean["best_stars"] = st
	
	if raw.get("quick_slots") is Array and raw["quick_slots"].size() == 4:
		var slots_arr: Array = []
		var valid = true
		for s in raw["quick_slots"]:
			if s is String and not s.is_empty():
				slots_arr.append(s)
			else:
				valid = false
				break
		if valid:
			clean["quick_slots"] = slots_arr
	
	if raw.get("unlocked_upgrades") is Array:
		var upgs: Array = []
		for u in raw["unlocked_upgrades"]:
			if u is String and not (u in upgs):
				upgs.append(u)
		clean["unlocked_upgrades"] = upgs
	
	if raw.get("seen_forms") is Array:
		var sforms: Array = ["human"]
		for sf in raw["seen_forms"]:
			if sf is String and not (sf in sforms):
				sforms.append(sf)
		clean["seen_forms"] = sforms
	
	if raw.get("achievements") is Array:
		var ach: Array = []
		for a in raw["achievements"]:
			if a is String and not (a in ach):
				ach.append(a)
		clean["achievements"] = ach
	if raw.get("tutorial_seen") is bool:
		clean["tutorial_seen"] = raw["tutorial_seen"]
	if raw.get("dirt_dug") is int or raw.get("dirt_dug") is float:
		clean["dirt_dug"] = maxi(0, int(raw["dirt_dug"]))
	
	if raw.get("stats") is Dictionary:
		var st := {}
		for k in raw["stats"]:
			var v = raw["stats"][k]
			if k is String and (v is int or v is float):
				st[k] = maxf(0.0, float(v))
		clean["stats"] = st
	if raw.get("hard_mode") is bool:
		clean["hard_mode"] = raw["hard_mode"]
	if raw.get("skin") is String:
		clean["skin"] = raw["skin"]
	# "" = a save of the old campaign: it keeps going in the old village
	if raw.get("story_stage") is String:
		clean["story_stage"] = raw["story_stage"]
	if raw.get("story_checkpoint") is float or raw.get("story_checkpoint") is int:
		clean["story_checkpoint"] = maxi(0, int(raw["story_checkpoint"]))
	if raw.get("tips_seen") is Array:
		clean["tips_seen"] = raw["tips_seen"].filter(func(f): return f is String)
	if raw.get("story_forms") is Array:
		clean["story_forms"] = raw["story_forms"].filter(func(f): return f is String)
	if raw.get("weapon_slots") is Array and raw["weapon_slots"].size() == 3:
		var ws: Array = []
		for w in raw["weapon_slots"]:
			if w is Dictionary and Food.is_food(w):
				ws.append(Food.make(str(w["id"])))
			elif w is Dictionary and WeaponRegistry.ALL.has(str(w.get("id", ""))) and int(w.get("left", 0)) > 0:
				ws.append({"id": str(w["id"]), "left": int(w["left"]), "max": maxi(1, int(w.get("max", WeaponRegistry.WHOLE)))})
			else:
				ws.append({})
		clean["weapon_slots"] = ws
	if raw.get("chests_opened") is Dictionary:
		clean["chests_opened"] = raw["chests_opened"]
	if raw.get("abilities") is Array:
		clean["abilities"] = raw["abilities"].filter(func(a): return a is String)
	if raw.get("bear_control") is float or raw.get("bear_control") is int:
		clean["bear_control"] = clampf(float(raw["bear_control"]), 0.0, 1.0)
	if raw.get("world") is Dictionary:
		var wd := default_world()
		for k in wd:
			var v = raw["world"].get(k)
			if k == "gone":
				if v is Dictionary:
					wd[k] = v
			elif k == "built":
				if v is Array:
					wd[k] = v.filter(func(e): return e is String and e in ["tavern", "house2", "bridge"])
			elif k == "build":
				if v is Dictionary and str(v.get("id", "")) in ["tavern", "house2"]:
					wd[k] = {"id": str(v["id"]), "stage": clampi(int(v.get("stage", 0)), 0, 2), "day": int(v.get("day", 0)), "on": bool(v.get("on", false))}
			elif k == "friends":
				if v is Dictionary:
					wd[k] = v
			elif k == "seen":
				if v is Array:
					wd[k] = v.filter(func(e): return e is float or e is int).map(func(e): return int(e))
			elif v is float or v is int:
				wd[k] = clampf(float(v), 0.0, 0.999) if k == "clock" else int(v)
		clean["world"] = wd
	if raw.get("eye_adapt_time") is float or raw.get("eye_adapt_time") is int:
		clean["eye_adapt_time"] = clampf(float(raw["eye_adapt_time"]), 0.3, 10.0)
	# Old saves have no body parts yet: they keep the starting ones from the defaults
	if raw.get("body_parts") is Array:
		var parts: Array = BodyPartRegistry.STARTING.duplicate()
		for id in raw["body_parts"]:
			if id is String and BodyPartRegistry.get_part(id) != null and not (id in parts):
				parts.append(id)
		clean["body_parts"] = parts
	if raw.get("body_equipped") is Dictionary:
		var worn := {}
		for slot in raw["body_equipped"]:
			var part := BodyPartRegistry.get_part(str(raw["body_equipped"][slot]))
			if part != null and part.slot == slot and part.id in clean["body_parts"]:
				worn[slot] = part.id
		clean["body_equipped"] = worn
	if raw.get("trials_done") is Dictionary:
		clean["trials_done"] = raw["trials_done"]
	if raw.get("ng_plus") is int or raw.get("ng_plus") is float:
		clean["ng_plus"] = clampi(int(raw["ng_plus"]), 0, 99)
	
	if raw.get("reduce_screen_shake") is bool:
		clean["reduce_screen_shake"] = bool(raw["reduce_screen_shake"])
	
	if raw.get("music_volume") is float or raw.get("music_volume") is int:
		clean["music_volume"] = clampf(float(raw["music_volume"]), 0.0, 1.0)
	if raw.get("sfx_volume") is float or raw.get("sfx_volume") is int:
		clean["sfx_volume"] = clampf(float(raw["sfx_volume"]), 0.0, 1.0)
	
	# Migration for old saves: if tokens field is missing, grant 1 token per already-collected item
	if raw.has("tokens") and (raw["tokens"] is int or raw["tokens"] is float):
		clean["tokens"] = maxi(0, int(raw["tokens"]))
	else:
		var migrated_tokens: int = 0
		for lvl_id in clean["collected_ids"]:
			migrated_tokens += clean["collected_ids"][lvl_id].size()
		clean["tokens"] = migrated_tokens
	
	return clean

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(current_path))
