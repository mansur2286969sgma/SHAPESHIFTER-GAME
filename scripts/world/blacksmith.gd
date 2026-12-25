class_name Blacksmith
extends Node

## The sword in the stone and the blacksmith. One story:
##   0 nothing yet · 1 the old warrior told about the sword in the mountain
##   2 the bear broke the hilt off, the blade is still in the stone
##   3 there is a blacksmith in the bandit camp: he lives well there, only he can't leave
##   4 he agreed (or shouted): at night he sits in the cage, the overseer has the key
##   5 he is free, his forge stands in the village
##   6 the new hilt is ready
##   7 the hero has the sword. Its gold belongs to somebody
## GameState.world.friends.smith = {step, day, wall, heard, trust, omen, scale, blue}
## GameState.world.friends.rack  = spare weapons kept at the forge

const STONE := Vector2(330, 300)          # in the hidden hall of the mountain
const WALL_X := 608.0
const CAMP := 10000.0
const CAGE := 9905.0
const HOME := 6290.0
const RACK_X := 6230.0
const RACK_SIZE := 4
const SCALE_AT := Vector2(14985, 350)
const MEND := 3                           # stone
const FORGE := [6, 4]                     # stone, wood
const SELLS := ["short_sword", "axe", "mace", "greatsword"]

var level: WorldLevel
var man: AnimatedSprite2D
var talk: StoryTalk
var overseer: Foe
var has_key := false
var _stone: Sprite2D
var _cage: Sprite2D
var _wall: BreakableWall
var _busy := false
var _along := false                       # he came to the mountain with the hero
var _night := false                       # the scene with the cage is set up
var _wave: Array = []
var _open := false
var _pulled := false
var _spark := 0.0
var _said := 0

static func make(lv: WorldLevel) -> Blacksmith:
	var b := Blacksmith.new()
	b.level = lv
	return b

static func data() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("smith") is Dictionary:
		f["smith"] = {"step": 0, "day": 0}
	return f["smith"]

static func step_of() -> int:
	return int(data().get("step", 0))

static func rack() -> Array:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("rack") is Array:
		f["rack"] = []
	return f["rack"]

static func flag(k: String) -> bool:
	return bool(data().get(k, false))

func _set_step(n: int) -> void:
	data()["step"] = n
	data()["day"] = int(GameState.world["day"])
	GameState.save_progress()
	if n == 5 or n == 7:
		BearFriend.show_rank(level, "Blacksmith", 2 if n == 5 else 3)
	level._site_changed()

# ------------------------------------------------------------------ the places

func _ready() -> void:
	# the hidden hall
	var ray := CampProps.picture("light_beam", STONE + Vector2(0, -61), -3)
	level.add_child(ray)
	_stone = CampProps.picture("sword_stone_0", STONE + Vector2(0, -41), -2)
	level.add_child(_stone)
	if Settings.lighting:
		Lighting.add_light(_stone, Color(1.0, 0.92, 0.65), 0.7, 1.1)
	for x in [430.0, 540.0]:
		level._prop("standing_stone_%d" % (int(x) % 3), x, 300.0)
	level.add_child(WorldSpot.make(STONE, "[E] take hold of the sword", _pull, func(): return not _busy and (step_of() < 2 or step_of() == 6 or _sword_waits()), 70.0))
	if not flag("wall"):
		_wall = preload("res://scenes/objects/breakable_wall.tscn").instantiate()
		_wall.wall_size = Vector2(24, 120)
		_wall.tint = Color(0.78, 0.74, 0.92)
		_wall.position = Vector2(WALL_X, 240)
		level.add_child(_wall)
	# the bandit camp
	level._prop("forge_camp", CAMP, 300.0).z_index = -6
	_cage = level._prop("cage_open", CAGE, 300.0)
	_cage.z_index = -4
	level.add_child(WorldSpot.make(Vector2(10068, 300), "[E] listen", _listen, func(): return step_of() == 3 and not flag("heard") and not _busy and not _is_night() and _hidden(), 90.0))
	# the village
	if step_of() >= 5:
		_build_forge()
	level.add_child(WorldSpot.make(Vector2(RACK_X, 300), "[E] weapon rack", _use_rack, func(): return step_of() >= 5 and not _busy, 34.0))
	man = level._person("smith", CAMP + 12.0, 300.0, "work")
	talk = StoryTalk.make(level, man, [[["smith", "Blacksmith", "Hot iron doesn't like talk."]]])
	talk.special = _ask
	level.add_child(talk)
	if not flag("scale"):
		_put_scale()
	place()
	_look()

func _build_forge() -> void:
	var f := level._prop("forge", HOME, 300.0)
	f.z_index = -6
	if Settings.lighting:
		Lighting.add_light(f, Color(1.0, 0.6, 0.3), 0.7, 0.9)

