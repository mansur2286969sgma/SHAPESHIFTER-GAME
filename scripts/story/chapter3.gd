class_name Chapter3
extends StoryLevel

## Morning after. The guide tells about an old trainer beyond the forest; the hero goes alone,
## meets wild boars (their charge ends at the first rock) and loses the way.

const HOUSES := [150.0, 470.0]
## Rocks a boar can run into: [x, ground y, picture]
const ROCKS := [[1290.0, 300.0, 1], [2700.0, 300.0, 0], [3060.0, 300.0, 1], [3290.0, 300.0, 2]]
const BOARS := [Vector2(1150, 300), Vector2(2840, 300), Vector2(3180, 300)]

## Others on the way. Bandit scouts closer to the ambush.
const OTHERS := [["wolf", 1430.0, 300.0], ["wolf", 1500.0, 300.0], ["wolf", 2520.0, 300.0], ["wolf", 2960.0, 300.0], ["rogue", 3330.0, 300.0],
	["archer", 3440.0, 300.0], ["rogue", 3540.0, 256.0]]

var _guide: AnimatedSprite2D
var _others: Array = []
var _woman: AnimatedSprite2D
var _bear_man: AnimatedSprite2D
var _wizard: AnimatedSprite2D
var _boars: Array = []
var _said := {}

func _setup() -> void:
	level_id = "chapter3"
	stage = "chapter3"
	time = "day"
	level_end = 4100.0
	solids = [
		[Vector2(-60, -500), Vector2(0, 380), false],
		[Vector2(0, 300), Vector2(1560, 380), false],         # village edge, first boar
		[Vector2(1560, 262), Vector2(1640, 380), false],
		[Vector2(1640, 222), Vector2(1760, 380), false],
		[Vector2(1840, 176), Vector2(1920, 190), true],       # ledges over the ravine
		[Vector2(1990, 142), Vector2(2070, 156), true],
		[Vector2(2200, 214), Vector2(2330, 380), false],
		[Vector2(2330, 262), Vector2(2420, 380), false],
		[Vector2(2420, 300), Vector2(3480, 380), false],      # boar meadow
		[Vector2(2560, 230), Vector2(2650, 243), true],
		[Vector2(2640, 168), Vector2(2730, 181), true],       # the chest up here
		[Vector2(3480, 256), Vector2(3580, 380), false],
		[Vector2(3580, 300), Vector2(4100, 380), false],
		[Vector2(4100, -500), Vector2(4160, 380), false],
	]
	spawns = [Vector2(330, 270), Vector2(2280, 184), Vector2(3620, 270)]

func _decorate() -> void:
	for i in HOUSES.size():
		var h := _prop("village_house_burnt", HOUSES[i], 300.0, i == 1)
		var s := SmokeFX.new()
		s.position = Vector2(h.position.x + (20.0 if i != 1 else -20.0), 240)
		add_child(s)
	_prop("tent", 700.0, 300.0)
	_fire(610.0, 300.0, 16.0, 16.0)
	_woman = _person("woman", 560.0, 300.0)
	_bear_man = _person("bear_man_tied", 640.0, 307.0, "sit")
	_bear_man.flip_h = true
	_wizard = _person("wizard_free", 735.0, 307.0, "sit")
	_wizard.flip_h = true
	_guide = _person("guide", 400.0, 300.0)
	_guide.flip_h = true
	for r in ROCKS:
		_rock(r[0], r[1], r[2])
	_prop("hint_sign", 3700.0, 300.0)
	_prop("broken_cart", 3860.0, 300.0)
	add_child(WeaponChest.make("chapter3_ledge", "mace", Vector2(2690, 168)))

func _rock(x: float, y: float, k: int) -> void:
	var tex := SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/boulder_%d.png" % k)
	var size := tex.get_size()
	var b := StaticBody2D.new()
	b.collision_layer = 2
	b.position = Vector2(x, y - size.y * 0.5 + 2.0)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size - Vector2(10, 8)
	cs.shape = r
	cs.position.y = 2.0
	b.add_child(cs)
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_child(sp)
	b.z_index = -1
	add_child(b)

