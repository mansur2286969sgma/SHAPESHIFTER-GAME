class_name SkyGuest
extends Node

## The man with white wings. How the hero learns to heal, hides a stranger and can't yet fly.
##   0 nothing yet
##   1 the guide's lesson: three herbs near the village
##   2 the salve is made; next morning something falls into the forest
##   3 the winged man is saved and lies in the village; the serum needs three rare herbs
##   4 all three are found: bring them home
##   5 black wings came and left (alone, or with the guide); the hero could not become a bird
##   6 the serum works: ready to fly
##   7 it is over: he stayed in the sky, the hero can be an eagle
## GameState.world.friends.birdman = {step, day, items, hide, taken}

const LESSON := {"mint": Vector2(6015, 300), "redleaf": Vector2(4640, 300), "plantain": Vector2(5740, 300)}
const RARE := {"sunflower": Vector2(200, -640), "moonshroom": Vector2(2620, 520), "searoot": Vector2(15360, 580)}
const HINTS := {"sunflower": "on the top of the mountain", "moonshroom": "in the dark cave under the ruins", "searoot": "at the bottom of the sea"}
const FELL := Vector2(7200, 330)
const BED := 5556.0
const FLY := {"idle": {"frames": 4, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 12.0, "loop": true}, "fly": {"frames": 6, "fps": 10.0, "loop": true}, "windup": {"frames": 3, "fps": 8.0, "loop": false},
	"attack": {"frames": 4, "fps": 14.0, "loop": false}, "dive": {"frames": 2, "fps": 8.0, "loop": true}, "hurt": {"frames": 3, "fps": 8.0, "loop": false}, "kneel": {"frames": 4, "fps": 4.0, "loop": true}, "cast": {"frames": 4, "fps": 7.0, "loop": true}, "grab": {"frames": 2, "fps": 6.0, "loop": true}}

var level: WorldLevel
var man: AnimatedSprite2D           # lying in the village
var bird: AnimatedSprite2D          # fighting in the forest
var _wolves: Array = []
var _fight := 0
var _busy := false
var _hit := 0.0

static func make(lv: WorldLevel) -> SkyGuest:
	var s := SkyGuest.new()
	s.level = lv
	return s

static func data() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("birdman") is Dictionary:
		f["birdman"] = {"step": 0, "day": 0, "items": [], "hide": 0, "taken": false}
	return f["birdman"]

static func step_of() -> int:
	return int(data().get("step", 0))

static func guide_taken() -> bool:
	return bool(data().get("taken", false)) and step_of() in [5, 6]

## A winged man as a picture (feet at y)
static func flyer(id: String, at: Vector2, anim := "idle") -> AnimatedSprite2D:
	var a := AnimatedSprite2D.new()
	a.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/" + id, Vector2i(152, 104), FLY)
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a.position = at - Vector2(0, 51)
	a.z_index = 1
	a.play(anim)
	return a

func _set_step(n: int) -> void:
	data()["step"] = n
	data()["day"] = int(GameState.world["day"])
	GameState.save_progress()
	level._site_changed()

func _today() -> bool:
	return int(data()["day"]) >= int(GameState.world["day"])

func _ready() -> void:
	man = level._person("birdman_white", BED, 300.0, "kneel")
	man.flip_h = true
	level.add_child(StoryTalk.make(level, man, [], _ask))
	bird = flyer("birdman_white", FELL)
	bird.visible = false
	level.add_child(bird)
	_put_herbs()
	_look()

func _look() -> void:
	man.visible = step_of() in [3, 4, 5, 6]
	man.play("idle" if step_of() == 6 else "kneel")
	for c in level.get_children():
		if c is StoryTalk and c.who == man:
			c.enabled = man.visible
		if c is StoryTalk and c.who == level._people.get("guide"):
			c.enabled = not guide_taken()
	level._people["guide"].visible = not guide_taken()

