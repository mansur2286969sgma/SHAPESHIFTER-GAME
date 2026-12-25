class_name Chapter3Camp
extends StoryLevel

## Night in the bandits' camp. The hero sneaks past the guards, the old warrior refuses to
## leave (they hold his daughter), a black cat with a mark gives the hero something he does
## not understand yet, a pitch-dark mine leads to the outpost and to a duel with the commander.

const MINE_L := 2130.0
const MINE_R := 2960.0
const ARENA_L := 3040.0
const ARENA_R := 3540.0
const TRAINER_X := 1240.0
const CAT_X := 2050.0
## [kind, route from, route to, ground, first look]
const GUARDS := [
	["rogue", 400.0, 610.0, 300.0, 1.0],
	["rogue", 770.0, 970.0, 300.0, -1.0],
	["archer", 905.0, 935.0, 176.0, -1.0],
	["brute", 1440.0, 1645.0, 300.0, 1.0],
	["rogue", 1600.0, 1640.0, 226.0, -1.0],
	["rogue", 1760.0, 1960.0, 300.0, -1.0],
	["rogue", 2690.0, 2880.0, 300.0, -1.0],
]
## [middle, tufts]
const GRASS := [[250.0, 2], [505.0, 1], [690.0, 1], [890.0, 2], [1090.0, 1], [1400.0, 1], [1560.0, 2], [1735.0, 1], [1870.0, 1]]

var _dark: Darkness
var _guards: Array = []
var _trainer: AnimatedSprite2D
var _cat: AnimatedSprite2D
var _boss: CaptainBoss
var _ring: Encounter
var _busy := false
var _said := {}
var _lamp: Array = [Vector2.ZERO, 74.0]
var _won := false

func _setup() -> void:
	level_id = "chapter3_camp"
	stage = "chapter3_camp"
	time = "night"
	level_end = 3600.0
	solids = [
		[Vector2(-60, -500), Vector2(0, 380), false],
		[Vector2(0, 300), Vector2(2400, 380), false],
		[Vector2(720, 236), Vector2(810, 248), true],         # scaffolds over the camp
		[Vector2(860, 176), Vector2(980, 188), true],
		[Vector2(1560, 226), Vector2(1680, 238), true],
		[Vector2(MINE_L, -420), Vector2(2470, 210), false],   # the hill with the mine
		[Vector2(2470, -420), Vector2(2640, 104), false],
		[Vector2(2640, -420), Vector2(MINE_R, 210), false],
		[Vector2(2400, 352), Vector2(2520, 420), false],      # a pit
		[Vector2(2520, 300), Vector2(3600, 380), false],
		[Vector2(2480, 236), Vector2(2540, 248), true],
		[Vector2(2560, 172), Vector2(2640, 184), true],       # a niche only a cat would see
		[Vector2(3600, -500), Vector2(3660, 380), false],
	]
	# start, after the trainer, after the cat, the duel
	spawns = [Vector2(80, 270), Vector2(1310, 270), Vector2(2085, 270), Vector2(2990, 270)]
	if GameState.story_stage == "chapter3_tower":
		stage = "chapter3_tower"
		GameState.story_checkpoint = 3
		_won = true

func _build_checkpoints() -> void: pass

