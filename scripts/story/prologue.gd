class_name Prologue
extends StoryLevel

## Chapter 1. The dragon burns the village, bandits take the guide; on the way to their camp
## the player learns to move, strike with claws, glide on wings, block and dodge.
## Only the Human is available: full animals open later in the story.

## [left top, right bottom, one-way]
const SOLIDS := [
	[Vector2(-60, -500), Vector2(0, 380), false],
	[Vector2(0, 300), Vector2(1080, 380), false],         # village
	[Vector2(1080, 262), Vector2(1180, 380), false],      # rubble steps
	[Vector2(1180, 224), Vector2(1300, 380), false],
	[Vector2(1300, 300), Vector2(1420, 380), false],
	[Vector2(1420, 352), Vector2(1510, 420), false],      # washed-out ditch
	[Vector2(1510, 300), Vector2(2400, 380), false],      # wolf meadow
	[Vector2(2400, 300), Vector2(2560, 380), false],      # a slope up to the cliff
	[Vector2(2560, 164), Vector2(2700, 380), false],
	[Vector2(3240, 290), Vector2(4520, 380), false],      # bandit road, after the chasm
	[Vector2(4250, 238), Vector2(4350, 250), true],       # archer's ledge
	[Vector2(4520, 250), Vector2(4620, 380), false],
	[Vector2(4620, 290), Vector2(5400, 380), false],      # camp
	[Vector2(5400, -500), Vector2(5460, 380), false],
]
## Where the hero comes back: start, wolves, cliff, bandit road, camp
const SPAWNS := [Vector2(300, 270), Vector2(1545, 270), Vector2(2610, 134), Vector2(3290, 260), Vector2(4570, 220)]
const HOUSES := [120.0, 520.0, 800.0]

var _houses: Array = []
var _woman: AnimatedSprite2D
var _folk: AnimatedSprite2D
var _guide: AnimatedSprite2D
var _cage: Sprite2D
var _blocked_once := false
var _camp_won := false

func _setup() -> void:
	level_id = "prologue"
	stage = "prologue"
	time = "evening"
	solids = SOLIDS
	spawns = SPAWNS
	level_end = 5400.0

func _decorate() -> void:
	for i in HOUSES.size():
		_houses.append(_prop("village_house", HOUSES[i] + 70.0, 300.0, i == 1))
	_woman = _person("woman", 390.0, 300.0)
	_woman.flip_h = true
	_folk = _person("villager", 640.0, 300.0)
	# road
	_prop("broken_cart", 1040.0, 300.0)
	_prop("broken_cart", 3480.0, 290.0, true)
	# camp
	for x in [4700.0, 4796.0, 5300.0]:
		_prop("palisade", x, 290.0).z_index = -4
	_prop("bandit_banner", 4650.0, 290.0)
	_prop("bandit_banner", 5150.0, 290.0)
	_prop("tent", 4900.0, 290.0)
	_prop("tent", 5060.0, 290.0, true)
	_fire(4985.0, 290.0, 20.0, 24.0)
	_guide = _person("guide", 5240.0, 283.0, "sit")
	_guide.flip_h = true
	_cage = _prop("cage", 5240.0, 291.0)
	_cage.z_index = 2
	add_child(LynxSlope.make(Vector2(2454, 300), Vector2(106, 136), "forest_evening"))
	add_child(WeaponChest.make("prologue_ditch", "short_sword", Vector2(1466, 352)))

func _begin() -> void:
	player.guard.blocked.connect(func(): _blocked_once = true)
	if spawn_index == 0:
		AudioManager.set_music_state("village")
		_opening.call_deferred()
	else:
		_burn_everything()
		AudioManager.set_music_state("exploration", "forest")
		if spawn_index == 2:
			_wing_hint()

func _checkpoint_reached(index: int) -> void:
	if index == 2:
		_wing_hint()

func _after_fall() -> void:
	if spawn_index == 2:
		_wing_hint()

func _tick(_delta: float) -> void:
	if player.global_position.x > 2330.0 and player.global_position.x < 2540.0:
		_hint("A steep slope: just run up. The claws will hold.", func(): return player.global_position.x > 2560.0)
	if _camp_won and not _talking and absf(player.global_position.x - _cage.position.x) < 56.0 and PlayerInput.is_action_just_pressed("interact"):
		_free_guide()