func errand() -> String:
	match step_of():
		0: return "The guide wants to teach you something" if _can_begin() else ""
		1, 3:
			var list: Dictionary = LESSON if step_of() == 1 else RARE
			for id in list:
				if not id in data()["items"]:
					var where: String = tr("near the village") if step_of() == 1 else tr(HINTS[id])
					return tr("Find: %s, %s") % [tr(BrewGame.HERBS[id]["name"]), where]
			return "Bring the herbs to the guide" if step_of() == 1 else "Bring the herbs to the village"
		2: return "" if _today() else "Something fell from the sky into the boar forest"
		4: return "Bring the herbs to the village"
		5: return "Make the serum: talk to the winged man"
		6: return "Fly to the sky with the winged man"
	return ""

func _can_begin() -> bool:
	return int(GameState.world["carpenter"]) == 1 and not GameState.world["built"].is_empty() and BearFriend.step_of() != 0

# ------------------------------------------------------------------ herbs

func _put_herbs() -> void:
	var list: Dictionary = {1: LESSON, 3: RARE}.get(step_of(), {})
	for id in list:
		if not id in data()["items"]:
			_put(id, list[id])

func _put(id: String, at: Vector2) -> void:
	var s := CampProps.picture("herb_" + id, at + Vector2(0, -14), 1)
	level.add_child(s)
	if Settings.lighting:
		Lighting.add_light(s, BrewGame.COLORS[BrewGame.HERBS[id]["kind"]], 0.6, 0.6)
	var spot := WorldSpot.make(at, "[E] pick the herb", Callable(), Callable(), 40.0)
	spot.act = func():
		data()["items"].append(id)
		AudioManager.play_sfx("star")
		level.player._show_feedback("%s: %s" % [tr(BrewGame.HERBS[id]["name"]), tr({"cools": "cools the fingers", "warms": "warms the palm", "binds": "sticks to the hand"}[BrewGame.HERBS[id]["kind"]])], BrewGame.COLORS[BrewGame.HERBS[id]["kind"]])
		s.queue_free()
		spot.queue_free()
		if step_of() == 3 and RARE.keys().all(func(q): return q in data()["items"]):
			_set_step(4)
		GameState.save_progress()
		level._site_changed()
	level.add_child(spot)

# ------------------------------------------------------------------ the guide

## True = the guide spoke about herbs, no other talk now
func guide_talk() -> bool:
	match step_of():
		0:
			if not _can_begin():
				return false
			await DialogueBox.say(level, [
				["guide", "Guide", "You come back scratched every time, boy. One day I won't be near."],
				["guide", "Guide", "I'll teach you what my grandmother taught me. Three herbs. They all grow by the village."],
				["guide", "Guide", "Mint cools. Redleaf warms. Plantain binds. Bring one of each."],
			])
			_set_step(1)
			_put_herbs()
			return true
		1:
			if LESSON.keys().any(func(q): return not q in data()["items"]):
				return false
			await DialogueBox.say(level, [
				["guide", "Guide", "Good. Now remember, boy, it's always the same, with any herb in the world:"],
				["guide", "Guide", "First what cools, so the wound stops shouting. Then what warms, so the blood wakes up. And last what binds."],
				["guide", "Guide", "And don't let the fire run away. Come on, I'll be next to you."],
			])
			var g := BrewGame.play(level, ["plantain", "mint", "redleaf"], true)
			await g.finished
			level.player.heal_full()
			await DialogueBox.say(level, [
				["guide", "Guide", "It smells right! Now you're a healer. A small one."],
				["hero", "Hero", "Cools, warms, binds."],
				["guide", "Guide", "Cools, warms, binds. Even if you forget my name, remember that."],
			])
			data()["items"] = []
			_set_step(2)
			return true
	return false

# ------------------------------------------------------------------ the forest