## The sword is his, but it is nowhere: thrown away or lost. Then it is back in its stone
func _sword_waits() -> bool:
	if step_of() < 7 or bool(NightRaid.data().get("sword", false)):      # or the warrior's daughter has it
		return false
	for w in GameState.weapon_slots + rack():
		if str(w.get("id", "")) == "excalibur":
			return false
	return not level.get_children().any(func(c): return c is WeaponPickup and str(c.weapon.get("id", "")) == "excalibur")

func _look() -> void:
	var k := 0 if step_of() < 2 or _sword_waits() else (1 if step_of() < 7 else 2)
	_stone.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/sword_stone_%d.png" % k)

func _is_night() -> bool:
	return level.sky.phase == "night"

## Where he is and what he does
func place() -> void:
	var s := step_of()
	var caged: bool = (s == 3 or s == 4) and _is_night()
	var x := CAMP + 12.0
	if caged:
		x = CAGE
	elif _along:
		x = STONE.x + 74.0
	elif s >= 5:
		x = HOME + 14.0
	man.position = Vector2(x, 275.0 if caged else 277.0)
	man.play("sit" if caged else ("idle" if _along else "work"))
	man.flip_h = _along
	_cage.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s.png" % ("cage" if caged and not _open else "cage_open"))
	_cage.z_index = 2 if caged and not _open else -4

func _process(delta: float) -> void:
	if level.player == null:
		return
	var p := level.player.global_position
	if _wall != null and (not is_instance_valid(_wall) or _wall.is_broken):
		_wall = null
		data()["wall"] = true
		GameState.save_progress()
	elif _wall != null and _said == 0 and p.distance_to(Vector2(660, 270)) < 46.0 and step_of() < 2:
		_said = 1
		level.player._show_feedback(tr("A draught comes through the cracks"), Color(0.85, 0.95, 1.0))
	talk.word = "[E] open the cage" if _can_open() else ""
	if not _busy:
		_camp_tick(p)
		_signs(p)
	# sparks from the anvil
	if man.animation == &"work" and absf(p.x - man.position.x) < 380.0:
		_spark -= delta
		if man.frame == 2 and _spark <= 0.0:
			_spark = 0.45
			ParticleBurst.spawn_at(level, man.position + Vector2(19, 1), 6, Color("ffd873"), Color("ff9a3c"), 40.0, 120.0, 0.35, 2, 260.0)

func _camp_tick(p: Vector2) -> void:
	var s := step_of()
	if s != 3 and s != 4:
		return
	var night := _is_night()
	if night != (_cage.z_index == 2) and not _open:
		place()
	if s == 4 and night and not _night and absf(p.x - CAGE) < 900.0:
		_set_scene()
	elif _night and (not night or absf(p.x - CAGE) > 1300.0):
		reset()
	if _open and not _wave.is_empty() and _wave.all(func(f): return not is_instance_valid(f) or f.is_dead) and level.player.is_on_floor():
		_wave.clear()
		_freed()

## The night in the camp: he is locked up, the overseer walks round with the key
func _set_scene() -> void:
	_night = true
	has_key = false
	_open = false
	overseer = Watch.guard("brute", 9850.0, 10100.0, 300.0, 1.0)
	overseer.title = "Overseer"
	level.add_child(overseer)
	overseer.defeated.connect(func(_f):
		has_key = true
		AudioManager.play_sfx("star")
		level.player._show_feedback(tr("The key to the cage!"), Color("ffd873"))
		level._site_changed())
	_wave.clear()
	place()
	level._site_changed()

## After a fall, at dawn or when the hero is far away everything is as it was
func reset() -> void:
	for f in _wave + [overseer]:
		if f != null and is_instance_valid(f):
			f.queue_free()
	_wave.clear()
	overseer = null
	_night = false
	_open = false
	has_key = false
	place()
	level._site_changed()

# ------------------------------------------------------------------ what to do now

func _can_begin() -> bool:
	return int(GameState.world["carpenter"]) == 1 and not GameState.world["built"].is_empty()

func errand() -> String:
	match step_of():
		0: return "The old warrior wants to tell you something" if _can_begin() else ""
		1: return "The sword: inside the mountain, behind a cracked wall"
		2: return "Show the broken hilt to the old warrior"
		3: return "Talk to the blacksmith in the bandit camp. Quietly"
		4:
			if not _is_night():
				return "Come to the blacksmith at night"
			return "Open the cage!" if has_key else "The overseer has the key to the cage"
		5: return "Show the hilt to the blacksmith: he is in the village"
		6: return "The new hilt is ready: back to the sword in the mountain"
	return ""

