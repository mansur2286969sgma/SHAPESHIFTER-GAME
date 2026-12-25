class_name FormRegistry
extends RefCounted

## Central registry for all player forms.
## Forms are keyed by form_id; quick-slots (1-4) map to any unlocked form_id.

const HumanFormClass = preload("res://scripts/forms/human_form.gd")
const BearFormClass = preload("res://scripts/forms/bear_form.gd")
const FoxFormClass = preload("res://scripts/forms/fox_form.gd")
const BirdFormClass = preload("res://scripts/forms/bird_form.gd")
const FishFormClass = preload("res://scripts/forms/fish_form.gd")
const TigerFormClass = preload("res://scripts/forms/tiger_form.gd")
const MoleFormClass = preload("res://scripts/forms/mole_form.gd")
const SquirrelFormClass = preload("res://scripts/forms/squirrel_form.gd")

const FORM_ORDER: Array[String] = ["human", "bear", "fox", "bird", "fish", "tiger", "mole", "squirrel"]

static func create_all_forms() -> Dictionary:
	return {
		"human": HumanFormClass.new(),
		"bear": BearFormClass.new(),
		"fox": FoxFormClass.new(),
		"bird": BirdFormClass.new(),
		"fish": FishFormClass.new(),
		"tiger": TigerFormClass.new(),
		"mole": MoleFormClass.new(),
		"squirrel": SquirrelFormClass.new(),
		"dragon": DragonForm.new(),      # the end of the story; not on the old wheel
	}