func _physics_process(delta: float) -> void:
	if _busy or step_of() != 2 or _today():
		return
	var p := level.player
	var d := absf(p.global_position.x - FELL.x)
	if _fight == 0 and d < 360.0 and p.global_position.y > 60.0:
		_begin_fight()
	elif _fight == 1:
		_fight_tick(delta)
		if _wolves.all(func(w): return not is_instance_valid(w) or w.is_dead):
			if d < 100.0 and p.is_on_floor():
				_saved()
		elif d > 1000.0:
			for w in _wolves:
				if is_instance_valid(w):
					w.queue_free()
			_wolves.clear()
			bird.visible = false
			_fight = 0

func _begin_fight() -> void:
	_fight = 1
	bird.visible = true
	bird.position = FELL - Vector2(0, 51)
	bird.play("windup")
	for x in [-120.0, -70.0, 76.0, 124.0]:
		var w := Foe.create("wolf")
		w.position = Vector2(FELL.x + x, WorldLevel.ground_at(FELL.x + x) - Foe.KINDS["wolf"]["size"].y * 0.5 - 1.0)
		level.add_child(w)
		_wolves.append(w)
	level.player.focus_camera_on(FELL + Vector2(0, -50), 1.4)
	level.player._show_feedback(tr("A man... with wings!"), Color(1.0, 0.95, 0.8))
	AudioManager.play_sfx("bird_dive")
	for i in 5:
		ParticleBurst.spawn_at(level, FELL + Vector2(randf_range(-40, 40), -60), 5, Color("f4f1e6"), Color("c8d0dc"), 10.0, 60.0, 1.2, 3, 30.0)

## He holds them off, but badly
func _fight_tick(delta: float) -> void:
	_hit -= delta
	var near: Foe = null
	for w in _wolves:
		if is_instance_valid(w) and not w.is_dead and (near == null or absf(w.global_position.x - FELL.x) < absf(near.global_position.x - FELL.x)):
			near = w
	if near == null:
		bird.play("kneel")
		return
	bird.flip_h = near.global_position.x < FELL.x
	if _hit <= 0.0:
		_hit = randf_range(1.1, 1.7)
		if absf(near.global_position.x - FELL.x) < 70.0 and randf() < 0.55:
			bird.play("attack")
			near.take_damage(1, "Wing")
			ParticleBurst.spawn_at(level, near.global_position, 6, Color("f4f1e6"), Color.WHITE, 30.0, 110.0, 0.4, 3, 40.0)
		else:
			bird.play("hurt")
	elif not bird.is_playing():
		bird.play("windup" if randf() < 0.5 else "idle")

func _saved() -> void:
	_busy = true
	_fight = 2
	PlayerInput.locked = true
	var p := level.player
	p.velocity.x = 0.0
	if p.current_form.form_id != "human":
		p.request_transformation_by_id("human")
	bird.play("kneel")
	p.facing_direction = signf(FELL.x - p.global_position.x)
	p.update_facing_visuals()
	bird.flip_h = p.global_position.x < FELL.x
	await level._wait(0.8)
	await DialogueBox.say(level, [
		["birdman_white", "White-Winged", "Don't... come closer. I'm still... dangerous."],
		["hero", "Hero", "You can't stand up. What are you?"],
		["birdman_white", "White-Winged", "I'm from up there. From the islands. We don't come down here. I didn't come down. I was thrown."],
		["hero", "Hero", "By whom?"],
		["birdman_white", "White-Winged", "Black wings. He was the strongest of us. We fought, and I lost. Now he rules there. And he's looking for me."],
		["hero", "Hero", "Cools, warms, binds... Hold on. I know a man."],
	])
	PlayerInput.locked = true
	var veil := level.friend._veil()
	await create_tween().tween_property(veil, "color:a", 1.0, 0.8).finished
	bird.visible = false
	level._clear_foes()
	data()["items"] = []
	_set_step(3)
	_look()
	_put_herbs()
	p.global_position = Vector2(BED - 60.0, 276.0)
	p.facing_direction = 1.0
	p.update_facing_visuals()
	p.camera.reset_smoothing()
	await create_tween().tween_property(veil, "color:a", 0.0, 0.8).finished
	veil.get_parent().queue_free()
	await DialogueBox.say(level, [
		["guide", "Guide", "Wings. Real ones. All my life I thought I'd seen everything."],
		["guide", "Guide", "The salve will hold him, but the wound is deep. He needs a serum. The same three, only stronger."],
		["guide", "Guide", "What cools grows in the dark cave. What warms grows on the very top of the mountain. What binds, at the bottom of the sea."],
		["daughter", "Warrior's Daughter", "And if that black one comes here?"],
		["guide", "Guide", "Then we'll talk to him. People talk first."],
	])
	_busy = false