## Where the map shows him
func map_spot() -> Vector2:
	return {1: Vector2(STONE.x, 180), 2: Vector2(6120, 230), 3: Vector2(CAMP, 180), 4: Vector2(CAGE, 180), 5: Vector2(HOME, 180), 6: Vector2(STONE.x, 180)}.get(step_of(), Vector2.ZERO)

# ------------------------------------------------------------------ the old warrior

## True = he spoke about the sword, no usual lines now
func trainer_talk() -> bool:
	match step_of():
		0:
			if not _can_begin():
				return false
			await DialogueBox.say(level, [
				["trainer", "Old Warrior", "All your weapons break, I see. Mine did too."],
				["trainer", "Old Warrior", "There's one that doesn't. It stands in a stone, inside the mountain. My grandfather pulled at it. My father did. So did I."],
				["hero", "Hero", "And?"],
				["trainer", "Old Warrior", "And we all have bad backs. It's a family thing."],
				["trainer", "Old Warrior", "Go into the tunnel at the foot, past the spikes. On the left there's a wall in cracks. A draught comes out of it. There was a passage there once."],
			])
			_set_step(1)
			return true
		2:
			await DialogueBox.say(level, [
				["trainer", "Old Warrior", "You found it! Well? Show me!"],
				["hero", "Hero", "Here."],
				["trainer", "Old Warrior", "This is the hilt."],
				["hero", "Hero", "The bear was pulling. It got carried away."],
				["trainer", "Old Warrior", "Three generations couldn't move it, and you broke it in one day. I don't even know whether to scold you or be proud."],
				["trainer", "Old Warrior", "You need a blacksmith. There was a good one, two villages away. They say he's making swords for the bandits now."],
				["hero", "Hero", "Did they take him? Or did he go himself?"],
				["trainer", "Old Warrior", "Some say this, some say that. Ask him. But first listen to what they say when they think they're alone."],
			])
			_set_step(3)
			return true
	return false

# ------------------------------------------------------------------ the sword

func _pull() -> void:
	if step_of() == 6:
		_draw_sword()
		return
	if _sword_waits():
		_give_sword()
		return
	var p := level.player
	_busy = true
	p.velocity = Vector2.ZERO
	if p.current_form.form_id == "bear":
		await _bear_pull()
	else:
		p.story_anim = "kneel"
		PlayerInput.locked = true
		for i in 2:
			await level._wait(0.4)
			p.trigger_screen_shake(1.5, 0.12)
			AudioManager.play_sfx("step_heavy")
			ParticleBurst.spawn_at(level, STONE + Vector2(0, -34), 5, Color("9a98b8"), Color("6c6a84"), 20.0, 60.0, 0.4, 2, 200.0)
		await level._wait(0.4)
		p.story_anim = ""
		PlayerInput.locked = false
		if _pulled:
			p._show_feedback(tr("It doesn't move. A bear is stronger"), Color(1.0, 0.9, 0.6))
		else:
			_pulled = true
			await DialogueBox.say(level, [
				["hero", "Hero", "It doesn't even tremble. As if the stone is holding it with both hands."],
				["hero", "Hero", "I'm not strong enough. But I know someone who is."],
			])
	_busy = false

func _bear_pull() -> void:
	var p := level.player
	PlayerInput.locked = true
	for i in 3:
		await level._wait(0.45)
		p.trigger_screen_shake(3.0 + i * 2.0, 0.2)
		AudioManager.play_sfx("step_heavy")
		ParticleBurst.spawn_at(level, STONE + Vector2(0, -34), 8 + i * 5, Color("9a98b8"), Color("6c6a84"), 30.0, 90.0, 0.5, 3, 200.0)
	await level._wait(0.5)
	AudioManager.play_sfx("ice_break")
	p.trigger_screen_shake(9.0, 0.35)
	ParticleBurst.spawn_at(level, STONE + Vector2(0, -62), 24, Color("ffd873"), Color.WHITE, 60.0, 200.0, 0.7, 3, 260.0)
	data()["step"] = 2
	_look()
	await level._wait(0.8)
	p.request_transformation_by_id("human")
	await level._wait(0.6)
	await DialogueBox.say(level, [
		["hero", "Hero", "..."],
		["hero", "Hero", "The hilt. Only the hilt."],
		["hero", "Hero", "Bear. We'll talk about this at home."],
	])
	_set_step(2)

