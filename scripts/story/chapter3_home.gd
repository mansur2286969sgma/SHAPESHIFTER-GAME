class_name Chapter3Home
extends StoryLevel

## Home again. The village is being rebuilt, the old warrior meets his daughter and teaches the
## hero (and the bear man beside him) to hold the beast. Two lessons, then the third one inside.

const YARD_L := 1640.0
const YARD_R := 2140.0
const STRAW := [1770.0, 1850.0, 1950.0, 2030.0]
const FIRE_X := 960.0
## The hero is taught up to here; the last part he wins inside himself
const TAUGHT := 0.5

var _guide: AnimatedSprite2D
var _woman: AnimatedSprite2D
var _wizard: AnimatedSprite2D
var _villager: AnimatedSprite2D
var _bear_man: AnimatedSprite2D
var _trainer: AnimatedSprite2D
var _girl: AnimatedSprite2D
var _cat: AnimatedSprite2D
var _train_talk: StoryTalk
var _straws: Array = []
var _busy := false
var _met := false
var lesson := 0              # 0 none, 1 out and back in time, 2 hold it
var _tries := 0
var _failed := false
var _held := false

func _setup() -> void:
	level_id = "chapter3_home"
	stage = "chapter3_home"
	time = "day"
	level_end = 2260.0
	solids = [
		[Vector2(-60, -500), Vector2(0, 380), false],
		[Vector2(0, 300), Vector2(2260, 380), false],
		[Vector2(2200, 262), Vector2(2260, 380), false],
		[Vector2(2260, -500), Vector2(2320, 380), false],
	]
	# arrival, the yard, after the first lesson
	spawns = [Vector2(110, 270), Vector2(1590, 270), Vector2(1700, 270)]

func _build_checkpoints() -> void: pass

func _decorate() -> void:
	_prop("village_house_burnt", 330.0, 300.0)
	_prop("village_house", 640.0, 300.0).z_index = -6
	# the first house is nearly ready
	CampProps.planks(self, 545.0, 735.0, 238.0, 300.0)
	CampProps.planks(self, 590.0, 690.0, 188.0, 238.0)
	_prop("log_pile", 500.0, 300.0)
	_prop("log_pile", 770.0, 300.0)
	_prop("village_house_burnt", 1440.0, 300.0, true)
	for t in [["tent_home_0", 840.0, false], ["tent_home_1", 1090.0, true], ["tent_home_0", 1200.0, false], ["tent_home_1", 1560.0, true]]:
		_prop(t[0], t[1], 300.0, t[2])
	for q in [["washing", 1300.0], ["barrel", 1150.0], ["barrel", 780.0], ["crate", 1012.0], ["camp_table", 1030.0], ["broken_cart", 200.0], ["weapon_rack", 2110.0], ["log_pile", 2160.0]]:
		_prop(q[0], q[1], 300.0)
	for x in [560.0, 1240.0, 1625.0, 2145.0]:
		CampProps.lantern(self, x, 300.0)
	for x in [1690.0, 1786.0, 1882.0, 1978.0, 2074.0]:
		_prop("ring_fence", x, 300.0).z_index = -6
	_fire(FIRE_X, 300.0, 18.0, 14.0)
	_prop("camp_pot", FIRE_X, 300.0).z_index = -3
	for x in STRAW:
		var s := StrawMan.new()
		s.position = Vector2(x, 278)
		s.z_index = -2
		add_child(s)
		_straws.append(s)
	_guide = _person("guide", 900.0, 307.0, "sit")
	_wizard = _person("wizard_free", 1062.0, 307.0, "sit")
	_wizard.flip_h = true
	_woman = _person("woman", 1000.0, 300.0)
	_woman.flip_h = true
	_villager = _person("villager", 610.0, 238.0)
	_bear_man = _person("bear_man", 2088.0, 300.0)
	_bear_man.flip_h = true
	_trainer = _person("trainer", 940.0, 300.0)
	_trainer.flip_h = true
	_girl = _person("daughter", 84.0, 300.0)
	_cat = AnimatedSprite2D.new()
	_cat.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/cat", Vector2i(32, 26), {"sit": {"frames": 4, "fps": 2.0, "loop": true}, "run": {"frames": 6, "fps": 14.0, "loop": true}})
	_cat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cat.position = Vector2(1325, 288)
	_cat.play("sit")
	add_child(_cat)

