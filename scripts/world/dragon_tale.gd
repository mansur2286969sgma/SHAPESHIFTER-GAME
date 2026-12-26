class_name DragonTale
extends Node

## The big story after the hunt, one thing after another:
##   blue 0-4   the blue dragon under the sea and the second shard
##   raid 0-4   the night of fire and the third shard, see NightRaid
## GameState.world.friends.blue, see SeaCave.data()

const CRACK := Vector2(15560, 580)

var level: WorldLevel
var _busy := false
var raid: NightRaid

static func make(lv: WorldLevel) -> DragonTale:
	var t := DragonTale.new()
	t.level = lv
	return t

static func night() -> int:
	return int(NightRaid.data()["step"])

static func blue() -> int:
	return int(SeaCave.data()["step"])

## The way to the lair, until the story is over
func door_open() -> bool:
	return night() >= 4 and int(DragonLair.data()["step"]) < 4 and has_eagle()

## Both beasts stand by the hero in the lair, so the Eagle has to be found first
func has_eagle() -> bool:
	return GameState.is_form_unlocked("bird")

func go_in() -> void:
	if _busy:
		return
	_busy = true
	level.player.velocity = Vector2.ZERO
	if int(DragonLair.data()["step"]) == 0:
		await DialogueBox.say(level, [
			["trainer", "Old Warrior", "Bring her back."],
			["daughter", "Warrior's Daughter", "Father, it's me who's bringing him back."],
			["wizard_free", "Wizard", "I'll hold the door. As long as I can. And then a little longer."],
			["guide", "Guide", "Cools, warms, binds, boy. And eat something first!"],
		])
	GameState.save_progress()
	level.go_to_stage("demo_dragon" if int(DragonLair.data()["step"]) == 3 else "demo_lair")

func _ready() -> void:
	raid = NightRaid.new()
	raid.level = level
	add_child(raid)
	if night() == 2:      # the game was closed in the middle of the night
		NightRaid.data()["step"] = 1
	if door_open():
		_show_door()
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
	match night():
		0, 1: return "The third shard is coming by itself: talk to the old warrior" if Blacksmith.step_of() >= 7 else "Before the third shard: get the sword from the stone"
		2: return "Hold the village"
		3: return "Bring the third shard to the wizard"
		4:
			if int(DragonLair.data()["step"]) < 4 and not has_eagle():
				return "Before the door in the tree: find your Eagle (the birdman)"
			return "The door in the tree is open: when you are ready" if door_open() else ""
	return ""

func map_spot() -> Vector2:
	match blue():
		0: return Vector2(5412, 160) if WolfHunt.step_of() >= 4 else Vector2.ZERO
		1, 2: return Vector2(15480, 340)
		3: return Vector2(5412, 160)
	match night():
		0, 1: return Vector2(6120, 160)
		3: return Vector2(5412, 160)
		4: return Vector2(WolfHunt.TREE_X, 130) if door_open() else Vector2.ZERO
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
## One talk with each of them after the end of the story
func _after(who: String, lines: Array) -> bool:
	var d := DragonLair.data()
	if int(d["step"]) < 4 or d.get("told_" + who, false):
		return false
	d["told_" + who] = true
	await DialogueBox.say(level, lines)
	GameState.save_progress()
	return true

func wizard_talk() -> bool:
	if await _after("wizard", [
		["wizard_free", "Wizard", "The door closed by itself. So everyone who went in has come out."],
		["hero", "Hero", "Not everyone. The necromancer ran away."],
		["wizard_free", "Wizard", "I know. The tree felt it. He's walking north. Very slowly, and all alone."],
		["wizard_free", "Wizard", "Rest, boy. A man who has nobody left has plenty of time. Luckily, so do we."],
	]):
		return true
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
	if blue() >= 4 and night() == 3:
		await _third_shard()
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

func _show_door() -> void:
	var d := CampProps.picture("tree_door", Vector2(WolfHunt.TREE_X, 253.0), -2)
	level.add_child(d)
	if Settings.lighting:
		Lighting.add_light(d, Color(0.6, 1.0, 0.8), 0.9, 1.1)