## The new hilt goes on, and he pulls again: not with strength, in time
func _draw_sword() -> void:
	_busy = true
	var p := level.player
	p.velocity = Vector2.ZERO
	if p.current_form.form_id != "human":
		p.request_transformation_by_id("human")
	if _along:
		await DialogueBox.say(level, [
			["smith", "Blacksmith", "So here it is. Hush. Listen to it."],
			["smith", "Blacksmith", "The stone breathes. In the morning it's warm, in the evening it shrinks. Don't fight it. Pull when it breathes out."],
		])
	var g := RhythmGame.play(level, "Pull when the stone breathes out", "pull")
	g.struck.connect(func(q):
		if q > 0:
			_stone.position.y -= 1.0
			p.trigger_screen_shake(2.0, 0.12)
			ParticleBurst.spawn_at(level, STONE + Vector2(0, -34), 8, Color("9fe0ff"), Color.WHITE, 30.0, 90.0, 0.5, 2, -20.0))
	await g.finished
	_stone.position.y = STONE.y - 41.0
	PlayerInput.locked = true
	data()["step"] = 7
	AudioManager.play_sfx("achievement")
	p.trigger_screen_shake(8.0, 0.5)
	p.story_anim = "kneel"
	for i in 3:
		ParticleBurst.spawn_at(level, STONE + Vector2(0, -50 - i * 20), 22, Color("ffe9a0"), Color("9fe0ff"), 40.0, 190.0, 1.1, 3, -30.0)
	_give_sword()
	await level._wait(1.0)
	p.story_anim = ""
	var lines: Array = [["hero", "Hero", "It came out. By itself. As if it had only been waiting to be asked."]]
	if _along:
		lines += [["smith", "Blacksmith", "I've held a hammer for forty years. I've never seen a blade like this one. It won't get blunt and it won't break."],
			["smith", "Blacksmith", "And the gold on the old guard... I melted it, and it came out with scales on it again. I don't like that."]]
	await DialogueBox.say(level, lines)
	AudioManager.play_sfx("yeti_roar")
	p.trigger_screen_shake(6.0, 0.9)
	await level._wait(1.2)
	await DialogueBox.say(level, [["hero", "Hero", "Did you hear that? Far away. Very far away."] if _along else ["hero", "Hero", "What was that? Far away. Very far away."]])
	data()["omen"] = 1
	_set_step(7)
	_look()
	if _along:
		await _veiled(func():
			_along = false
			place()
			_move_hero(HOME - 50.0))
	_busy = false

func _give_sword() -> void:
	var left := level.player.weapons.take(WeaponRegistry.make("excalibur", true))
	if not left.is_empty():
		WeaponPickup.spawn.call_deferred(level, level.player.global_position + Vector2(30, -10), left)
	AudioManager.play_sfx("star")
	GameState.save_progress()
	_look()

# ------------------------------------------------------------------ the camp: listen, talk, free him

## In the grass, or as an eagle: nobody minds a bird
func _hidden() -> bool:
	var p := level.player
	return p.current_form.form_id == "bird" or HidingGrass.hides(p)

## Guards near him who already look for the hero
func _noise() -> bool:
	return get_tree().get_nodes_in_group("foes").any(func(f): return not f.is_dead and f.watch and f.watch.alarmed and f.global_position.distance_to(level.player.global_position) < 420.0)

## Nobody moves while people talk
func _hush(on: bool) -> void:
	for f in get_tree().get_nodes_in_group("foes"):
		if absf(f.global_position.x - level.player.global_position.x) < 900.0:
			f.asleep = on

func _listen() -> void:
	_busy = true
	level.player.velocity = Vector2.ZERO
	_hush(true)
	level.player.focus_camera_on(Vector2(10170, 240), 8.0)
	await DialogueBox.say(level, [
		["rogue", "Bandit", "The smith eats better than we do. Meat twice a day!"],
		["brute", "Brute", "Because his swords don't break. And yours does, and your head too."],
		["rogue", "Bandit", "So why does he sit in a cage at night, if he's such a guest?"],
		["brute", "Brute", "Because twice he went out to look at the stars. With his hammer. And a bag."],
		["rogue", "Bandit", "Ha! And he tells everyone he likes it here."],
		["brute", "Brute", "Let him tell. As long as he hammers."],
	])
	data()["heard"] = true
	GameState.save_progress()
	level.player._cam_focus_timer = 0.0
	level.player._show_feedback(tr("He isn't a guest here"), Color(0.75, 1.0, 0.8))
	_hush(false)
	_busy = false

func _ask() -> bool:
	if _busy:
		return true
	var s := step_of()
	if _can_open():
		_open_cage(not has_key)
		return true
	if s >= 5:
		await _at_home()
		return true
	if _noise():
		level.player._show_feedback(tr("Not now: they are looking for you"), Color(1.0, 0.8, 0.5))
		return true
	_busy = true
	_hush(true)
	level.player.velocity = Vector2.ZERO
	if s < 3:
		await DialogueBox.say(level, [["smith", "Blacksmith", "If you're not one of them, go away. If you're one of them, the sword will be ready tomorrow."]])
	elif _is_night():
		if s == 3:
			data()["heard"] = true
			await DialogueBox.say(level, [
				["smith", "Blacksmith", "What are you staring at? Never seen a man rest?"],
				["hero", "Hero", "In a cage?"],
				["smith", "Blacksmith", "It's... from the draught. Come in the daytime. And I didn't see you."],
			])
		elif not _open:
			await DialogueBox.say(level, [["smith", "Blacksmith", "The big one has the key. He walks past with his back to you, if you wait."], ["smith", "Blacksmith", "Or tear the lock off, if you've got something to tear with. But then everybody wakes up."]])
	elif s == 3:
		await _persuade()
	else:
		await _wait_for_night("The blacksmith pretends he doesn't know you. Wait here till dark?")
	_hush(false)
	_busy = false
	level._site_changed()
	return true