func _begin() -> void:
	AudioManager.set_music_state("village")
	player.beast.always = true
	player.beast.broke_out.connect(_on_broke)
	player.beast.held_back.connect(_on_held)
	player.beast.calmed.connect(_on_calmed)
	add_child(StoryTalk.make(self, _guide, [
		[["guide", "Guide", "The first house has a roof again. Two more and we'll be living like kings."], ["guide", "Guide", "Go to the old warrior. He doesn't like to wait."]],
		[["guide", "Guide", "When I was young, I could carry a log like that myself. Two logs. Ask anyone."]],
	]))
	add_child(StoryTalk.make(self, _woman, [
		[["woman", "Townswoman", "People come out of the forest every day. Everyone gets a tent and a bowl of soup."]],
		[["woman", "Townswoman", "You're thin. Bring a boar next time, and there will be a real soup."]],
	]))
	add_child(StoryTalk.make(self, _wizard, [
		[["wizard_free", "Wizard", "My shoulder is healing. Don't look at me like that, I'm not angry."], ["wizard_free", "Wizard", "I keep trying to remember who gave me the pendant. A voice... and a smell of ash. Nothing more."]],
		[["wizard_free", "Wizard", "Without the pendant I can light a candle. On a good day, two."]],
	]))
	add_child(StoryTalk.make(self, _villager, [
		[["villager", "Townsman", "Don't stand under the scaffold! That is, on it. That is... just be careful."]],
	]))
	add_child(StoryTalk.make(self, _bear_man, [
		[["bear_man", "Bear Man", "They untied me. The old warrior said: \"A tied-up man learns nothing\"."], ["bear_man", "Bear Man", "I'm scared. But if you can do it, I'll try too."]],
		[["bear_man", "Bear Man", "At night I hear it breathing. Do you?"]],
	]))
	add_child(StoryTalk.make(self, _girl, [
		[["daughter", "Warrior's Daughter", "He made me hold a sword at five. Now he says I hold it wrong."]],
		[["daughter", "Warrior's Daughter", "If the beast gets out, I'll hit it on the nose. Father says that helps."]],
	]))
	add_child(StoryTalk.make(self, _cat, [[["hero", "Hero", "You again. And how did you get here before me?"]]]))
	_train_talk = StoryTalk.make(self, _trainer, [], _train)
	_train_talk.enabled = false
	add_child(_train_talk)
	if spawn_index == 0:
		_arrive.call_deferred()
	else:
		_met = true
		_to_yard(false)

# ------------------------------------------------------------------ coming home

func _arrive() -> void:
	PlayerInput.locked = true
	_girl.flip_h = false
	await _wait(0.9)
	await DialogueBox.say(self, [
		["daughter", "Warrior's Daughter", "So this is your village? I expected... more roofs."],
		["hero", "Hero", "There used to be more. Come on, someone is waiting for you."],
	])
	_hint("Go to the fire.", func(): return _busy or _met)

## She walks behind the hero until she sees her father
func _follow(delta: float) -> void:
	var want := player.global_position.x - player.facing_direction * 34.0
	var dx := want - _girl.position.x
	if absf(dx) > 14.0:
		_girl.flip_h = dx < 0.0
		_girl.position.x = move_toward(_girl.position.x, want, minf(320.0, 80.0 + absf(dx) * 4.0) * delta)
		if _girl.animation != &"walk":
			_girl.play("walk")
	elif _girl.animation != &"idle":
		_girl.play("idle")