# ------------------------------------------------------------------ the village

func _ask() -> void:
	if _busy or PlayerInput.locked or level._busy:
		return
	match step_of():
		3: await DialogueBox.say(level, [["birdman_white", "White-Winged", "You smell of earth and smoke here. It's... not bad. Warm."], ["birdman_white", "White-Winged", "Up there everything smells of nothing."]])
		4: await _black_wings()
		5: await _serum()
		6: await _fly()

## Black wings over the village: where to hide him, what to answer
func _black_wings() -> void:
	_busy = true
	PlayerInput.locked = true
	await DialogueBox.say(level, [
		["hero", "Hero", "I have everything. Now we'll..."],
		["woman", "Townswoman", "There! Over the forest! Black wings!"],
		["birdman_white", "White-Winged", "It's him. Let me go, he'll burn everything here because of me."],
		["guide", "Guide", "Nobody gives up a guest. Hide him, boy. Quickly!"],
	])
	var hide: int = await ChoiceBox.ask(level, "Where to hide him?", ["In the cellar, behind the barrels", "Under the hay in the broken cart", "In the tent, under a blanket"])
	data()["hide"] = hide
	PlayerInput.locked = true
	man.visible = false
	AudioManager.play_sfx("gate_open")
	var black := flyer("birdman_black", Vector2(BED + 420.0, 60.0), "fly")
	black.flip_h = true
	level.add_child(black)
	AudioManager.play_sfx("bird_dive")
	level.player.focus_camera_on(Vector2(BED + 40.0, 220.0), 2.6)
	level.player.facing_direction = 1.0
	level.player.update_facing_visuals()
	await create_tween().tween_property(black, "position", Vector2(BED + 74.0, 249.0), 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).finished
	black.play("idle")
	level.player.trigger_screen_shake(4.0, 0.25)
	AudioManager.play_sfx("land")
	var doubt := [0, 1, 2][hide] as int
	await DialogueBox.say(level, [["birdman_black", "Black-Winged", "Earth people. How low you live."], ["birdman_black", "Black-Winged", "One of ours fell somewhere here. White wings. Did you see him?"]])
	var a: int = await ChoiceBox.ask(level, "Did you see him?", ["Something fell beyond the mountain. In the west.", "No. Who are you?", "Even if I did, I wouldn't tell you."])
	doubt += [0, 1, 3][a]
	await DialogueBox.say(level, [["birdman_black", "Black-Winged", ["In the west... The wind was from there. Perhaps.", "I ask the questions here.", "Brave. The brave ones break louder."][a]], ["birdman_black", "Black-Winged", "And these white feathers by the tent. Whose are they?"]])
	var b: int = await ChoiceBox.ask(level, "And these white feathers?", ["What feathers? I don't know.", "A goose. We had it yesterday. With soup.", "He was here. He flew away at dawn."])
	doubt += [2, 0, 1][b]
	await DialogueBox.say(level, [["birdman_black", "Black-Winged", ["You look away when you lie.", "A goose... You eat those who fly?! Savages.", "At dawn. With a wing like that? Hm."][b]], ["birdman_black", "Black-Winged", "Last question. Why is your heart beating so fast?"]])
	var c: int = await ChoiceBox.ask(level, "Why is your heart beating so fast?", ["I've never seen anyone with wings.", "Because I'm getting angry.", "It's not mine. It's the bear's."])
	doubt += [0, 2, 1][c]
	if doubt >= 3:
		await _taken(black)
	else:
		await _leaves(black)
	data()["taken"] = doubt >= 3
	black.queue_free()
	man.visible = true
	_set_step(5)
	_look()
	await _cannot_fly(doubt >= 3)
	_busy = false