func _persuade() -> void:
	man.play("talk")
	await DialogueBox.say(level, [
		["smith", "Blacksmith", "If you came to rob me, the queue starts at the big tent."],
		["hero", "Hero", "I need a blacksmith. A real one. Come with me."],
		["smith", "Blacksmith", "The dragon burned my forge. These people gave me a new one. Coal, meat, a bed. Why would I go anywhere?"],
	])
	var trust := 0
	var a: int = await ChoiceBox.ask(level, "What do you have to offer me?", ["Nothing. A village that is building itself again.", "Gold. A lot of gold.", "I'll carry you out if I have to."])
	trust += 1 if a == 0 else 0
	await DialogueBox.say(level, [["smith", "Blacksmith", ["Nothing... Well, at least it's honest. Here they promise me something every day.", "Gold? In those boots? Boy, I can see your toe.", "Me? Try to lift me. Two have tried."][a]]])
	a = await ChoiceBox.ask(level, "And when the dragon comes again?", ["It won't come again.", "Then we'll build it again.", "I'll kill it."])
	trust += 1 if a == 1 else 0
	await DialogueBox.say(level, [["smith", "Blacksmith", ["You know that? Or do you just want it to be so?", "Stubborn. Iron is like that too, until you warm it up.", "With what? With that? Ah, so that's why you need a blacksmith."][a]]])
	var third := ["Look at this hilt.", "You're just afraid."]
	if flag("heard"):
		third.append("Then walk out of the gate. Right now.")
	a = await ChoiceBox.ask(level, "I'm not a prisoner. I like it here.", third)
	trust += [1, 0, 2][a]
	if a == 0:
		await DialogueBox.say(level, [["smith", "Blacksmith", "Give it here. Wait... this work... it's older than the mountain! What savage broke it?!"], ["hero", "Hero", "A bear."], ["smith", "Blacksmith", "I don't even want to know."]])
	elif a == 1:
		await DialogueBox.say(level, [["smith", "Blacksmith", "And you're a clever one, are you? Everybody here is brave. Nobody is old."]])
	else:
		await DialogueBox.say(level, [["smith", "Blacksmith", "..."], ["smith", "Blacksmith", "I can't. You know that I can't. Who told you? Ah, never mind."]])
	data()["trust"] = trust
	if trust >= 2:
		await DialogueBox.say(level, [
			["smith", "Blacksmith", "All right. Quietly now. In the daytime I'm a master here. At night I'm a bird in a cage."],
			["smith", "Blacksmith", "The overseer has the key. When it's dark, take it from him quietly, and nobody will even wake up."],
		])
		_set_step(4)
		await _wait_for_night("Wait here till dark?")
	else:
		await DialogueBox.say(level, [
			["smith", "Blacksmith", "No! I've heard enough of that! GO AWAY!"],
			["rogue", "Bandit", "Hey! Who are you talking to over there?"],
			["smith", "Blacksmith", "(quietly) Fool. Now they'll double the guard. Come at night if you're serious."],
		])
		_set_step(4)
		_hush(false)
		for f in get_tree().get_nodes_in_group("foes"):
			if f.watch and absf(f.global_position.x - CAMP) < 420.0:
				f.watch.alarm(false)
	place()

func _wait_for_night(question: String) -> void:
	var a: int = await ChoiceBox.ask(level, question, ["Wait in the grass till night", "I'll come back later"])
	PlayerInput.locked = false
	if a != 0:
		return
	await _veiled(func():
		GameState.world["clock"] = 0.67
		level.sky.jump()
		level._clear_foes()
		_move_hero(9668.0)
		place())

## With the key, or with a bear's paws
func _can_open() -> bool:
	return _night and not _open and (has_key or level.player.current_form.form_id == "bear")