func _walk(a: AnimatedSprite2D, x: float, speed := 95.0) -> Tween:
	var d := absf(x - a.position.x)
	a.flip_h = x < a.position.x
	a.play("walk")
	var tw := create_tween()
	tw.tween_property(a, "position:x", x, maxf(0.05, d / speed))
	tw.tween_callback(a.play.bind("idle"))
	return tw

func _meet() -> void:
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	player.facing_direction = 1.0
	player.update_facing_visuals()
	player.focus_camera_on(Vector2(860, 250), 3.2)
	_walk(_girl, 868.0, 170.0)
	await _walk(_trainer, 900.0, 90.0).finished
	_trainer.flip_h = true
	_girl.flip_h = false
	_trainer.play("talk")
	await DialogueBox.say(self, [
		["trainer", "Old Warrior", "..."],
		["daughter", "Warrior's Daughter", "Hello, Father. You've got thinner."],
		["trainer", "Old Warrior", "And you've got a file up your sleeve. Good girl."],
		["trainer", "Old Warrior", "Boy. Their commander let me go himself, white as chalk. What did you do to him?"],
		["hero", "Hero", "I asked politely."],
		["trainer", "Old Warrior", "A debt is a debt. I taught the king's guard, and I'll teach you. Yard's behind the tents. Don't be late."],
	])
	_met = true
	_busy = false
	GameState.set_story_checkpoint(1, stage)
	spawn_index = 1
	_to_yard(true)
	_hint("Look around the village: [E] near people. The old warrior is waiting in the yard.", func(): return player.global_position.x > 1560.0)

func _to_yard(walking: bool) -> void:
	if walking:
		_walk(_girl, 1662.0, 120.0)
		_walk(_trainer, 1700.0, 120.0).tween_callback(func(): _ready_to_train())
	else:
		_girl.position.x = 1662.0
		_trainer.position.x = 1700.0
		_ready_to_train()

func _ready_to_train() -> void:
	_trainer.flip_h = true
	_girl.flip_h = false
	_train_talk.enabled = true

# ------------------------------------------------------------------ lessons

func _train() -> void:
	if _busy or lesson != 0:
		return
	_busy = true
	_train_talk.enabled = false
	_clear_hints()
	player.heal_full()
	_trainer.play("talk")
	if spawn_index < 2:
		await DialogueBox.say(self, [
			["trainer", "Old Warrior", "Listen, both of you. The beast is not an enemy. It's a dog nobody has walked for a year."],
			["trainer", "Old Warrior", "Lesson one. Let it out, let it break the straw men. And call it back before it forgets who's in charge."],
			["bear_man", "Bear Man", "And if it doesn't come back?"],
			["trainer", "Old Warrior", "Then we'll buy new straw."],
		])
		_start_lesson(1)
	else:
		await _second_talk()
	_trainer.play("idle")
	_busy = false

func _start_lesson(n: int) -> void:
	lesson = n
	_tries = 0
	_failed = false
	_held = false
	_restore()
	player.beast.reset()
	player.current_stamina = player.max_stamina
	if player.global_position.x < YARD_L + 40.0:
		pass
	if n == 1:
		_hint("[Animal1]: become the Bear and break all four straw men. Then [Animal1] again: be a man before the red bar is full.", func(): return lesson != 1, true)
	else:
		_hint("[Animal1]: become the Bear. It will break loose. Press [Block] again and again!", func(): return lesson != 2 or player.beast.wild, true)

func _restore() -> void:
	for s in _straws:
		if s.is_dead or s.hp < StrawMan.HP:
			s.restore()

func _on_broke() -> void:
	if lesson == 1:
		_failed = true

func _on_held() -> void:
	if lesson == 2:
		_held = true

func _on_calmed() -> void:
	if lesson == 0:
		return
	_tries += 1
	player.beast.tired = 0.0
	_restore()
	player._show_feedback(tr("Old warrior: \"Too late! Again!\"" if lesson == 1 else "Old warrior: \"Harder! Again!\""), Color(1.0, 0.85, 0.5))
	_failed = false
	# every try teaches something
	GameState.train_bear(0.08, TAUGHT)