# ------------------------------------------------------------------ the night of fire

## The old warrior prepares the village. True = he spoke about it
func trainer_talk() -> bool:
	var spared: bool = DragonLair.data().get("end", "") == "spare"
	if await _after("trainer", [
		["trainer", "Old Warrior", "She told me everything. Three times. In the third one the dragon was already as big as the sky."],
		["trainer", "Old Warrior", "She let him go. I wouldn't have been able to. That means I raised her better than myself." if spared else "She hasn't put the sword down since then. She sits and looks at it. I sat like that too, once."],
		["daughter", "Warrior's Daughter", "Father, I can hear you."],
		["trainer", "Old Warrior", "That's why I'm saying it so loudly."],
	]):
		return true
	if blue() < 4 or night() > 1 or Blacksmith.step_of() < 7:
		return false
	if night() == 0:
		await DialogueBox.say(level, [
			["hero", "Hero", "The red dragon is looking for his gold. And he knows where it is."],
			["trainer", "Old Warrior", "I know. This morning I counted the birds over the road. There are none."],
			["trainer", "Old Warrior", "Dragons don't go first. First come those who are cheaper. With torches."],
			["daughter", "Warrior's Daughter", "We could leave."],
			["trainer", "Old Warrior", "We could. But who'd build it for the third time?"],
		])
		NightRaid.data()["step"] = 1
		GameState.save_progress()
	var a: int = await ChoiceBox.ask(level, "They'll come tonight. Are you ready?", ["Ready. Let them come", "Not yet, I'll prepare"])
	PlayerInput.locked = false
	if a == 0:
		raid.start()
	return true

func _third_shard() -> void:
	_busy = true
	var burnt := int(NightRaid.data().get("burnt", 0))
	await DialogueBox.say(level, [
		["wizard_free", "Wizard", "Everyone's alive. I counted three times." if burnt == 0 else "The roof is burnt. But everyone's alive. I counted three times."],
		["hero", "Hero", "I saw him. The one with the shaking hands."],
		["wizard_free", "Wizard", "And I hid behind a barrel of cabbage and listened to his voice. I thought I'd forgotten it. Give me the third one."],
	])
	PlayerInput.locked = true
	var w: AnimatedSprite2D = level._people["wizard_free"]
	for i in 4:
		ParticleBurst.spawn_at(level, w.position, 24, Color("ff9a3c"), Color("9fe0ff"), 20.0, 130.0 + i * 40.0, 0.9, 3, -40.0)
		level.player.trigger_screen_shake(2.0 + i * 1.5, 0.25)
		AudioManager.play_sfx("refund")
		await level._wait(0.45)
	await DialogueBox.say(level, [
		["wizard_free", "Wizard", "That's all. All of me is here. It's... crowded."],
		["wizard_free", "Wizard", "The red one was alone for two hundred years. Then a boy wandered into his cave. And wasn't afraid."],
		["hero", "Hero", "And they became friends."],
		["wizard_free", "Wizard", "Truly friends. That's why it will be hard to stop them. He isn't doing it for power. He's afraid that his friend will be alone again."],
		["daughter", "Warrior's Daughter", "And for that he drains others. My father is old too. I don't drain anyone for him."],
		["wizard_free", "Wizard", "Three shards. The door will open. I'll keep it open from this side. When you're ready, come to the tree."],
	])
	NightRaid.data()["step"] = 4
	GameState.save_progress()
	level.hunt._plant()
	if door_open():
		_show_door()
	ParticleBurst.spawn_at(level, Vector2(WolfHunt.TREE_X, 230), 60, Color("6cd096"), Color("ffd873"), 30.0, 200.0, 1.5, 3, -20.0)
	AudioManager.play_sfx("achievement")
	level.player._show_feedback(tr("The tree has grown: three new leaves"), Color(0.7, 1.0, 0.8))
	PlayerInput.locked = false
	_busy = false
	level._site_changed()
