class_name UpgradeCatalog
extends Resource

## Central skill tree catalog (5 skills per animal, 40 total).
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

## Skill tree: every animal has two branches (Fighting / Tricks) of two skills each,
## and a capstone that needs the top of both branches.
## [id, form, title, description, cost, branch, tier, requires]
const TREE := [
	["human_brawler", "human", "Brawler", "Light hits [J] deal 35% more damage.", 1, 0, 0, []],
	["human_haymaker", "human", "Haymaker", "Heavy swing [L] +50% damage and launches enemies.", 2, 0, 1, ["human_brawler"]],
	["human_throw", "human", "Throw Item", "Throw the held Stick or Stone with [K].", 1, 1, 0, []],
	["human_sharp_eye", "human", "Sharp Eye", "Nearby secret walls & collectibles shimmer.", 2, 1, 1, ["human_throw"]],
	["human_hookmaster", "human", "Hookmaster", "Grapple reaches 60% further and gives back your air moves.", 3, 2, 2, ["human_haymaker", "human_sharp_eye"]],

	["bear_heavy_smash", "bear", "Heavy Smash", "Smash +2 damage, breaks Reinforced Walls.", 2, 0, 0, []],
	["bear_earthquake", "bear", "Earthquake", "Earth Pound [L] reaches 60% further on both sides.", 2, 0, 1, ["bear_heavy_smash"]],
	["bear_strong_push", "bear", "Strong Push", "Push faster; moves Extra-Heavy crates.", 2, 1, 0, []],
	["bear_thick_hide", "bear", "Thick Hide", "The Bear takes 40% less damage.", 2, 1, 1, ["bear_strong_push"]],
	["bear_rage", "bear", "Rage", "At a third of your health or less the Bear hits twice as hard.", 3, 2, 2, ["bear_earthquake", "bear_thick_hide"]],

	["fox_dash_strike", "fox", "Dash Strike", "Dash [K] damages enemies it passes through.", 1, 0, 0, []],
	["fox_twin_tails", "fox", "Twin Tails", "Tail Spin [L] hits a second time.", 2, 0, 1, ["fox_dash_strike"]],
	["fox_double_dash", "fox", "Double Dash", "Dash [K] twice in the air.", 2, 1, 0, []],
	["fox_light_paws", "fox", "Light Paws", "Dash comes back 40% faster.", 2, 1, 1, ["fox_double_dash"]],
	["fox_phantom", "fox", "Phantom", "Dashing through an enemy readies a boosted SWITCH STRIKE.", 3, 2, 2, ["fox_twin_tails", "fox_light_paws"]],

	["bird_dive_break", "bird", "Dive Break", "Dive [L] impact shatters breakable walls.", 2, 0, 0, []],
	["bird_talons", "bird", "Talons", "Dive [L] deals +2 damage.", 2, 0, 1, ["bird_dive_break"]],
	["bird_soft_landing", "bird", "Soft Landing", "A Dive [L] that hits an enemy costs no HP.", 1, 1, 0, []],
	["bird_tailwind", "bird", "Tailwind", "Flying tires your wings 35% less.", 2, 1, 1, ["bird_soft_landing"]],
	["bird_falcon", "bird", "Falcon", "A dive hit bounces you up, ready to dive again.", 3, 2, 2, ["bird_talons", "bird_tailwind"]],

	["fish_strong_fins", "fish", "Strong Fins", "Swim 25% faster.", 1, 0, 0, []],
	["fish_leap", "fish", "Leap", "Jump out of the water 35% higher.", 2, 0, 1, ["fish_strong_fins"]],
	["fish_turbo_swim", "fish", "Turbo Swim", "Fast ramming burst [K] underwater.", 1, 1, 0, []],
	["fish_grate_breaker", "fish", "Grate Breaker", "Turbo Swim smashes breakable walls & grates.", 2, 1, 1, ["fish_turbo_swim"]],
	["fish_tidal_ram", "fish", "Tidal Ram", "Turbo Swim hits much harder and sweeps enemies away.", 3, 2, 2, ["fish_leap", "fish_grate_breaker"]],

	["squirrel_double_jump", "squirrel", "Double Jump", "Jump once more in the air.", 2, 0, 0, []],
	["squirrel_acorns", "squirrel", "Acorn Toss", "Spin Kick [L] also throws an acorn.", 2, 0, 1, ["squirrel_double_jump"]],
	["squirrel_long_glide", "squirrel", "Long Glide", "Glide slower and further.", 2, 1, 0, []],
	["squirrel_cling", "squirrel", "Cling", "Slide down walls slowly and wall-jump higher.", 2, 1, 1, ["squirrel_long_glide"]],
	["squirrel_sky_dancer", "squirrel", "Sky Dancer", "Every hit in the air gives back your air moves.", 3, 2, 2, ["squirrel_acorns", "squirrel_cling"]],

	["tiger_strong_claws", "tiger", "Strong Claws", "Claws [J] +1 damage, cut metal Chains.", 3, 0, 0, []],
	["tiger_frenzy", "tiger", "Frenzy", "Pounce [L] recovers 25% faster.", 2, 0, 1, ["tiger_strong_claws"]],
	["tiger_wall_run", "tiger", "Wall Run", "Climb 60% faster, stronger wall-jumps.", 2, 1, 0, []],
	["tiger_triple_jump", "tiger", "Triple Jump", "One more jump in the air.", 2, 1, 1, ["tiger_wall_run"]],
	["tiger_apex", "tiger", "Apex Predator", "Hits in the air deal 50% more damage.", 3, 2, 2, ["tiger_frenzy", "tiger_triple_jump"]],

	["mole_rock_claws", "mole", "Rock Claws", "Dig [J] also breaks cracked walls.", 2, 0, 0, []],
	["mole_tremor", "mole", "Tremor", "Drill Uppercut [L] bursts a rock spike out of the ground ahead.", 2, 0, 1, ["mole_rock_claws"]],
	["mole_fast_dig", "mole", "Fast Dig", "Dig through dirt three times faster.", 1, 1, 0, []],
	["mole_tunnel_sense", "mole", "Tunnel Sense", "Nearby secret walls & collectibles shimmer.", 2, 1, 1, ["mole_fast_dig"]],
	["mole_earthshaker", "mole", "Earthshaker", "All Mole hits deal 30% more and knock enemies further.", 3, 2, 2, ["mole_tremor", "mole_tunnel_sense"]],
]

func get_all_upgrades() -> Array:
	var out: Array = []
	for t in TREE:
		var u = _make(t[0], t[1], t[2], t[3], _cost_for(t[0], t[4]), t[0].split("_", true, 1)[1])
		u.branch = t[5]
		u.tier = t[6]
		u.requires = t[7]
		out.append(u)
	return out

## The old exported cost knobs still win for the original upgrades
func _cost_for(uid: String, fallback: int) -> int:
	var key := uid + "_cost"
	if key in self:
		return int(get(key))
	return fallback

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