func _open_cage(loud: bool) -> void:
	_open = true
	place()
	man.position.y = 277.0
	man.play("idle")
	AudioManager.play_sfx("wall_break" if loud else "gate_open")
	ParticleBurst.spawn_at(level, Vector2(CAGE, 270), 16, Color("8d99ac"), Color("ffd873"), 40.0, 140.0, 0.5, 3, 240.0)
	level._site_changed()
	var doubled := int(data().get("trust", 0)) < 2
	if not loud and not doubled:
		_freed()
		return
	level.player.trigger_screen_shake(6.0 if loud else 3.0, 0.3)
	level.player._show_feedback(tr("The whole camp is awake!") if loud else tr("The second guard is coming!"), Color(1.0, 0.6, 0.4))
	AudioManager.play_sfx("yeti_roar")
	var kinds: Array = (["rogue", "rogue", "archer"] if loud else []) + (["rogue", "archer"] if doubled else [])
	for i in kinds.size():
		var f := Foe.create(kinds[i])
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := CAGE + side * (250.0 + i * 45.0)
		f.position = Vector2(x, 300.0 - Foe.KINDS[kinds[i]]["size"].y * 0.5 - 1.0)
		level.add_child(f)
		_wave.append(f)

func _freed() -> void:
	_busy = true
	_hush(true)
	PlayerInput.locked = true
	level.player.velocity.x = 0.0
	await level._wait(0.5)
	man.flip_h = level.player.global_position.x < man.position.x
	man.play("talk")
	var good := int(data().get("trust", 0)) >= 2
	await DialogueBox.say(level, [
		["smith", "Blacksmith", "Quiet as a mouse. I counted on you, and I counted right." if good else "And I shouted at you. I shouted so that they'd believe me. Well... half of it was true."],
		["hero", "Hero", "You said you liked it here."],
		["smith", "Blacksmith", "A man can like the soup and still not like the lock. It took me a year to say that out loud."],
		["smith", "Blacksmith", "I'm taking the hammer. The rest is theirs. Which way is this village of yours?"],
		["hero", "Hero", "West. Follow the smell of soup."],
	])
	man.flip_h = true
	man.play("walk")
	var tw := create_tween()
	tw.tween_property(man, "position:x", man.position.x - 230.0, 2.6)
	tw.parallel().tween_property(man, "modulate:a", 0.0, 0.8).set_delay(1.8)
	await tw.finished
	man.modulate.a = 1.0
	_night = false
	_open = false
	overseer = null
	_build_forge()
	_set_step(5)
	place()
	_hush(false)
	PlayerInput.locked = false
	_busy = false

# ------------------------------------------------------------------ at home

func _at_home() -> void:
	_busy = true
	man.play("talk" if not _along else "idle")
	match step_of():
		5: await _forge_hilt()
		_: await _shop()
	PlayerInput.locked = false
	_busy = false
	place()
	level._site_changed()

func _forge_hilt() -> void:
	await DialogueBox.say(level, [
		["smith", "Blacksmith", "Look at that. A roof. A chimney. And no lock anywhere, I've checked twice."],
		["smith", "Blacksmith", "Well, show me your cripple."],
		["smith", "Blacksmith", "The blade isn't mine to touch. But the hilt I'll make so that a bear will break first. Hold the tongs. And hit when I nod."],
	])
	var g := RhythmGame.play(level)
	g.struck.connect(func(q):
		if q > 0:
			level.player.trigger_screen_shake(2.0, 0.1)
			ParticleBurst.spawn_at(level, Vector2(HOME + 30.0, 278), 10, Color("ffd873"), Color("ff9a3c"), 40.0, 150.0, 0.5, 2, 260.0))
	var good: int = await g.finished
	await DialogueBox.say(level, [
		["smith", "Blacksmith", "Even. Did you learn from the carpenter? It shows. We'll fix it." if good < 6 else "Six out of six! If you get tired of being a hero, come to me."],
		["smith", "Blacksmith", "Strange gold, though. I melted it three times, and three times it came out with a pattern. Like scales."],
		["wizard_free", "Wizard", "Ash... It smells of ash here."],
		["smith", "Blacksmith", "It's a forge, grandfather. Wait. What's that on your cord? A drop of metal?"],
		["wizard_free", "Wizard", "The pendant hung here. This is all that's left of it."],
		["smith", "Blacksmith", "My fire wouldn't even warm this one. Only one fire melts it, and I've seen that fire. It burned my house."],
		["hero", "Hero", "The dragon."],
		["smith", "Blacksmith", "So whoever made your pendant was sitting right next to it. We'll come back to this. First the sword."],
	])
	_set_step(6)