func _decorate() -> void:
	for x in [330.0, 426.0, 1130.0, 2010.0, 3080.0, 3300.0, 3396.0]:
		_prop("palisade", x, 300.0).z_index = -6
	_prop("bandit_banner", 300.0, 300.0)
	_prop("bandit_banner", 3200.0, 300.0)
	for spec in [[620.0, false], [1050.0, true], [1340.0, false], [1800.0, true], [3460.0, true]]:
		_prop("tent", spec[0], 300.0, spec[1])
	for x in [180.0, 1480.0, 1900.0]:
		_prop("big_tree_night", x, 304.0).z_index = -7
	_prop("mine_gate", MINE_L + 6.0, 300.0).z_index = -5
	_mine_wall()
	_crates([[728.0, 1], [1010.0, 2], [1690.0, 2], [2590.0, 2]])
	_fire(1200.0, 300.0, 20.0, 22.0)
	for g in GRASS:
		add_child(HidingGrass.make(g[0], 301.0, g[1], time))
	_trainer = _person("trainer", TRAINER_X, 307.0, "idle")
	_trainer.position.y = 277.0
	_trainer.flip_h = true
	_cat = AnimatedSprite2D.new()
	_cat.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/cat", Vector2i(32, 26), {
		"sit": {"frames": 4, "fps": 3.0, "loop": true}, "run": {"frames": 6, "fps": 14.0, "loop": true}})
	_cat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cat.position = Vector2(CAT_X, 288)
	_cat.flip_h = true
	_cat.z_index = 1
	_cat.play("sit")
	_cat.visible = not GameState.has_ability("cat_eyes") and not _won
	add_child(_cat)
	if Settings.lighting and _cat.visible:
		Lighting.add_light(_cat, Color(0.45, 0.95, 1.0), 0.5, 0.3)
	add_child(WeaponChest.make("mine_niche", "greatsword", Vector2(2605, 172)))
	_ring = Encounter.new().setup(ARENA_L, ARENA_R, 300.0, [])
	_ring.is_cleared = true
	add_child(_ring)

## Rock behind the tunnel instead of the forest
func _mine_wall() -> void:
	var w := Sprite2D.new()
	w.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/mine_wall.png")
	w.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	w.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	w.region_enabled = true
	w.region_rect = Rect2(0, 0, MINE_R - MINE_L - 4.0, 300)
	w.centered = false
	w.position = Vector2(MINE_L + 2.0, 80)
	w.z_index = -6
	add_child(w)
	for x in [2270.0, 2370.0, 2700.0, 2800.0, 2900.0]:
		_prop("mine_support", x, 302.0).z_index = -5

## Stacks of crates: cover from the eyes of the guards
func _crates(list: Array) -> void:
	for spec in list:
		for i in spec[1]:
			var b := StaticBody2D.new()
			b.collision_layer = 2
			b.position = Vector2(spec[0], 300.0 - 14.0 - i * 28.0)
			var cs := CollisionShape2D.new()
			var r := RectangleShape2D.new()
			r.size = Vector2(32, 28)
			cs.shape = r
			b.add_child(cs)
			var sp := Sprite2D.new()
			sp.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/crate.png")
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			b.add_child(sp)
			b.z_index = -1
			add_child(b)

func _begin() -> void:
	AudioManager.set_music_state("exploration", "forest")
	_dark = Darkness.new()
	_dark.player = player
	_dark.strength = 0.0
	_dark.lamps = [_lamp]
	add_child(_dark)
	var deep := DeepDark.new()
	deep.size = Vector2(MINE_R - MINE_L - 60.0, 260)
	deep.position = Vector2((MINE_L + 60.0 + MINE_R) * 0.5, 270)
	deep.back = -1.0
	deep.darkness = _dark
	add_child(deep)
	_place_guards()
	if _won:
		_hint("The way to the tower opens in the next part.", func(): return player.global_position.x < 2500.0)
	elif spawn_index == 0:
		_opening.call_deferred()

func _place_guards() -> void:
	for g in _guards:
		if is_instance_valid(g):
			g.queue_free()
	_guards.clear()
	if _won:
		return
	for g in GUARDS:
		if g[2] < spawns[spawn_index].x - 40.0:
			continue              # that part of the camp is behind
		var f := Watch.guard(g[0], g[1], g[2], g[3], g[4])
		add_child(f)
		_guards.append(f)

