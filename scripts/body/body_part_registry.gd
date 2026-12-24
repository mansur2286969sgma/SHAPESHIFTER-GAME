class_name BodyPartRegistry
extends RefCounted

## Every body part in the game. To add one: describe it here, add its sheets in
## tools/art/body_parts.py and unlock it with GameState.unlock_body_part(id).

const SLOTS: Array[String] = ["head", "arms", "back", "legs"]
const SLOT_NAMES := {"head": "Head", "arms": "Arms", "back": "Shoulders", "legs": "Legs"}
## The hero owns and wears these from the very beginning
const STARTING: Array[String] = ["tiger_claws", "eagle_wings"]

static var _parts: Dictionary = {}

static func all() -> Dictionary:
	if _parts.is_empty():
		var claws := BodyPart.new()
		claws.id = "tiger_claws"
		claws.slot = "arms"
		claws.display_name = "Tiger Claws"
		claws.description = "Your hands turn into tiger paws for a strike: right, then left. Heavy attack: both at once. No stamina cost."
		claws.color = Color(1.0, 0.66, 0.25)
		claws.layers = ["back", "front"]
		claws.light = {"name": "Claw Swipe", "dmg": 1, "reach": 28.0, "cd": 0.17, "fx": "claws",
			"col": Color(1.0, 0.8, 0.45), "sfx": "tiger_cut", "anims": ["claw_r", "claw_l"]}
		claws.heavy = {"name": "Claw Rake", "dmg": 2, "reach": 36.0, "h": 1.0, "cd": 0.46, "windup": 0.09,
			"fx": "claws", "lunge": 170.0, "col": Color(1.0, 0.72, 0.3), "anim": "claw_heavy"}
		_add(claws)

		var wings := BodyPart.new()
		wings.id = "eagle_wings"
		wings.slot = "back"
		wings.display_name = "Eagle Wings"
		wings.description = "Press and hold jump in the air: wings open and you glide. Uses stamina. This is not flight: only the full Bird can climb."
		wings.color = Color(0.85, 0.68, 0.42)
		wings.layers = ["back"]
		wings.can_glide = true
		_add(wings)
	return _parts

static func _add(p: BodyPart) -> void:
	_parts[p.id] = p

static func get_part(id: String) -> BodyPart:
	return all().get(id)

static func for_slot(slot: String) -> Array:
	return all().values().filter(func(p): return p.slot == slot)

static func default_equipped() -> Dictionary:
	var out := {}
	for id in STARTING:
		out[get_part(id).slot] = id
	return out
