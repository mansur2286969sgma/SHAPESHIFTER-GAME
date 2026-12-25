class_name DragonTale
extends Node

## The big story after the hunt, one thing after another:
##   blue 0-4   the blue dragon under the sea and the second shard
## (the night of fire and the lair come next)
## GameState.world.friends.blue, see SeaCave.data()

const CRACK := Vector2(15560, 580)

var level: WorldLevel
var _busy := false

static func make(lv: WorldLevel) -> DragonTale:
	var t := DragonTale.new()
	t.level = lv
	return t

static func blue() -> int:
	return int(SeaCave.data()["step"])

func _ready() -> void:
	var s := CampProps.picture("sea_crack", CRACK + Vector2(0, -18), -2)
	level.add_child(s)
	if Settings.lighting:
		Lighting.add_light(s, Color(0.5, 0.85, 1.0), 0.9, 0.9)
	level.add_child(WorldSpot.make(CRACK, "[E] swim into the crack", _dive, func(): return blue() >= 1 and not _busy, 60.0))

func errand() -> String:
	match blue():
		0: return "The wizard feels the second shard" if WolfHunt.step_of() >= 4 else ""
		1: return "The second shard: a crack at the bottom of the sea"
		2: return "Break the thorns in the cave under the sea"
		3: return "Bring the second shard to the wizard"
	return ""

func map_spot() -> Vector2:
	match blue():
		0: return Vector2(5412, 160) if WolfHunt.step_of() >= 4 else Vector2.ZERO
		1, 2: return Vector2(15480, 340)
		3: return Vector2(5412, 160)
	return Vector2.ZERO

func _set_blue(n: int) -> void:
	SeaCave.data()["step"] = n
	GameState.save_progress()
	level._site_changed()

func _dive() -> void:
	_busy = true
	if blue() == 1:
		SeaCave.data()["step"] = 2
	GameState.save_progress()
	level.go_to_stage("demo_cave")

## True = the wizard spoke about the shards
func wizard_talk() -> bool:
	match blue():
		0:
			if WolfHunt.step_of() < 4:
				return false
			await DialogueBox.say(level, [
				["wizard_free", "Wizard", "Look at the tree. All its leaves are turned to one side. To the sea."],
				["wizard_free", "Wizard", "I feel the second shard. It's cold and it's... breathing. At the very bottom, where the old wreck lies."],
				["hero", "Hero", "I found a blue scale there."],
				["wizard_free", "Wizard", "Blue? I remember something blue. In glass. Lots of glass. I didn't like looking at it."],
			])
			_set_blue(1)
			return true
		3:
			await _second_shard()
			return true
	return false

func _second_shard() -> void:
	_busy = true
	await DialogueBox.say(level, [["hero", "Hero", "The second one. A dragon kept it. A blue one."], ["wizard_free", "Wizard", "So he's alive. Good. Give it here, quickly, before I change my mind."]])
	PlayerInput.locked = true
	var w: AnimatedSprite2D = level._people["wizard_free"]
	for i in 3:
		ParticleBurst.spawn_at(level, w.position, 20, Color("6ac8ff"), Color("ffd8a0"), 20.0, 120.0 + i * 40.0, 0.9, 3, -40.0)
		level.player.trigger_screen_shake(2.0 + i * 1.5, 0.25)
		AudioManager.play_sfx("refund")
		await level._wait(0.5)
	await DialogueBox.say(level, [
		["wizard_free", "Wizard", "I was his pupil. I carried the glass. I thought we were making a medicine."],
		["wizard_free", "Wizard", "When I understood what was in the glass, I said I was leaving. Then he put the pendant on me. He cried when he did it."],
		["hero", "Hero", "He cried and still did it."],
		["wizard_free", "Wizard", "Yes. That's the worst thing about him. He isn't a monster. He's a man who won't stop."],
		["wizard_free", "Wizard", "And the pendant isn't only a collar, boy. It's a key. Whoever serves him must be able to come home."],
		["hero", "Hero", "And the third one?"],
		["wizard_free", "Wizard", "The third one is hot. It's coming here by itself."],
	])
	_set_blue(4)
	level.hunt._plant()
	ParticleBurst.spawn_at(level, Vector2(WolfHunt.TREE_X, 260), 40, Color("6cd096"), Color("9fe0ff"), 30.0, 170.0, 1.3, 3, -20.0)
	AudioManager.play_sfx("achievement")
	level.player._show_feedback(tr("The tree has grown: three new leaves"), Color(0.7, 1.0, 0.8))
	PlayerInput.locked = false
	_busy = false
	level._site_changed()
