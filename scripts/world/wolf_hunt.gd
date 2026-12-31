class_name WolfHunt
extends Node

## The hunt. Somebody steals people from the road. One story:
##   0 nothing yet
##   1 the trail: the cart, a window in the village, the man who ran, the den ("clue" 0-3)
##   2 the den was found: the she-wolf, and then the choice
##   3 the shard of the pendant goes to the wizard
##   4 he remembers something; a tree grows in the village
## GameState.world.friends.hunt = {step, day, clue, choice: "" / "calm" / "kill"}
## The father of the child is not known: he left, and nobody has seen him since.

## Where the traces are: the smell leads from one to the next
const CLUES := [Vector2(3900, 300), Vector2(4815, 300), Vector2(6880, 300), Vector2(7600, 430)]
const DEN := Rect2(7620, 345, 560, 215)
const FLOOR := 560.0
const NEST_X := 8085.0
const TREE_X := 5990.0

var level: WorldLevel
var boss: WolfBoss
var cub: AnimatedSprite2D
var child: AnimatedSprite2D
var mother: AnimatedSprite2D              # after the peace she lies in the den
var people := {}
var _busy := false
var _fight := 0                           # 0 no, 1 fighting
var _gate: StaticBody2D
var _helpers: Array = []
var _trail: Trail
var _left := 64                           # her strength after a lost fight
var _met := false
var _marks: Array = []

static func make(lv: WorldLevel) -> WolfHunt:
	var h := WolfHunt.new()
	h.level = lv
	return h

static func data() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("hunt") is Dictionary:
		f["hunt"] = {"step": 0, "day": 0, "clue": 0, "choice": ""}
	return f["hunt"]

static func step_of() -> int:
	return int(data().get("step", 0))

static func clue() -> int:
	return int(data().get("clue", 0))

static func choice() -> String:
	return str(data().get("choice", ""))

func _set_step(n: int) -> void:
	data()["step"] = n
	data()["day"] = int(GameState.world["day"])
	GameState.save_progress()
	level._site_changed()

func _can_begin() -> bool:
	return Blacksmith.step_of() >= 5

func errand() -> String:
	match step_of():
		0: return "The townswoman is worried about something" if _can_begin() else ""
		1:
			if clue() == 0:
				return "People vanished from the road: look at the cart"
			if level.player.current_form == null or level.player.current_form.form_id == "human":
				return "Follow the smell: a bear has the best nose"
			return "Follow the smell"
		2: return "The den under the boar forest"
		3: return "Bring the shard to the wizard"
	return ""

func map_spot() -> Vector2:
	match step_of():
		0: return Vector2(5262, 200) if _can_begin() else Vector2.ZERO
		1: return Vector2(CLUES[clue()].x, 200)
		2: return Vector2(7800, 330)
		3: return Vector2(5412, 200)
	return Vector2.ZERO

# ------------------------------------------------------------------ the places

func _ready() -> void:
	_trail = Trail.new()
	_trail.hunt = self
	level.add_child(_trail)
	for i in 3:
		level.add_child(WorldSpot.make(CLUES[i], "[E] look closer", _look_at.bind(i), func(): return step_of() == 1 and clue() == i and not _busy, 70.0))
	# the den: straw, bones, a way back up
	for p in [[7622, 7664, 505], [7664, 7704, 455]]:
		RockShelf.add(level, p[0], p[1], p[2], -1 if p[0] == 7622 else 0, 0.0 if p[0] == 7622 else 560.0)
	var nest := CampProps.picture("wolf_nest", Vector2(NEST_X, FLOOR - 10.0), -2)
	level.add_child(nest)
	if Settings.lighting:
		Lighting.add_light(nest, Color(1.0, 0.85, 0.6), 0.3, 1.1)
	for x in [7760.0, 7930.0]:
		level.add_child(CampProps.picture("bones", Vector2(x, FLOOR - 5.0), -3))
	level.add_child(WorldSpot.make(Vector2(NEST_X - 40.0, FLOOR), "[E] sit down with them", _visit, func(): return choice() == "calm" and not _busy, 130.0))
	level.add_child(WorldSpot.make(Vector2(TREE_X, 300), "[E] the wizard's tree", _look_at_tree, func(): return step_of() >= 4 and not _busy, 34.0))
	if step_of() >= 1:
		_lay_traces()
	place()

