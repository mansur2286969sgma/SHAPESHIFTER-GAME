class_name WeaponRegistry
extends RefCounted

## Every weapon of the game as plain data. To add one: describe it here and draw it in
## tools/art/weapons.py. A move is one swing:
##   anim    hero animation (the weapon has a sheet with the same name)
##   dmg, reach, h (part of the hero's height), cd (until the next swing), windup, time (whole animation)
##   fx, lunge, both_sides, launch, stun (seconds, breaks through heavy armour when above 0.5)

## Hits until it breaks: found whole (chests) and dropped by an enemy
const WHOLE := 40
const WORN := Vector2i(8, 10)

const ALL := {
	# only one in the world (see Blacksmith); it never wears out
	"excalibur": {
		"name": "Excalibur", "about": "Never breaks. Somebody misses it.", "color": Color(1.0, 0.9, 0.6), "eternal": true,
		"light": [
			{"anim": "sw_1", "dmg": 4, "reach": 46.0, "h": 0.95, "cd": 0.27, "windup": 0.06, "time": 0.25, "fx": "arc", "lunge": 105.0},
			{"anim": "sw_2", "dmg": 4, "reach": 46.0, "h": 1.0, "cd": 0.27, "windup": 0.06, "time": 0.25, "fx": "upper", "lunge": 105.0},
			{"anim": "sw_3", "dmg": 5, "reach": 56.0, "h": 0.55, "cd": 0.36, "windup": 0.07, "time": 0.28, "fx": "thrust", "lunge": 210.0},
		],
		"heavy": {"name": "Verdict", "anim": "gs_heavy", "dmg": 8, "reach": 56.0, "h": 1.15, "cd": 0.75, "windup": 0.24, "time": 0.6, "fx": "heavy", "lunge": 190.0, "stun": 0.5, "shake": 6.0},
	},
	"short_sword": {
		"name": "Light Sword", "about": "Fast. The third strike is a thrust.", "color": Color(0.85, 0.92, 1.0),
		"light": [
			{"anim": "sw_1", "dmg": 2, "reach": 34.0, "h": 0.85, "cd": 0.22, "windup": 0.05, "time": 0.22, "fx": "arc", "lunge": 95.0},
			{"anim": "sw_2", "dmg": 2, "reach": 34.0, "h": 0.95, "cd": 0.22, "windup": 0.05, "time": 0.22, "fx": "upper", "lunge": 95.0},
			{"anim": "sw_3", "dmg": 2, "reach": 44.0, "h": 0.5, "cd": 0.3, "windup": 0.06, "time": 0.26, "fx": "thrust", "lunge": 190.0},
		],
		"heavy": {"name": "Lunge", "anim": "sw_3", "dmg": 4, "reach": 48.0, "h": 0.5, "cd": 0.5, "windup": 0.12, "time": 0.34, "fx": "thrust", "lunge": 340.0},
	},
	"greatsword": {
		"name": "Greatsword", "about": "Slow, long and very strong.", "color": Color(0.8, 0.7, 1.0),
		"light": [
			{"anim": "gs_1", "dmg": 5, "reach": 56.0, "h": 1.15, "cd": 0.58, "windup": 0.2, "time": 0.5, "fx": "heavy", "lunge": 130.0, "stun": 0.35},
			{"anim": "gs_2", "dmg": 5, "reach": 56.0, "h": 1.2, "cd": 0.58, "windup": 0.18, "time": 0.5, "fx": "upper", "lunge": 130.0, "stun": 0.35},
		],
		"heavy": {"name": "Cleaver", "anim": "gs_heavy", "dmg": 9, "reach": 60.0, "h": 1.2, "cd": 0.95, "windup": 0.34, "time": 0.72, "fx": "heavy", "lunge": 170.0, "stun": 0.6, "shake": 7.0},
	},
	"mace": {
		"name": "Mace", "about": "Stuns. Even the big ones feel it.", "color": Color(1.0, 0.85, 0.6),
		"light": [
			{"anim": "sw_1", "dmg": 3, "reach": 34.0, "h": 0.9, "cd": 0.4, "windup": 0.1, "time": 0.32, "fx": "arc", "lunge": 90.0, "stun": 0.6},
			{"anim": "sw_2", "dmg": 3, "reach": 34.0, "h": 0.95, "cd": 0.4, "windup": 0.1, "time": 0.32, "fx": "upper", "lunge": 90.0, "stun": 0.6},
		],
		"heavy": {"name": "Skull Breaker", "anim": "gs_heavy", "dmg": 5, "reach": 46.0, "h": 0.8, "cd": 0.8, "windup": 0.3, "time": 0.62, "fx": "ground", "both_sides": true, "lunge": 0.0, "stun": 1.3, "shake": 8.0},
	},
	"axe": {
		"name": "Axe", "about": "Wide swings. The heavy one hits all around.", "color": Color(1.0, 0.75, 0.55),
		"light": [
			{"anim": "gs_1", "dmg": 4, "reach": 46.0, "h": 1.1, "cd": 0.44, "windup": 0.14, "time": 0.4, "fx": "heavy", "lunge": 120.0},
			{"anim": "gs_2", "dmg": 4, "reach": 46.0, "h": 1.15, "cd": 0.44, "windup": 0.13, "time": 0.4, "fx": "upper", "lunge": 120.0, "launch": true},
		],
		"heavy": {"name": "Whirl", "anim": "spin", "dmg": 5, "reach": 44.0, "h": 0.9, "cd": 0.8, "windup": 0.1, "time": 0.46, "fx": "spin", "both_sides": true, "lunge": 0.0, "active": 0.3},
	},
}

static func get_data(id: String) -> Dictionary:
	return ALL.get(id, {})

static func make(id: String, whole: bool) -> Dictionary:
	var left := WHOLE if whole else randi_range(WORN.x, WORN.y)
	return {"id": id, "left": left, "max": WHOLE}

static func icon(id: String) -> Texture2D:
	return preload("res://scripts/core/sprite_loader.gd").load_texture_safe("res://assets/sprites/weapons/%s/icon.png" % id)