func _opening() -> void:
	PlayerInput.locked = true
	await _wait(0.9)
	await DialogueBox.say(self, [
		["hero", "Hero", "They're asleep. Only the guards walk around."],
		["hero", "Hero", "First, the old man. He must be by the fire."],
	])
	_hint("The yellow light is what a guard sees. In tall grass you are hidden.", func(): return player.global_position.x > 640.0 or _alarm())
	_hint("From behind or out of the grass one blow is enough. If you're noticed, you'll have to fight.", func(): return player.global_position.x > 1080.0)

func _alarm() -> bool:
	return _guards.any(func(f): return is_instance_valid(f) and not f.is_dead and f.watch.alarmed)

func _once(id: String) -> bool:
	if _said.has(id):
		return false
	_said[id] = true
	return true

func _save_point(i: int) -> void:
	spawn_index = i
	GameState.set_story_checkpoint(i, stage)

func _tick(_delta: float) -> void:
	var x := player.global_position.x
	var inside := minf(x - MINE_L, MINE_R - 30.0 - x)
	_dark.strength = clampf(inside / 50.0, 0.0, 1.0)
	# the guard in the mine carries a lantern
	var last: Variant = _guards.back() if not _guards.is_empty() else null
	if is_instance_valid(last) and not last.is_dead and last.watch.from_x > MINE_L:
		_lamp[0] = last.global_position + Vector2(last.facing * 10.0, 0)
		_lamp[1] = 74.0
	else:
		_lamp[1] = 1.0
	if _busy or _won:
		return
	if spawn_index == 0 and x > TRAINER_X - 74.0 and player.is_on_floor():
		if _alarm():
			if _once("noise"):
				player._show_feedback(tr("Deal with the guards first"), Color(1.0, 0.8, 0.5))
		else:
			_meet_trainer()
	elif _cat.visible and absf(x - CAT_X) < 40.0 and _once("cat"):
		_hint("A cat with a mark? Touch it: [E].", func(): return not _cat.visible or absf(player.global_position.x - CAT_X) > 160.0)
	if _cat.visible and absf(x - CAT_X) < 34.0 and PlayerInput.is_action_just_pressed("interact") and not _alarm():
		_touch_cat()
	if x > MINE_L + 40.0 and GameState.has_ability("cat_eyes") and _dark.radius > 150.0 and _once("eyes"):
		_see_in_dark()
	if x > ARENA_L + 40.0 and _boss == null and player.is_on_floor():
		_meet_captain()

# ------------------------------------------------------------------ the old warrior

func _meet_trainer() -> void:
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	player.facing_direction = 1.0
	player.update_facing_visuals()
	_clear_hints()
	await _wait(0.3)
	_trainer.play("talk")
	await DialogueBox.say(self, [
		["trainer", "Old Warrior", "Quiet, boy. You walk like a cow. How are you still alive?"],
		["hero", "Hero", "I was sent by the guide. Teach me to hold the beast."],
		["trainer", "Old Warrior", "The mark... So it's true. I would. But I'm not leaving."],
		["hero", "Hero", "They keep you here? I can get you out!"],
		["trainer", "Old Warrior", "Not me. My daughter. While they have her, I teach these fools to hold a sword."],
		["hero", "Hero", "Where is she?"],
		["trainer", "Old Warrior", "Only the commander knows. He sleeps in the outpost, behind the old mine. It's so dark in there that even his men carry lanterns."],
		["hero", "Hero", "Then I'll ask him."],
		["trainer", "Old Warrior", "He's good with a sword. Don't hit his guard. Wait, or strike hard."],
	])
	_trainer.play("idle")
	_save_point(1)
	_busy = false
	_hint("Get to the mine at the far end of the camp.", func(): return player.global_position.x > 1960.0)

# ------------------------------------------------------------------ the cat