func _lay_traces() -> void:
	for m in _marks:
		m.queue_free()
	_marks.clear()
	for c in [[3960.0, 300.0], [3990.0, 300.0], [4770.0, 300.0], [4845.0, 300.0], [6925.0, 300.0], [6950.0, 300.0], [7530.0, 430.0]]:
		var s := CampProps.picture("paw_print", Vector2(c[0], c[1] + 1.0), 1)
		level.add_child(s)
		_marks.append(s)
	var man := CampProps.picture("covered_man", Vector2(CLUES[2].x - 24.0, 292.0), -2)
	level.add_child(man)
	_marks.append(man)

func _someone(id: String, x: float, ground: float, anim: String, left := false) -> AnimatedSprite2D:
	var a := level._person(id, x, ground, anim)
	a.flip_h = left
	return a

func _clear_people() -> void:
	for k in people:
		if is_instance_valid(people[k]):
			if people[k].has_meta("talk"):
				people[k].get_meta("talk").queue_free()
			people[k].queue_free()
	people.clear()
	for n in [cub, child, mother]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	cub = null
	child = null
	mother = null

func _talker(id: String, a: AnimatedSprite2D, talks: Array) -> void:
	var t := StoryTalk.make(level, a, talks)
	level.add_child(t)
	a.set_meta("talk", t)
	people[id] = a

## Who is where: in the den before the end of the hunt, at home after it
func place() -> void:
	_clear_people()
	var s := step_of()
	if s < 3:
		people["pedlar"] = _someone("pedlar", NEST_X - 62.0, FLOOR, "sit")
		people["pilgrim"] = _someone("pilgrim", NEST_X + 50.0, FLOOR, "sit", true)
		_make_cub()
		return
	_talker("pedlar", _someone("pedlar", 5462.0, 300.0, "idle", true), [
		[["pedlar", "Pedlar", "I put a flower on him every morning. He always said: if they chase you, don't run. And then he ran."]],
		[["pedlar", "Pedlar", "I'm staying. There's no one to trade with here yet. But there's someone to have dinner with."]]])
	_talker("pilgrim", _someone("pilgrim", 5298.0, 307.0, "sit"), [
		[["pilgrim", "Pilgrim", "Forty years I walked to holy places. And I saw the holiest one in a pit, on straw."]] if choice() == "calm" else
		[["pilgrim", "Pilgrim", "I'm not judging you, son. I was the first one to pray that somebody would come and kill her."]]])
	if choice() == "calm":
		_make_child(5368.0, 300.0, true, [
			[["wolfchild", "Child", "Mama is asleep. I'm on watch."]],
			[["wolfchild", "Child", "The cat doesn't want to play. The cat says it's working."]],
			[["wolfchild", "Child", "It doesn't hurt when I turn. It tickles."]]])
		mother = _wolf_sprite("idle", Vector2(NEST_X - 96.0, FLOOR))
		mother.play("lie")
	else:
		_make_child(5496.0, 307.0, true, [[["wolfchild", "Child", "..."]], [["pedlar", "Pedlar", "He doesn't talk. He eats, he sleeps. At night he sits by the door and listens."]]])
		child.play("sit")
	if s >= 4:
		people["tree"] = null
		_plant()

func _make_child(x: float, ground: float, left: bool, talks: Array) -> void:
	child = _someone("wolfchild", x, ground, "idle", left)
	if not talks.is_empty():
		_talker("child", child, talks)

func _make_cub() -> void:
	cub = AnimatedSprite2D.new()
	cub.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cub.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/wolf_cub", Vector2i(40, 28), {"idle": {"frames": 6, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 14.0, "loop": true}})
	cub.position = Vector2(NEST_X - 4.0, FLOOR - 21.0)
	cub.flip_h = true
	cub.z_index = -1
	level.add_child(cub)
	cub.play("idle")

func _wolf_sprite(anim: String, at: Vector2) -> AnimatedSprite2D:
	var a := AnimatedSprite2D.new()
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/she_wolf", Vector2i(140, 92), {"idle": {"frames": 6, "fps": 6.0, "loop": true}, "lie": {"frames": 6, "fps": 4.0, "loop": true}})
	a.position = at - Vector2(0, 45)
	a.z_index = -1
	level.add_child(a)
	a.play(anim)
	return a

var _tree: Sprite2D