func _begin() -> void:
	AudioManager.set_music_state("village" if spawn_index == 0 else "exploration", "forest")
	_spawn_boars()
	if spawn_index == 0:
		_opening.call_deferred()

func _spawn_boars() -> void:
	for b in _boars:
		if is_instance_valid(b):
			b.queue_free()
	_boars.clear()
	for i in BOARS.size():
		var at: Vector2 = BOARS[i]
		if at.x < spawns[spawn_index].x:
			_boars.append(null)
			continue
		var f := Foe.create("boar")
		f.position = at - Vector2(0, 15)
		add_child(f)
		_boars.append(f)

	for o in _others:
		if is_instance_valid(o):
			o.queue_free()
	_others.clear()
	for spec in OTHERS:
		if spec[1] < spawns[spawn_index].x:
			continue
		var f := Foe.create(spec[0])
		f.position = Vector2(spec[1], spec[2] - Foe.KINDS[spec[0]]["size"].y * 0.5 - 1.0)
		add_child(f)
		_others.append(f)

func _after_fall() -> void:
	_spawn_boars()

func _opening() -> void:
	PlayerInput.locked = true
	await _wait(1.0)
	_guide.play("talk")
	await DialogueBox.say(self, [
		["guide", "Guide", "You slept two days, lad. How is the arm?"],
		["hero", "Hero", "The mark is burning. I'm afraid the bear will come back."],
		["guide", "Guide", "It will. So learn to meet it. Beyond the forest lived an old warrior. He trained the king's guard."],
		["hero", "Hero", "Can he teach me to hold it?"],
		["guide", "Guide", "If anyone can, it's him. He hasn't been seen for a while, though..."],
		["bear_man_tied", "Bear Man", "If he can help you... maybe he can help me too."],
		["hero", "Hero", "I'll find him. Wait for me here."],
	])
	_guide.play("idle")
	AudioManager.set_music_state("exploration", "forest")
	_hint("Go right, into the forest.", func(): return player.global_position.x > 860.0)

func _tick(_delta: float) -> void:
	var x := player.global_position.x
	if x > 930.0 and _once("boar"):
		_hint("A boar! It runs straight ahead. Jump over it and let it hit the rock.", func(): return _boars[0] == null or not is_instance_valid(_boars[0]) or _boars[0].is_dead or _boars[0].dazed)
		_hint("It's dazed. Strike now!", func(): return _boars[0] == null or not is_instance_valid(_boars[0]) or _boars[0].is_dead)
		_hint("Boar meat heals. Tap [E] to take it into a slot, hold [E] to eat it right here. From the hand: [J] eats, holding [E] throws away.", func(): return player.global_position.x > 1450.0 or _no_meat())
	if x > 1770.0 and x < 2150.0 and _once("ravine"):
		_hint("Jump from ledge to ledge. Wings will help: [Space] in the air and hold.", func(): return player.global_position.x > 2200.0)
	if x > 3700.0 and _once("lost"):
		_lost()

func _once(id: String) -> bool:
	if _said.has(id):
		return false
	_said[id] = true
	return true

func _no_meat() -> bool:
	return _said.has("ate") or (find_children("*", "FoodPickup", true, false).is_empty() and (_boars[0] == null or not is_instance_valid(_boars[0])))

func _lost() -> void:
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_clear_hints()
	await _wait(0.5)
	await DialogueBox.say(self, [
		["hero", "Hero", "This cart again... I've passed it three times already."],
		["hero", "Hero", "It's getting dark. Looks like I'm lost."],
		["hero", "Hero", "Wait. Is that smoke, over there behind the trees?"],
	])
	go_to_stage("chapter3_ambush")