func _touch_cat() -> void:
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	player.facing_direction = signf(CAT_X - player.global_position.x)
	player.update_facing_visuals()
	_clear_hints()
	player.story_anim = "pickup"
	await _wait(0.5)
	ShockRing.spawn(self, _cat.position, Color(0.5, 0.95, 1.0), 50.0, 0.6, 3.0)
	ParticleBurst.spawn_at(self, _cat.position, 22, Color(0.45, 0.9, 1.0), Color(1.0, 0.95, 0.5), 30.0, 120.0, 0.8, 3, -40.0)
	AudioManager.play_sfx("refund")
	await _wait(0.8)
	player.story_anim = ""
	await DialogueBox.say(self, [
		["hero", "Hero", "The same mark... On a cat?"],
		["hero", "Hero", "My eyes sting. And that's all. What did you give me, little one?"],
	])
	PlayerInput.locked = true
	_cat.flip_h = false
	_cat.play("run")
	var tw := create_tween()
	tw.tween_property(_cat, "position:x", MINE_L + 90.0, 0.9)
	tw.parallel().tween_property(_cat, "modulate:a", 0.0, 0.25).set_delay(0.65)
	await tw.finished
	_cat.visible = false
	GameState.give_ability("cat_eyes")
	_save_point(2)
	PlayerInput.locked = false
	_busy = false
	_hint("The cat ran into the mine.", func(): return player.global_position.x > MINE_L + 60.0)

func _see_in_dark() -> void:
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	await DialogueBox.say(self, [
		["hero", "Hero", "Wait... I can see. In complete darkness!"],
		["hero", "Hero", "So that's your gift, cat."],
	])
	_busy = false

# ------------------------------------------------------------------ the commander

func _meet_captain() -> void:
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_clear_hints()
	_save_point(3)
	player.heal_full()
	_boss = CaptainBoss.new()
	_boss.arena_left = ARENA_L
	_boss.arena_right = ARENA_R
	_boss.position = Vector2(ARENA_L + 240.0, 277)
	add_child(_boss)
	_boss.set_physics_process(false)
	_boss.play("idle")
	_boss.sprite.flip_h = true
	_boss.beaten.connect(func(_b): _captain_down())
	if _once("captain"):
		await DialogueBox.say(self, [
			["captain", "Commander", "Someone came through the mine without a light. Interesting."],
			["hero", "Hero", "Where is the old man's daughter?"],
			["captain", "Commander", "So he found himself an errand boy. Beat me, and I'll tell you. One on one."],
		])
	PlayerInput.locked = false
	_ring._wall(ARENA_L - 14.0)
	_ring._wall(ARENA_R + 14.0)
	_boss.set_physics_process(true)
	_boss.show_bar()
	AudioManager.set_boss_music(true)
	_busy = false
	_hint("Sword up: strike hard [L]. Cuts: block [Block]. Lunge: jump.", func(): return _won or (_boss and _boss.current_health < _boss.max_health - 12))

func _captain_down() -> void:
	_won = true
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	player.story_safe = true
	AudioManager.set_boss_music(false)
	_ring._drop_walls()
	_clear_hints()
	_boss.play("kneel")
	_boss.sprite.modulate = Color.WHITE
	await _wait(1.3)
	if player.current_form.form_id != "human":
		player.apply_form(player.available_forms["human"], true)
		await _wait(0.4)
	await DialogueBox.say(self, [
		["captain", "Commander", "Enough... You fight like a beast."],
		["hero", "Hero", "The daughter. Where?"],
		["captain", "Commander", "The old tower beyond the river. In the cellar. Nobody can see a thing there..."],
		["captain", "Commander", "Why are you looking at me like that? What's wrong with your eyes?.."],
		["hero", "Hero", "Tell your men to let the old man go. Or I'll be back. And not alone: with the bear."],
	])
	end_chapter("chapter3_tower", "Chapter three, part two")

func _after_fall() -> void:
	_ring._drop_walls()
	hud.hide_boss_bar()
	AudioManager.set_boss_music(false)
	if _boss and is_instance_valid(_boss):
		_boss.queue_free()
	_boss = null
	_busy = false
	_place_guards()