func _plant() -> void:
	people.erase("tree")
	if _tree != null and int(_tree.get_meta("n", 0)) != WizardTree.shards():
		_tree.queue_free()
		_tree = null
	if _tree == null:
		var n := clampi(WizardTree.shards() - 1, 0, 2)
		_tree = level._prop("wizard_tree_%d" % n, TREE_X, 301.0)
		_tree.set_meta("n", WizardTree.shards())
		_tree.z_index = -3
		if Settings.lighting:
			Lighting.add_light(_tree, Color(0.5, 1.0, 0.8), 0.5, 0.6)

# ------------------------------------------------------------------ talks in the village

## The townswoman asks. True = said, no usual lines now
func woman_talk() -> bool:
	if step_of() != 0 or not _can_begin():
		return false
	await DialogueBox.say(level, [
		["woman", "Townswoman", "The soup's getting cold, and there's nobody to eat it. Three people were coming to us. A pedlar with her husband, and an old pilgrim."],
		["woman", "Townswoman", "They should have been here yesterday. People went to look: the cart is standing on the Guide's Road. Empty."],
		["hero", "Hero", "Bandits?"],
		["woman", "Townswoman", "Bandits would have taken the cart. The guide says there are paw prints. Like that. (She shows a frying pan.)"],
		["wizard_free", "Wizard", "Boy... the drop on my cord is warm today. It has never been warm before."],
		["wizard_free", "Wizard", "What I've lost is somewhere near. And it's moving."],
	])
	_set_step(1)
	_lay_traces()
	return true

## The wizard and the shard
func wizard_talk() -> bool:
	if step_of() != 3:
		return false
	_busy = true
	await DialogueBox.say(level, [
		["hero", "Hero", "Here. It was hanging on the child's neck."],
		["wizard_free", "Wizard", "Give it to me. Don't be afraid, I'm the one who's afraid."],
	])
	PlayerInput.locked = true
	var w: AnimatedSprite2D = level._people["wizard_free"]
	for i in 3:
		ParticleBurst.spawn_at(level, w.position, 20, Color("ff5a4a"), Color("ffd8a0"), 20.0, 120.0 + i * 40.0, 0.9, 3, -40.0)
		level.player.trigger_screen_shake(2.0 + i * 1.5, 0.25)
		AudioManager.play_sfx("refund")
		await level._wait(0.5)
	await DialogueBox.say(level, [
		["wizard_free", "Wizard", "I see... a hall. Hot. A lot of gold on the floor, nobody even looks at it."],
		["wizard_free", "Wizard", "A man is putting the pendant on me. His hands are shaking. He says: \"It won't hurt.\" He's lying, and he's ashamed of it."],
		["hero", "Hero", "Who is he?"],
		["wizard_free", "Wizard", "I don't see his face. And behind him something breathes. Big. He isn't afraid of it. He's talking to it like to a friend."],
		["hero", "Hero", "And how did the child get the shard?"],
		["wizard_free", "Wizard", "I don't know, boy. The pendant broke into three. One of them was carried away by somebody with the same mark as yours."],
		["hero", "Hero", "His father."],
		["wizard_free", "Wizard", "Maybe. Two more shards are out there. And I can do a little more than a candle now. Look."],
	])
	_set_step(4)
	_plant()
	ParticleBurst.spawn_at(level, Vector2(TREE_X, 280), 40, Color("6cd096"), Color("9fe0ff"), 30.0, 170.0, 1.3, 3, -20.0)
	level.player.focus_camera_on(Vector2(TREE_X, 240), 2.6)
	AudioManager.play_sfx("achievement")
	await level._wait(2.4)
	await DialogueBox.say(level, [
		["wizard_free", "Wizard", "A tree. It grows as much as I remember. Three leaves for one shard. Put them where you like, and your beasts will learn."],
		["wizard_free", "Wizard", "For now it's only a stick with leaves. Like me."],
	])
	level.player.focus_camera_on(level.player.global_position, 0.1)
	TreePanel.open(level)
	PlayerInput.locked = false
	_busy = false
	level._site_changed()
	return true

func _look_at_tree() -> void:
	level.player.velocity = Vector2.ZERO
	if level.tale.door_open():
		var a: int = await ChoiceBox.ask(level, "The door in the tree is open.", ["Go in", "Look at the leaves", "Not now"])
		PlayerInput.locked = false
		if a == 0:
			level.tale.go_in()
		if a != 1:
			return
	TreePanel.open(level)

# ------------------------------------------------------------------ the trail