func _shop() -> void:
	if _along:
		await DialogueBox.say(level, [["smith", "Blacksmith", "Well, take hold of it. I'm not going to pull, I have a back."]])
		return
	var acts: Array = []
	var words: Array = []
	if step_of() == 6:
		acts.append("go")
		words.append("Let's go to the sword together")
	acts.append_array(["mend", "forge", "talk"])
	words.append_array([tr("Mend what I'm holding (%d stone)") % MEND, tr("Forge a new weapon (%d stone, %d wood)") % FORGE, "Just came to say hello"])
	var a: int = await ChoiceBox.ask(level, "What do we do?", words)
	match acts[a]:
		"go":
			await _veiled(func():
				_along = true
				if _wall != null and is_instance_valid(_wall):
					_wall._break_wall()
				_move_hero(STONE.x + 130.0)
				level.player.facing_direction = -1.0
				level.player.update_facing_visuals()
				place())
		"mend": await _mend()
		"forge": await _forge()
		"talk":
			var talks: Array = ["I sleep with the door open now. It's cold. I like it.", "Don't thank me for the sword. Thank me when nobody comes for it.", "The carpenter asked for nails. I made him a hundred. He asked for straight ones.", "A bear, he says. A bear broke it. I've told everyone in the tavern."]
			_said = (_said + 1) % talks.size()
			await DialogueBox.say(level, [["smith", "Blacksmith", talks[_said]]])

func _pay(stone: int, wood: int) -> bool:
	if int(GameState.world["stone"]) < stone or int(GameState.world["wood"]) < wood:
		level.player._show_feedback(tr("Still needed: %d stone, %d wood") % [maxi(0, stone - int(GameState.world["stone"])), maxi(0, wood - int(GameState.world["wood"]))], Color(1.0, 0.85, 0.5))
		return false
	GameState.world["stone"] = int(GameState.world["stone"]) - stone
	GameState.world["wood"] = int(GameState.world["wood"]) - wood
	return true

func _mend() -> void:
	var h := level.player.weapons
	var w := h.current()
	if w.is_empty() or Food.is_food(w):
		await DialogueBox.say(level, [["smith", "Blacksmith", "Mend what? Your fists? Take the weapon in your hand and come back."]])
	elif WeaponRegistry.get_data(w["id"]).get("eternal", false):
		await DialogueBox.say(level, [["smith", "Blacksmith", "This one? It will mend me sooner than I'll mend it."]])
	elif int(w["left"]) >= int(w["max"]):
		await DialogueBox.say(level, [["smith", "Blacksmith", "It's as good as new. Go and hit something with it first."]])
	elif _pay(MEND, 0):
		_clang()
		w["left"] = w["max"]
		h.changed.emit()
		GameState.save_progress()
		level.player._show_feedback(tr("As good as new"), Color(0.75, 1.0, 0.7))

func _forge() -> void:
	var names: Array = SELLS.map(func(id): return WeaponRegistry.get_data(id)["name"])
	names.append("Nothing for now")
	var a: int = await ChoiceBox.ask(level, "Which one?", names)
	if a >= SELLS.size() or not _pay(FORGE[0], FORGE[1]):
		return
	var g := RhythmGame.play(level)
	await g.finished
	_clang()
	_keep(level.player.weapons.take(WeaponRegistry.make(SELLS[a], true)))
	GameState.save_progress()

func _clang() -> void:
	AudioManager.play_sfx("worm_clang")
	ParticleBurst.spawn_at(level, Vector2(HOME + 30.0, 278), 18, Color("ffd873"), Color("ff9a3c"), 40.0, 160.0, 0.5, 3, 260.0)

## What had to be put down for the new one: on the rack if there is room, or on the ground
func _keep(w: Dictionary) -> void:
	if w.is_empty():
		return
	if rack().size() < RACK_SIZE and not Food.is_food(w):
		rack().append(w)
		level.player._show_feedback(tr("On the rack: %s") % tr(WeaponRegistry.get_data(w["id"])["name"]), Color(1.0, 0.93, 0.7))
	else:
		WeaponPickup.spawn.call_deferred(level, level.player.global_position + Vector2(26, -10), w)

func _use_rack() -> void:
	_busy = true
	var p := level.player
	p.velocity = Vector2.ZERO
	var h := p.weapons
	var words: Array = []
	for w in rack():
		words.append(tr("Take: %s (%d of %d)") % [tr(WeaponRegistry.get_data(w["id"])["name"]), int(w["left"]), int(w["max"])])
	var put: bool = h.armed() and rack().size() < RACK_SIZE
	if put:
		words.append(tr("Leave here: %s") % tr(h.data()["name"]))
	words.append("Close")
	var n := rack().size()
	var a: int = await ChoiceBox.ask(level, "Weapon rack" if n > 0 or put else "The rack is empty. Take a weapon in your hand to leave it here", words)
	if a < n:
		var w: Dictionary = rack()[a]
		rack().remove_at(a)
		_keep(h.take(w))
	elif put and a == n:
		var slot := h.active
		rack().append(h.current())
		h.put_away()
		GameState.set_weapon(slot, {})
		AudioManager.play_sfx("human_pickup")
	GameState.save_progress()
	PlayerInput.locked = false
	_busy = false