func _burn_house(i: int, burst := true) -> void:
	var h: Sprite2D = _houses[i]
	if h.has_meta("burnt"):
		return
	h.set_meta("burnt", true)
	h.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/village_house_burnt.png")
	for spec in [[-34.0, 40.0, 54.0], [22.0, 50.0, 70.0]]:
		var f := FireFX.make(spec[1], spec[2], spec[0] > 0.0)
		f.position = Vector2(h.position.x + spec[0] * (-1.0 if h.flip_h else 1.0), 262.0 if spec[0] > 0.0 else 300.0)
		f.z_index = -2
		add_child(f)
	if burst:
		ParticleBurst.spawn_at(self, h.position, 34, Color(1.0, 0.55, 0.2), Color(1.0, 0.9, 0.5), 80.0, 260.0, 0.8, 4, 260.0)
		player.trigger_screen_shake(7.0, 0.35)
		AudioManager.play_sfx("bear_smash")

func _burn_everything() -> void:
	for i in _houses.size():
		_burn_house(i, false)
	_folk.visible = false
	_woman.play("kneel")
	_woman.position = Vector2(460, 277)
	_hot_sky()

func _hot_sky() -> void:
	var tint := get_node_or_null("NightTint") as CanvasModulate
	if tint:
		create_tween().tween_property(tint, "color", Color(1.0, 0.74, 0.68), 1.5)

# ------------------------------------------------------------------ opening

func _opening() -> void:
	PlayerInput.locked = true
	await _wait(1.2)
	_woman.play("talk")
	await DialogueBox.say(self, [["woman", "Townswoman", "What a quiet evening... Wait. Do you hear that?"]])
	PlayerInput.locked = true
	_woman.play("idle")
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(6.0, 0.8)
	await _wait(0.7)
	await _dragon_pass()
	AudioManager.set_music_state("exploration", "forest")
	await _wait(0.8)
	player.facing_direction = 1.0
	player.update_facing_visuals()
	await DialogueBox.say(self, [
		["hero", "Hero", "A dragon... The whole village is burning!"],
		["woman", "Townswoman", "Bandits came right after the fire. They took our old guide!"],
		["hero", "Hero", "Where did they go?"],
		["woman", "Townswoman", "Down the forest road. You have the gift, your body can change. Bring him back!"],
	])
	_hint("[Left] / [Right] to run, [Space] to jump. Follow the road to the right.", func(): return player.global_position.x > 1130.0)
	_hint("Jump up the rubble. In the air you can jump once more.", func(): return player.global_position.x > 1330.0)

func _dragon_pass() -> void:
	var d := AnimatedSprite2D.new()
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	d.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/objects", Vector2i(200, 200), {
		"dragon": {"frames": 8, "fps": 11.0}, "dragon_fire": {"frames": 8, "fps": 11.0}})
	d.z_index = 12
	add_child(d)
	d.play("dragon_fire")
	d.position = Vector2(-160, 60)
	player.focus_camera_on(Vector2(330, 200), 1.2)
	AudioManager.play_sfx("bird_dive")
	var jet := FireJet.new()
	add_child(jet)
	var t := 0.0
	var drop := 0.0
	while d.position.x < 1250.0:
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		t += delta
		d.position = Vector2(-160.0 + t * 330.0, 96.0 - sin(clampf(t / 4.2, 0.0, 1.0) * PI) * -26.0 - maxf(0.0, t - 3.0) * 50.0)
		var mouth := d.position + Vector2(72, -26)
		var burning := mouth.x > 10.0 and mouth.x < 900.0
		jet.position = mouth
		jet.target = Vector2(mouth.x + 60.0, 298.0)
		jet.power = move_toward(jet.power, 1.0 if burning else 0.0, delta * 5.0)
		drop -= delta
		if drop <= 0.0 and jet.power > 0.6:
			drop = 0.06
			ParticleBurst.spawn_at(self, jet.target, 4, Color(1.0, 0.5, 0.15), Color(1.0, 0.92, 0.5), 60.0, 200.0, 0.5, 3, 240.0, Vector2.UP, 150.0)
		for i in HOUSES.size():
			if mouth.x > HOUSES[i] + 40.0:
				_burn_house(i)
		if t > 0.9 and _folk.visible and _folk.position.x < 1100.0:
			_folk.position.x += 210.0 * delta
		player.focus_camera_on(Vector2(clampf(d.position.x, 300.0, 620.0), 200), 0.4)
		if fmod(t, 1.1) < delta:
			AudioManager.play_sfx("bird_fly")
	_folk.visible = false
	d.queue_free()
	jet.queue_free()
	AudioManager.play_sfx("yeti_roar")
	_woman.play("kneel")
	create_tween().tween_property(_woman, "position:x", 400.0, 0.3)
	_hot_sky()

