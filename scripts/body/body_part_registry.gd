class_name BodyPartRegistry
extends RefCounted

## Every body part in the game. To add one: describe it here, add its sheets in
## tools/art/body_parts.py and unlock it with GameState.unlock_body_part(id).

const SLOTS: Array[String] = ["head", "arms", "back", "shell", "legs"]
const SLOT_NAMES := {"head": "Head", "arms": "Arms", "back": "Shoulders", "shell": "Defence", "legs": "Legs"}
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

		var jaws := BodyPart.new()
		jaws.id = "croc_jaws"
		jaws.slot = "head"
		jaws.display_name = "Crocodile Jaws"
		jaws.description = "Empty hands: two light attacks, then a heavy one. The bite holds an enemy for a second. You hang on to a boss: when it grabs you, press the shown key!"
		jaws.color = Color(0.5, 0.72, 0.34)
		jaws.can_bite = true
		_add(jaws)

		var shell := BodyPart.new()
		shell.id = "turtle_shell"
		shell.slot = "shell"
		shell.display_name = "Turtle Shell"
		shell.description = "Block: turn your back and hide behind the shell, blocks cost far less stamina, but you can't walk. In the air, down + attack: crash down on the shell."
		shell.color = Color(0.55, 0.68, 0.34)
		shell.is_shell = true
		_add(shell)
	return _parts

static func _add(p: BodyPart) -> void:
	_parts[p.id] = p

static func get_part(id: String) -> BodyPart:
	return hare() if id == "hare_legs" else all().get(id)

static var _hare: BodyPart

## The legs of the girl from the presentation. Not in all(): the hero never gets them.
static func hare() -> BodyPart:
	if _hare == null:
		_hare = BodyPart.new()
		_hare.id = "hare_legs"
		_hare.slot = "legs"
		_hare.display_name = "Hare Legs"
		_hare.color = Color(0.9, 0.85, 0.75)
	return _hare

static func for_slot(slot: String) -> Array:
	return all().values().filter(func(p): return p.slot == slot)

static func default_equipped() -> Dictionary:
	var out := {}
	for id in STARTING:
		out[get_part(id).slot] = id
	return out