func _tick(delta: float) -> void:
	if not _met and not _busy:
		_follow(delta)
		if player.global_position.x > 790.0 and player.is_on_floor():
			_meet()
		return
	if _busy or lesson == 0:
		return
	var b := player.beast
	var human: bool = player.current_form.form_id == "human"
	if lesson == 1:
		if _straws.all(func(s): return s.is_dead) and human and not b.wild and not _failed:
			_first_done()
	elif lesson == 2:
		if player.current_form.form_id == "bear" and not b.wild and not _held:
			b.rage = minf(100.0, b.rage + 40.0 * delta)
			if _straws.all(func(s): return s.is_dead):
				_restore()
		if _held and not b.wild:
			_second_done()

func _first_done() -> void:
	_busy = true
	lesson = 0
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_clear_hints()
	GameState.train_bear(0.15, TAUGHT)
	AudioManager.play_sfx("star")
	GameState.set_story_checkpoint(2, stage)
	spawn_index = 2
	await _wait(0.6)
	_restore()
	await _bear_man_try(false)
	await _second_talk()
	_busy = false

## The bear man learns beside the hero
func _bear_man_try(well: bool) -> void:
	player.focus_camera_on(Vector2(2060, 250), 2.6)
	_bear_man.play("kneel")
	AudioManager.play_sfx("yeti_roar")
	for i in 5:
		_bear_man.modulate = Color(1.8, 0.7, 0.6) if i % 2 == 0 else Color.WHITE
		ParticleBurst.spawn_at(self, _bear_man.position, 5, Color(1.0, 0.4, 0.3) if not well else Color(0.5, 0.95, 1.0), Color.WHITE, 20.0, 80.0, 0.5, 2, -40.0)
		await _wait(0.28)
	_bear_man.modulate = Color.WHITE
	_bear_man.play("idle")
	if well:
		await DialogueBox.say(self, [["bear_man", "Bear Man", "It growled... and lay down. It lay down! Did you see that?"]])
	else:
		await DialogueBox.say(self, [["bear_man", "Bear Man", "It nearly got out. But I heard you all. Before, I never heard anyone."]])

func _second_talk() -> void:
	_trainer.play("talk")
	await DialogueBox.say(self, [
		["trainer", "Old Warrior", "Not bad. Lesson two is worse. This time you won't call it back in time."],
		["trainer", "Old Warrior", "Let it break loose. And when it does, don't be afraid and don't get angry. Just hold on."],
	])
	_trainer.play("idle")
	_start_lesson(2)

func _second_done() -> void:
	_busy = true
	lesson = 0
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_clear_hints()
	GameState.train_bear(0.2, TAUGHT)
	AudioManager.play_sfx("star")
	await _wait(0.9)
	if player.current_form.form_id != "human":
		player.apply_form(player.available_forms["human"], true)
		await _wait(0.5)
	PlayerInput.locked = true
	player.beast.reset()
	await _bear_man_try(true)
	_trainer.play("talk")
	await DialogueBox.say(self, [
		["trainer", "Old Warrior", "Your hands understand. Now the head."],
		["hero", "Hero", "What's in my head?"],
		["trainer", "Old Warrior", "Everything the beast eats. Fear, guilt, anger. As long as it's fed, it will come back stronger."],
		["trainer", "Old Warrior", "Sit down. Close your eyes. And don't run from what you see."],
	])
	PlayerInput.locked = true
	player.story_anim = "kneel"
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	var veil := ColorRect.new()
	veil.color = Color(0.49, 0.25, 0.48, 0.0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(veil)
	await create_tween().tween_property(veil, "color:a", 1.0, 1.8).finished
	player.story_anim = ""
	go_to_stage("chapter3_inner")