# ------------------------------------------------------------------ fights

func _build_encounters() -> void:
	var wolves := Encounter.new().setup(1640.0, 2300.0, 300.0, [[["wolf", 1960.0]], [["wolf", 2240.0], ["wolf", 1700.0]]])
	wolves.wave_started.connect(func(i: int):
		if i == 0:
			_hint("Wolf! [J] strikes with claws. Press it again and again: the third hit is the strongest.", func(): return wolves._wave > 0)
		else:
			_hint("[L] is a heavy strike with both paws. Try [J] [J] [L]!", func(): return wolves.is_cleared))
	var road := Encounter.new().setup(3400.0, 3900.0, 290.0, [[["rogue", 3700.0]]])
	road.started.connect(func():
		_hint("A \"!\" over the enemy: he is about to strike. Hold [Block] to block, then hit back!", func(): return _blocked_once or road.is_cleared))
	var ledge := Encounter.new().setup(4020.0, 4480.0, 290.0, [[["archer", 4300.0, -52.0]], [["rogue", 4080.0]]])
	ledge.started.connect(func():
		_hint("Dash with [K] straight through the arrow.", func(): return ledge.is_cleared))
	var camp := Encounter.new().setup(4680.0, 5180.0, 290.0, [[["rogue", 4900.0], ["archer", 5120.0]], [["brute", 5130.0], ["rogue", 4740.0]]])
	camp.wave_started.connect(func(i: int):
		if i == 1:
			_hint("The big one ignores light hits. Wait for his swing, then use [L]!", func(): return camp.is_cleared))
	camp.cleared.connect(_on_camp_won)
	encounters = [wolves, road, ledge, camp]

func _wing_hint() -> void:
	_hint("Too far to jump! Leap off, press [Space] again in the air and hold it: wings open.", func(): return player.global_position.x > 3240.0, true)

# ------------------------------------------------------------------ the guide

func _on_camp_won() -> void:
	_camp_won = true
	_hint("The camp is empty. [E]: open the cage.", func(): return _talking, true)

func _free_guide() -> void:
	_talking = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_cage.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/cage_open.png")
	_cage.z_index = -4
	AudioManager.play_sfx("gate_open")
	ParticleBurst.spawn_at(self, _cage.position, 14, Color(0.7, 0.5, 0.3), Color(1.0, 0.95, 0.7), 40.0, 120.0, 0.4, 3, 200.0)
	await _wait(0.5)
	_guide.play("walk")
	_guide.position.y = 267.0
	var side := 34.0 if player.global_position.x < 5180.0 else -34.0
	var goal := player.global_position.x + side
	var tw := create_tween()
	tw.tween_property(_guide, "position:x", goal, absf(goal - _guide.position.x) / 60.0 + 0.1)
	_guide.flip_h = goal < _guide.position.x
	await tw.finished
	_guide.flip_h = _guide.position.x > player.global_position.x
	player.facing_direction = signf(_guide.position.x - player.global_position.x)
	player.update_facing_visuals()
	_guide.play("talk")
	await DialogueBox.say(self, [
		["guide", "Guide", "Thank you, lad! I thought I would never leave that cage."],
		["hero", "Hero", "Why did they take you?"],
		["guide", "Guide", "The bandits did not come on their own. A wizard set them on us."],
		["hero", "Hero", "A wizard? What does he want?"],
		["guide", "Guide", "I don't know. But something is wrong with him. Will you help me find out?"],
		["hero", "Hero", "Then let's find him."],
	])
	_guide.play("idle")
	end_chapter("chapter2", "End of chapter one", GameState.story_scene("chapter2"))