# ------------------------------------------------------------------ the dragons: only signs

func _signs(p: Vector2) -> void:
	if int(data().get("omen", 0)) == 1 and p.x > 5000.0 and p.x < 6200.0 and level.player.is_on_floor() and not level.tavern.inside and not level._busy and not PlayerInput.locked:
		_dragon_over_village()
	elif not flag("blue") and p.x > 14700.0 and p.y < 400.0 and not PlayerInput.locked:
		data()["blue"] = true
		_blue_far_away()

func _dragon_over_village() -> void:
	_busy = true
	data()["omen"] = 2
	PlayerInput.locked = true
	level.player.velocity.x = 0.0
	var at := level.player.global_position.x
	level.player.focus_camera_on(Vector2(at, 170), 4.6)
	var d := AnimatedSprite2D.new()
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	d.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/objects", Vector2i(200, 200), {"dragon": {"frames": 8, "fps": 9.0, "loop": true}})
	d.z_index = -9
	d.modulate = Color(0.62, 0.45, 0.5)
	d.position = Vector2(at - 460.0, 120.0)
	level.add_child(d)
	d.play("dragon")
	AudioManager.play_sfx("bird_dive")
	var tw := create_tween()
	tw.tween_property(d, "position", Vector2(at + 480.0, 80.0), 4.4)
	tw.tween_callback(d.queue_free)
	await level._wait(1.6)
	level.player.trigger_screen_shake(4.0, 0.8)
	AudioManager.play_sfx("yeti_roar")
	await level._wait(2.9)
	await DialogueBox.say(level, [
		["woman", "Townswoman", "Everyone inside! INSIDE!"],
		["trainer", "Old Warrior", "It didn't burn anything. It just flew over. Low. As if it was looking for something."],
		["smith", "Blacksmith", "Not looking. Sniffing. Boy, that gold with the scales... it isn't ours. It's his."],
		["hero", "Hero", "They burned the village because of gold that was stolen."],
		["smith", "Blacksmith", "And now a piece of it hangs on your belt. I'm not telling you to throw it away. I'm telling you to think."],
	])
	GameState.save_progress()
	PlayerInput.locked = false
	_busy = false

## Far over the sea, once: somebody else flies here
func _blue_far_away() -> void:
	GameState.save_progress()
	var d := AnimatedSprite2D.new()
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	d.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/blue_dragon", Vector2i(200, 200), {"fly": {"frames": 8, "fps": 8.0, "loop": true}})
	d.scale = Vector2(0.5, 0.5)
	d.z_index = -9
	d.modulate = Color(0.75, 0.85, 1.0, 0.0)
	var x := level.player.global_position.x
	d.position = Vector2(x + 60.0, 170.0)
	level.add_child(d)
	d.play("fly")
	var tw := create_tween()
	tw.tween_property(d, "modulate:a", 0.85, 1.2)
	tw.parallel().tween_property(d, "position", Vector2(x + 620.0, 40.0), 7.0)
	tw.parallel().tween_property(d, "modulate:a", 0.0, 1.6).set_delay(5.0)
	tw.tween_callback(d.queue_free)
	await level._wait(1.4)
	if is_instance_valid(level.player):
		level.player._show_feedback(tr("Something blue over the sea..."), Color(0.7, 0.9, 1.0))

func _put_scale() -> void:
	var s := CampProps.picture("blue_scale", SCALE_AT + Vector2(0, -8), 1)
	level.add_child(s)
	if Settings.lighting:
		Lighting.add_light(s, Color(0.5, 0.8, 1.0), 0.6, 0.5)
	var spot := WorldSpot.make(SCALE_AT, "[E] pick up", Callable(), Callable(), 36.0)
	spot.act = func():
		data()["scale"] = true
		AudioManager.play_sfx("star")
		s.queue_free()
		spot.queue_free()
		level.player.velocity = Vector2.ZERO
		GameState.save_progress()
		await DialogueBox.say(level, [
			["hero", "Hero", "A scale. As big as my palm. And blue."],
			["hero", "Hero", "The one that burned us was red."],
		])
	level.add_child(spot)

# ------------------------------------------------------------------ helpers

func _move_hero(x: float) -> void:
	level.player.global_position = Vector2(x, 276.0)
	level.player.velocity = Vector2.ZERO
	level.player.camera.reset_smoothing()

func _veiled(what: Callable) -> void:
	PlayerInput.locked = true
	var veil := level.friend._veil()
	await create_tween().tween_property(veil, "color:a", 1.0, 0.6).finished
	what.call()
	await level._wait(0.25)
	await create_tween().tween_property(veil, "color:a", 0.0, 0.7).finished
	veil.get_parent().queue_free()
	PlayerInput.locked = false