func _leaves(black: AnimatedSprite2D) -> void:
	await DialogueBox.say(level, [
		["birdman_black", "Black-Winged", "Fear. An honest answer. There's nothing for me here."],
		["birdman_black", "Black-Winged", "If he crawls to you, tell him: his people are alive as long as he's down here. If he comes back, I'll start with the youngest."],
	])
	PlayerInput.locked = true
	black.play("fly")
	AudioManager.play_sfx("bird_dive")
	await create_tween().tween_property(black, "position", Vector2(BED - 420.0, -80.0), 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).finished
	await DialogueBox.say(level, [
		["guide", "Guide", "He believed it. My knees didn't."],
		["birdman_white", "White-Winged", "I heard everything. The youngest... He will do it. I have to go back. Now."],
		["guide", "Guide", "With that wing? You'll get as far as the fence."],
	])

func _taken(black: AnimatedSprite2D) -> void:
	await DialogueBox.say(level, [["birdman_black", "Black-Winged", "You're lying. He's here. Then I'll take someone too. And we'll exchange."]])
	PlayerInput.locked = true
	var girl: AnimatedSprite2D = level._people["daughter"]
	# he goes for the girl, and gets it in the teeth
	black.play("run")
	black.flip_h = false
	await create_tween().tween_property(black, "position:x", girl.position.x - 44.0, 0.9).finished
	black.play("windup")
	await level._wait(0.35)
	girl.flip_h = true
	girl.position.y = 277.0
	girl.play("talk")
	AudioManager.play_sfx("bear_smash")
	black.play("hurt")
	level.player.trigger_screen_shake(5.0, 0.25)
	ParticleBurst.spawn_at(level, black.position + Vector2(20, 10), 14, Color("34303f"), Color("6a5f86"), 40.0, 160.0, 0.6, 3, 80.0)
	await create_tween().tween_property(black, "position:x", girl.position.x - 130.0, 0.35).finished
	await DialogueBox.say(level, [
		["daughter", "Warrior's Daughter", "I've been stolen once already. That's enough for me!"],
		["birdman_black", "Black-Winged", "This one has claws. Then another."],
		["guide", "Guide", "Leave the young ones. Take me. I'm light."],
		["hero", "Hero", "No!"],
	])
	PlayerInput.locked = true
	var old: AnimatedSprite2D = level._people["guide"]
	old.play("walk")
	old.flip_h = false
	old.position.y = 277.0
	await create_tween().tween_property(old, "position:x", black.position.x - 26.0, 1.3).finished
	old.play("idle")
	black.play("grab")
	black.flip_h = true
	await level._wait(0.4)
	AudioManager.play_sfx("bird_dive")
	var up := create_tween().set_parallel()
	up.tween_property(black, "position", Vector2(BED + 260.0, -120.0), 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	up.tween_property(old, "position", Vector2(BED + 234.0, -92.0), 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await up.finished
	girl.position.y = 284.0
	girl.play("sit")
	old.visible = false
	old.position = Vector2(5225, 284)
	old.flip_h = false
	old.play("sit")
	await DialogueBox.say(level, [
		["birdman_white", "White-Winged", "He gave himself up. For me. He doesn't even know my name."],
		["daughter", "Warrior's Daughter", "He'd do it for anyone. That's the kind of man he is. What do we do?"],
	])

## The hero wants to become a bird, and can't
func _cannot_fly(taken: bool) -> void:
	PlayerInput.locked = true
	var p := level.player
	await DialogueBox.say(level, [["hero", "Hero", "I have wings! I'll catch up with him!" if taken else "I have wings. I'll go up there myself."]])
	PlayerInput.locked = true
	p.set_physics_process(false)
	var y := p.global_position.y
	for i in 2:
		p.anim_sprite.play("jump")
		AudioManager.play_sfx("transform_first")
		var h := 90.0 if i == 0 else 60.0
		await create_tween().tween_property(p, "global_position:y", y - h, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).finished
		ParticleBurst.spawn_at(level, p.global_position, 22, Color("b07a48"), Color("7df0ff"), 40.0, 170.0, 0.6, 3, 40.0)
		p.anim_sprite.play("glide")
		p.anim_sprite.modulate = Color(1.8, 1.6, 1.2)
		await level._wait(0.35)
		p.anim_sprite.modulate = Color.WHITE
		p.anim_sprite.play("fall")
		await create_tween().tween_property(p, "global_position:y", y, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).finished
		p.anim_sprite.play("land")
		AudioManager.play_sfx("wall_break")
		p.trigger_screen_shake(4.0, 0.2)
		await level._wait(0.5)
	p.set_physics_process(true)
	await DialogueBox.say(level, [
		["hero", "Hero", "It doesn't work. I feel it, it's right here. And I fall."],
		["birdman_white", "White-Winged", "You put wings on. But you hold on to the ground with both hands."],
		["birdman_white", "White-Winged", "An eagle isn't one who holds himself in the air. An eagle is one who isn't afraid to let go."],
		["hero", "Hero", "Then first I'll put you on your feet. And you'll carry us both."],
	])

func _serum() -> void:
	_busy = true
	var alone := guide_taken()
	await DialogueBox.say(level, [["birdman_white", "White-Winged", "Do you know how to make it? The old man isn't here."] if alone else ["guide", "Guide", "No, boy. You do it. I'll just stand here and keep quiet. It'll be hard for me."], ["hero", "Hero", "He taught me. I remember." if alone else "I remember. I think."]])
	var g := BrewGame.play(level, ["searoot", "sunflower", "moonshroom"], false)
	var bad: int = await g.finished
	man.play("idle")
	ParticleBurst.spawn_at(level, man.position, 26, Color("fff2b0"), Color.WHITE, 30.0, 120.0, 0.9, 3, -30.0)
	AudioManager.play_sfx("star")
	await DialogueBox.say(level, [
		["birdman_white", "White-Winged", "It's... hot. And cold. And it holds! The wing holds!"],
		["hero", "Hero", "Cools, warms, binds." if bad == 0 else "Cools, warms, binds. I got it. Not at once, but I got it."],
		["birdman_white", "White-Winged", "Nobody has carried a man to the islands before. Tell me when you're ready. And don't look down."],
	])
	data()["items"] = []
	_set_step(6)
	_look()
	_busy = false

func _fly() -> void:
	var go: int = await ChoiceBox.ask(level, "Fly to the islands now?", ["Let's fly", "Not yet, I'll get ready"])
	PlayerInput.locked = false
	if go != 0:
		return
	_busy = true
	PlayerInput.locked = true
	GameState.save_progress()
	var p := level.player
	man.visible = false
	var white := flyer("birdman_white", Vector2(BED, 300.0), "windup")
	level.add_child(white)
	await level._wait(0.4)
	white.play("fly")
	white.position = p.global_position + Vector2(-4, -58)
	p.set_physics_process(false)
	p.anim_sprite.play("hang")
	AudioManager.play_sfx("bird_dive")
	var tw := create_tween().set_parallel()
	tw.tween_property(p, "global_position", p.global_position + Vector2(260, -420), 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(white, "position", white.position + Vector2(260, -420), 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	level.go_to_stage("demo_sky")