func _look_at(i: int) -> void:
	_busy = true
	level.player.velocity = Vector2.ZERO
	match i:
		0:
			await DialogueBox.say(level, [
				["hero", "Hero", "The cart is whole. The bread wasn't touched, the honey wasn't touched. Only a blanket is gone."],
				["hero", "Hero", "What beast steals a blanket?"],
				["hero", "Hero", "Prints. Deep ones. She was carrying something heavy, and carrying it carefully. A bear's nose would help here."],
			])
		1:
			await DialogueBox.say(level, [
				["hero", "Hero", "She came into the village. At night, right between the houses. She walked past everyone."],
				["hero", "Hero", "And she didn't touch anybody. She stood at this window. For a long time."],
				["hero", "Hero", "A child's shirt was drying here. Now there's only the clothes-peg."],
			])
		2:
			await _the_one_who_ran()
	data()["clue"] = i + 1
	AudioManager.play_sfx("star")
	GameState.save_progress()
	level._site_changed()
	_busy = false

func _the_one_who_ran() -> void:
	if level.player.current_form.form_id != "human":
		level.player.request_transformation_by_id("human")
		await level._wait(0.5)
	# two of her pack watch from afar and leave
	var pack: Array = []
	for x in [150.0, 196.0]:
		var a := AnimatedSprite2D.new()
		a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		a.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/wolf", Vector2i(52, 34), {"idle": {"frames": 4, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 13.0, "loop": true}})
		a.position = Vector2(CLUES[2].x + x, WorldLevel.ground_at(CLUES[2].x + x) - 16.0)
		a.flip_h = true
		a.modulate.a = 0.0
		level.add_child(a)
		a.play("idle")
		create_tween().tween_property(a, "modulate:a", 1.0, 0.6)
		pack.append(a)
	level.player.story_anim = "kneel"
	await DialogueBox.say(level, [
		["hero", "Hero", "The pedlar's husband. He was running. And he hit his head on this root."],
		["hero", "Hero", "Not a single tooth mark. She put a cloak over him. And flowers."],
		["hero", "Hero", "What are you..."],
	])
	level.player.story_anim = ""
	for a in pack:
		a.flip_h = false
		a.play("run")
		var tw := create_tween()
		tw.tween_property(a, "position:x", a.position.x + 200.0, 1.3)
		tw.parallel().tween_property(a, "modulate:a", 0.0, 0.5).set_delay(0.8)
		tw.tween_callback(a.queue_free)

## The smell itself: seen only by a beast
class Trail extends Node2D:
	var hunt: WolfHunt

	func _ready() -> void:
		z_index = 4
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m

	func _process(_delta: float) -> void:
		var p := hunt.level.player
		visible = WolfHunt.step_of() == 1 and WolfHunt.clue() > 0 and p != null and p.current_form != null and p.current_form.form_id != "human"
		if visible:
			queue_redraw()

	static func height(x: float) -> float:
		# over the ravines the road goes on planks
		return minf(WorldLevel.ground_at(x), 300.0) if x < 7450.0 and not (x > 7100.0 and x < 7300.0) else WorldLevel.ground_at(x)

	func _draw() -> void:
		var i := WolfHunt.clue()
		var x0: float = CLUES[i - 1].x
		var x1: float = CLUES[i].x
		var me := hunt.level.player.global_position.x
		var t := Time.get_ticks_msec() * 0.001
		var x := maxf(x0, floorf((me - 330.0) / 9.0) * 9.0)
		while x < minf(x1, me + 330.0):
			var y := height(x) - 12.0 - 7.0 * sin(x * 0.021 + 1.3) + 3.0 * sin(x * 0.05 - t * 2.4)
			var a := clampf(1.0 - absf(x - me) / 330.0, 0.0, 1.0) * (0.5 + 0.35 * sin(x * 0.03 - t * 4.0))
			a = minf(1.0, a * 1.5)
			draw_rect(Rect2(roundf(x) - 1.0, roundf(y) - 1.0, 8, 5), Color(0.3, 0.05, 0.12, a * 0.7))
			draw_rect(Rect2(roundf(x), roundf(y), 6, 3), Color(1.0, 0.36, 0.45, a))
			draw_rect(Rect2(roundf(x + 2.0), roundf(y - 6.0 + 2.0 * sin(t * 2.0 + x)), 3, 2), Color(1.0, 0.8, 0.75, a * 0.6))
			x += 9.0

# ------------------------------------------------------------------ the den

