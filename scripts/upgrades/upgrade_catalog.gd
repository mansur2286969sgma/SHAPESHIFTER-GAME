class_name UpgradeCatalog
extends Resource

## Central upgrade catalog (2 upgrades per form, 14 total).
## Edit costs, names, or order here without touching gameplay logic.

const UpgradeDataClass = preload("res://scripts/upgrades/upgrade_data.gd")

@export var human_throw_cost: int = 1
@export var human_sharp_eye_cost: int = 2
@export var bear_heavy_smash_cost: int = 2
@export var bear_strong_push_cost: int = 2
@export var fox_double_dash_cost: int = 2
@export var fox_dash_strike_cost: int = 1
@export var bird_soft_landing_cost: int = 1
@export var bird_dive_break_cost: int = 2
@export var fish_turbo_swim_cost: int = 1
@export var fish_grate_breaker_cost: int = 2
@export var tiger_strong_claws_cost: int = 3
@export var tiger_wall_run_cost: int = 2
@export var mole_fast_dig_cost: int = 1
@export var mole_rock_claws_cost: int = 2

func get_all_upgrades() -> Array:
	return [
		_make("human_throw", "human", "Throw Item", "Throw the held Stick or Stone with [K].", human_throw_cost, "throw"),
		_make("human_sharp_eye", "human", "Sharp Eye", "Nearby secret walls & collectibles shimmer.", human_sharp_eye_cost, "sharp_eye"),
		_make("bear_heavy_smash", "bear", "Heavy Smash", "Smash [J] +2 damage, breaks Reinforced Walls.", bear_heavy_smash_cost, "heavy_smash"),
		_make("bear_strong_push", "bear", "Strong Push", "Push faster; moves Extra-Heavy crates.", bear_strong_push_cost, "strong_push"),
		_make("fox_double_dash", "fox", "Double Dash", "Dash [K] twice in the air.", fox_double_dash_cost, "double_dash"),
		_make("fox_dash_strike", "fox", "Dash Strike", "Dash [K] damages enemies it passes through.", fox_dash_strike_cost, "dash_strike"),
		_make("bird_soft_landing", "bird", "Soft Landing", "A Dive [L] that hits an enemy costs no HP.", bird_soft_landing_cost, "soft_landing"),
		_make("bird_dive_break", "bird", "Dive Break", "Dive [L] impact shatters breakable walls.", bird_dive_break_cost, "dive_break"),
		_make("fish_turbo_swim", "fish", "Turbo Swim", "Fast ramming burst [K] underwater.", fish_turbo_swim_cost, "turbo_swim"),
		_make("fish_grate_breaker", "fish", "Grate Breaker", "Turbo Swim smashes breakable walls & grates.", fish_grate_breaker_cost, "grate_breaker"),
		_make("squirrel_long_glide", "squirrel", "Long Glide", "Glide slower and further.", 2, "long_glide"),
		_make("squirrel_double_jump", "squirrel", "Double Jump", "Jump once more in the air.", 2, "double_jump"),
		_make("tiger_strong_claws", "tiger", "Strong Claws", "Claws [J] +1 damage, cut metal Chains.", tiger_strong_claws_cost, "strong_claws"),
		_make("tiger_wall_run", "tiger", "Wall Run", "Climb 60% faster, stronger wall-jumps.", tiger_wall_run_cost, "wall_run"),
		_make("mole_fast_dig", "mole", "Fast Dig", "Dig through dirt three times faster.", mole_fast_dig_cost, "fast_dig"),
		_make("mole_rock_claws", "mole", "Rock Claws", "Dig [J] also breaks cracked walls.", mole_rock_claws_cost, "rock_claws"),
	]

func get_upgrade_by_id(uid: String) -> Resource:
	for u in get_all_upgrades():
		if u.id == uid:
			return u
	return null

func _make(uid: String, fid: String, t: String, desc: String, c: int, flag: String) -> Resource:
	var u = UpgradeDataClass.new()
	u.id = uid
	u.form_id = fid
	u.title = t
	u.description = desc
	u.cost = c
	u.ability_flag = flag
	return u
