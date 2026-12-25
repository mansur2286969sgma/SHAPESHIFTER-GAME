class_name Chapter2Ruins
extends StoryLevel

## The smoke was the hero's own burnt village. The people there know what he did.

const HOUSES := [470.0, 800.0, 1130.0]

var _woman: AnimatedSprite2D
var _guide: AnimatedSprite2D
var _wizard: AnimatedSprite2D
var _bear_man: AnimatedSprite2D
var _step := 0

func _setup() -> void:
	level_id = "chapter2_ruins"
	stage = "chapter2_ruins"
	time = "day"
	level_end = 1500.0
	solids = [
		[Vector2(-60, -500), Vector2(0, 380), false],
		[Vector2(0, 236), Vector2(150, 380), false],
		[Vector2(150, 268), Vector2(250, 380), false],
		[Vector2(250, 300), Vector2(1500, 380), false],
		[Vector2(1500, -500), Vector2(1560, 380), false],
	]
	spawns = [Vector2(50, 206)]

func _decorate() -> void:
	for i in HOUSES.size():
		var h := _prop("village_house_burnt", HOUSES[i], 300.0, i == 1)
		var s := SmokeFX.new()
		s.position = Vector2(h.position.x + (20.0 if i != 1 else -20.0), 240)
		add_child(s)
		_fire(h.position.x + (24.0 if i != 1 else -24.0), 262.0, 14.0, 13.0)
	_fire(905.0, 300.0, 20.0, 22.0)
	_woman = _person("woman", 800.0, 300.0)
	_guide = _person("guide", 850.0, 300.0)
	_wizard = _person("wizard_free", 960.0, 307.0, "sit")
	_wizard.flip_h = true
	_bear_man = _person("bear_man_tied", 1030.0, 307.0, "sit")
	_bear_man.flip_h = true
	_woman.flip_h = true
	_guide.flip_h = true

func _begin() -> void:
	AudioManager.set_music_state("village")
	player.weak = true
	player.hp_frac = 0.2
	player._sync_hp()
	var tint := get_node_or_null("NightTint") as CanvasModulate
	if tint:
		tint.color = Color(1.0, 0.88, 0.84)

func _tick(_delta: float) -> void:
	if _step == 0 and player.global_position.x > 300.0:
		_step = 1
		_recognise()
	elif _step == 2 and player.global_position.x > 735.0:
		_step = 3
		_meet()

func _recognise() -> void:
	PlayerInput.locked = true
	player.velocity.x = 0.0
	player.focus_camera_on(Vector2(520, 250), 1.6)
	await _wait(1.2)
	await DialogueBox.say(self, [["hero", "Hero", "These houses... It's my village."]])
	_step = 2

func _meet() -> void:
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_woman.play("talk")
	await DialogueBox.say(self, [["woman", "Townswoman", "He's alive! He came back!"]])
	PlayerInput.locked = true
	_woman.play("idle")
	_guide.play("talk")
	await DialogueBox.say(self, [
		["guide", "Guide", "Lad... We thought we had lost you."],
		["hero", "Hero", "What happened? I remember only the bear."],
		["guide", "Guide", "The bear was you. You wounded the wizard and ran off into the forest."],
		["hero", "Hero", "No... Is he alive?"],
		["wizard_free", "Wizard", "Alive. And I don't blame you. I know what it is not to own yourself."],
		["hero", "Hero", "And him? Why is he tied up?"],
		["bear_man_tied", "Bear Man", "I asked for it. I fear myself. What if it wakes again and hurts them?"],
		["hero", "Hero", "We have the same mark. Where does it come from?"],
		["bear_man_tied", "Bear Man", "I don't know. I don't even remember who I am."],
		["guide", "Guide", "We'll find out. First we have a village to rebuild."],
	])
	_guide.play("idle")
	end_chapter("chapter3", "End of chapter two", GameState.STORY_SCENES["chapter3"])