func _process(_delta: float) -> void:
	var p := level.player
	if p == null or _busy:
		return
	var s := step_of()
	if s == 1 and level.ui:
		level.ui.quest6 = errand()       # another word for a man and for a beast
	if (s == 1 and clue() >= 1 or s == 2) and _fight == 0 and DEN.grow_individual(-70, -40, 0, 20).has_point(p.global_position) and p.is_on_floor() and not PlayerInput.locked:
		_enter_den()
	elif _fight == 1 and boss != null and is_instance_valid(boss) and boss.is_dead and p.is_on_floor():
		_fight = 2
		_after_fight()

func _enter_den() -> void:
	_busy = true
	var p := level.player
	p.velocity.x = 0.0
	if step_of() == 1:
		_set_step(2)
	PlayerInput.locked = true
	if not _met:
		_met = true
		p.focus_camera_on(Vector2(NEST_X - 60.0, 480), 9.0)
		await level._wait(0.7)
		await DialogueBox.say(level, [
			["pedlar", "Pedlar", "Shh! He's only just fallen asleep!"],
			["hero", "Hero", "You're alive! Where's the beast? I'll take you out of here."],
			["pilgrim", "Pilgrim", "Quietly, son. She went for water. She always comes back."],
			["hero", "Hero", "She?"],
		])
		p._cam_focus_timer = 0.0
	PlayerInput.locked = true
	AudioManager.play_sfx("yeti_roar")
	p.trigger_screen_shake(6.0, 0.6)
	await level._wait(0.8)
	_gate = CampProps._body(Vector2(16, 260), false)
	_gate.position = Vector2(7612, 460)
	level.add_child(_gate)
	boss = WolfBoss.new()
	boss.current_health = _left
	boss.arena_left = DEN.position.x
	boss.arena_right = NEST_X - 70.0
	boss.floor_y = FLOOR
	boss.facing = 1.0
	boss.position = Vector2(7664, 420)
	level.add_child(boss)
	boss.howled.connect(_call_pack)
	boss.show_bar()
	_fight = 1
	PlayerInput.locked = false
	_busy = false

func _call_pack() -> void:
	for x in [7650.0, 7690.0]:
		var f := Foe.create("wolf")
		f.position = Vector2(x, 420.0)
		f.tame = false
		level.add_child(f)
		_helpers.append(f)

func reset() -> void:
	if boss != null and is_instance_valid(boss):
		if _fight == 1 and not boss.is_dead:
			_left = mini(boss.max_health, boss.current_health + 16)      # she rests a little too
			boss.hud_call("hide_boss_bar", [])
		boss.queue_free()
	boss = null
	_open_gate()
	if _fight != 2:
		_fight = 0

func _open_gate() -> void:
	for f in _helpers:
		if is_instance_valid(f):
			f.queue_free()
	_helpers.clear()
	if _gate != null and is_instance_valid(_gate):
		_gate.queue_free()
	_gate = null

func _after_fight() -> void:
	_busy = true
	var p := level.player
	PlayerInput.locked = true
	p.velocity.x = 0.0
	boss.play("lie")
	for f in _helpers:
		if is_instance_valid(f) and not f.is_dead:
			f.asleep = true
	if p.current_form.form_id != "human":
		p.request_transformation_by_id("human")
	await level._wait(1.0)
	# the cub runs to her and turns into a child
	var side := signf(p.global_position.x - boss.global_position.x)
	if side == 0.0:
		side = 1.0
	var spot := boss.global_position.x + side * 34.0
	if absf(p.global_position.x - spot) < 34.0:
		p.global_position.x = clampf(spot + side * 44.0, 7650.0, NEST_X - 90.0)
	p.facing_direction = -side
	p.update_facing_visuals()
	p.focus_camera_on(Vector2(spot, 480), 30.0)
	cub.play("run")
	cub.flip_h = spot < cub.position.x
	cub.z_index = 2
	await create_tween().tween_property(cub, "position:x", spot, absf(cub.position.x - spot) / 210.0).finished
	cub.play("idle")
	cub.flip_h = side < 0.0
	await level._wait(0.7)
	AudioManager.play_sfx("transform_first")
	ParticleBurst.spawn_at(level, cub.position, 26, Color("9fe0ff"), Color.WHITE, 30.0, 130.0, 0.8, 3, 0.0)
	cub.visible = false
	_make_child(spot, FLOOR, side < 0.0, [])
	child.z_index = 2
	await level._wait(0.8)
	await DialogueBox.say(level, [
		["wolfchild", "Child", "Don't."],
		["hero", "Hero", "He... he's a child. And the mark on his arm. Like mine."],
		["pilgrim", "Pilgrim", "In the morning he's a cub, in the evening a boy. When he's a boy he's cold, he cries and he won't eat raw meat. And she doesn't know what to do with him."],
		["pedlar", "Pedlar", "So she brought us. To help. She sat by the door and listened to me singing to him."],
		["pedlar", "Pedlar", "My husband didn't understand. He ran. I shouted to him... She didn't bite him. But if it weren't for her, he'd be alive."],
		["hero", "Hero", "And his father?"],
		["pilgrim", "Pilgrim", "A man, it seems. The boy says he went away and left him this little stone. Hasn't come back."],
	])
	var a: int = await ChoiceBox.ask(level, "The she-wolf can't get up. She's looking at you.", ["Finish her. A man is dead because of her.", "Put the weapon away and breathe with her."])
	PlayerInput.locked = true
	if a == 0:
		await _kill()
	else:
		await _calm()
	p._cam_focus_timer = 0.0
	_open_gate()
	_fight = 0
	await level.smith._veiled(func():
		if boss != null and is_instance_valid(boss):
			boss.queue_free()
		boss = null
		_set_step(3)
		place()
		if choice() == "kill":
			level.smith._move_hero(5560.0))
	PlayerInput.locked = false
	_busy = false
	level._site_changed()

