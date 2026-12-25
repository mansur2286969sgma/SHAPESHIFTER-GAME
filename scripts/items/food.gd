class_name Food
extends RefCounted

## Things to eat. There is no inventory yet, so food takes one of the slots 1-3 like a weapon;
## its key eats it. {"id": "meat", "left": 1, "max": 1}

const ALL := {
	"meat": {"name": "Boar Meat", "heal": 0.4, "color": Color(1.0, 0.6, 0.45)},
}

static func is_food(item: Dictionary) -> bool:
	return ALL.has(str(item.get("id", "")))

static func make(id: String) -> Dictionary:
	return {"id": id, "left": 1, "max": 1}

## Returns false when there is nothing to heal
static func eat(p: Player, id: String) -> bool:
	if p.hp_frac >= 0.999:
		p._show_feedback(TranslationServer.translate("You are not hungry"), Color(0.8, 0.8, 0.75))
		return false
	p.heal_fraction(ALL[id]["heal"])
	p._show_feedback(TranslationServer.translate("Tasty!"), Color(0.6, 1.0, 0.6))
	AudioManager.play_sfx("berry")
	return true