func _calm() -> void:
	var g := RhythmGame.play(level, "Breathe together", "breath")
	await g.finished
	PlayerInput.locked = true
	data()["choice"] = "calm"
	ParticleBurst.spawn_at(level, boss.global_position, 24, Color("9fe0ff"), Color("ffe9a0"), 20.0, 90.0, 1.2, 3, -30.0)
	AudioManager.play_sfx("star")
	await level._wait(0.6)
	await DialogueBox.say(level, [
		["wolfchild", "Child", "She says you smell of bear. And of soup."],
		["hero", "Hero", "Tell her nobody will take you away. And that she can come for soup too. Only without stealing."],
		["wolfchild", "Child", "She says: all right. And she says: the road is yours now. Ours won't touch you."],
		["wolfchild", "Child", "Here. Papa said it's for somebody good. Papa said: he'll come and he won't hit."],
		["hero", "Hero", "I did hit."],
		["wolfchild", "Child", "But then you stopped."],
	])
	_got_shard()

func _kill() -> void:
	data()["choice"] = "kill"
	child.flip_h = not child.flip_h
	child.play("sit")
	var veil := level.friend._veil()
	veil.color = Color(0.2, 0.0, 0.03, 0.0)
	await create_tween().tween_property(veil, "color:a", 1.0, 0.7).finished
	AudioManager.play_sfx("bear_smash")
	boss.visible = false
	await level._wait(1.2)
	await create_tween().tween_property(veil, "color:a", 0.0, 1.2).finished
	veil.get_parent().queue_free()
	await DialogueBox.say(level, [
		["wolfchild", "Child", "..."],
		["pedlar", "Pedlar", "Come here. Come here, little one. Don't look."],
		["hero", "Hero", "He took the cord off himself. He put it on the ground in front of me and stepped back."],
		["pilgrim", "Pilgrim", "Take it, son. You came for it, didn't you?"],
		["hero", "Hero", "Outside, in the forest, somebody howled. Then somebody else. Then everyone."],
	])
	_got_shard()

func _got_shard() -> void:
	var s := CampProps.picture("pendant_shard", level.player.global_position + Vector2(0, -40), 10)
	level.add_child(s)
	var tw := create_tween()
	tw.tween_property(s, "position:y", s.position.y - 16.0, 1.2)
	tw.tween_property(s, "modulate:a", 0.0, 0.4)
	tw.tween_callback(s.queue_free)
	AudioManager.play_sfx("achievement")
	level.player._show_feedback(tr("A shard of the pendant: 1 of 3"), Color(1.0, 0.7, 0.6))

func _visit() -> void:
	_busy = true
	var p := level.player
	p.velocity = Vector2.ZERO
	p.story_anim = "kneel"
	PlayerInput.locked = true
	await level._wait(1.2)
	p.heal_full()
	AudioManager.play_sfx("checkpoint")
	p._show_feedback(tr("Warm. She breathes slowly"), Color(0.8, 0.95, 1.0))
	await level._wait(1.0)
	p.story_anim = ""
	PlayerInput.locked = false
	_busy = false
