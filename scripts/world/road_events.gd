class_name RoadEvents
extends Node2D

## Small meetings on the road. Every day two of them, in other places. Each can be solved in
## more than one way, and the animals open the best ones.

const PLACES := [3800.0, 8960.0, 14260.0, 2460.0]
const ALL := ["cart", "cat", "toll", "trap", "stone"]

var level: WorldLevel
var _day := -1
var _live: Array = []              # what stands on the road today
var _busy := false

static func today(day: int) -> Array:       # [[event, x], [event, x]]
	var a: String = ALL[(day * 2 + 1) % ALL.size()]
	var b: String = ALL[(day * 2 + 2) % ALL.size()]
	return [[a, PLACES[day % PLACES.size()]], [b, PLACES[(day + 1) % PLACES.size()]]]

static func data() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("road") is Dictionary:
		f["road"] = {"day": 0, "done": []}
	return f["road"]

func _process(_delta: float) -> void:
	var day := int(GameState.world["day"])
	if day == _day or int(GameState.world["carpenter"]) == 0 or _busy:
		return
	# never in front of the hero's eyes
	for q in today(day):
		if absf(q[1] - level.player.global_position.x) < 420.0:
			return
	_day = day
	if int(data()["day"]) != day:
		data()["day"] = day
		data()["done"] = []
	for n in _live:
		if is_instance_valid(n):
			level.sky._props = level.sky._props.filter(func(q): return q[0] != n)
			n.queue_free()
	_live.clear()
	for q in today(day):
		if not q[0] in data()["done"]:
			call("_" + q[0], float(q[1]), WorldLevel.ground_at(q[1]))

func _keep(n: Node) -> Node:
	_live.append(n)
	return n

func _spot(x: float, y: float, text: String, act: Callable, id: String) -> void:
	var s := WorldSpot.make(Vector2(x, y), text, act, func(): return not _busy and not id in data()["done"], 70.0)
	level.add_child(s)
	_keep(s)

func _give(what: String, n: int) -> void:
	GameState.world[what] = int(GameState.world[what]) + n
	level.ui.got(what)
	level.player._show_feedback("+%d %s" % [n, tr("wood" if what == "wood" else "stone")], Color(1.0, 0.93, 0.7))
	AudioManager.play_sfx("star")

func _done(id: String) -> void:
	data()["done"].append(id)
	GameState.save_progress()
	level._site_changed()

func _say(lines: Array) -> void:
	_busy = true
	await DialogueBox.say(level, lines)
	_busy = false

func _bear() -> bool:
	return level.player.current_form.form_id == "bear"

## Something the hero has to hit; `ok` says whether this blow counts
class Target extends StaticBody2D:
	var enemy_size := Vector2(50, 40)
	var is_dead := false
	var hp := 3
	var hit := Callable()

	static func make(pos: Vector2, size: Vector2, blows: int, on_hit: Callable) -> Target:
		var t := Target.new()
		t.position = pos
		t.enemy_size = size
		t.hp = blows
		t.hit = on_hit
		t.collision_layer = 8
		t.collision_mask = 0
		t.add_to_group("enemies")
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = size
		cs.shape = r
		cs.position.y = -size.y * 0.5
		t.add_child(cs)
		return t

	func take_damage(_n: int, _source: String) -> void:
		if not is_dead and hit.call():
			hp -= 1
			is_dead = hp <= 0

# ------------------------------------------------------------------ a cart that is stuck

func _cart(x: float, y: float) -> void:
	var cart: Sprite2D = _keep(level._prop("broken_cart", x, y + 7.0))
	cart.rotation = 0.12
	var man: AnimatedSprite2D = _keep(level._person("carter", x - 58.0, y))
	_spot(x - 58.0, y, "[E] talk", func():
		if int(GameState.world["wood"]) >= 4:
			var i: int = await ChoiceBox.ask(level, "The wheel is stuck. And I am not a bear.", ["Put logs under it (4 wood)", "I'll look for a bear"])
			if i == 0:
				GameState.world["wood"] = int(GameState.world["wood"]) - 4
				_roll(cart, man, 3)
		else:
			_say([["carter", "Carter", "The wheel is stuck. And I am not a bear."]]), "cart")
	var t := Target.make(Vector2(x, y), Vector2(70, 34), 2, func():
		if not _bear():
			level.player._show_feedback(tr("Too heavy for a man"), Color(1.0, 0.85, 0.5))
			return false
		cart.position.x += 10.0
		AudioManager.play_sfx("bear_push")
		return true)
	level.add_child(t)
	_keep(t)
	_watch(t, func(): _roll(cart, man, 10))

func _watch(t: Target, then: Callable) -> void:
	while is_instance_valid(t) and t.is_inside_tree() and not t.is_dead:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	if is_instance_valid(t) and t.is_dead:
		t.queue_free()
		then.call()

func _roll(cart: Sprite2D, man: AnimatedSprite2D, stones: int) -> void:
	if "cart" in data()["done"]:
		return
	_done("cart")
	cart.rotation = 0.0
	var tw := create_tween()
	tw.tween_property(cart, "position", cart.position + Vector2(34, -7), 0.5)
	AudioManager.play_sfx("wall_break")
	if stones > 5:
		await _say([["carter", "Carter", "A BEAR! ...A polite bear?"]])
	else:
		await _say([["carter", "Carter", "It rolls! Take these, they are heavy anyway."]])
	_give("stone", stones)
	if is_instance_valid(man):
		if man.sprite_frames.has_animation("walk"):
			man.play("walk")
		man.flip_h = false
		create_tween().tween_property(man, "position:x", man.position.x + 40.0, 0.6)

# ------------------------------------------------------------------ the cat up the tree

func _cat(x: float, y: float) -> void:
	var trunk: Sprite2D = _keep(level._prop("big_tree_" + (level.sky.phase if level.sky else "day"), x + 74.0, y + 4.0))
	trunk.z_index = -7
	level.sky.track(trunk, "big_tree_%s")
	for q in [[x - 20.0, x + 36.0, y - 74.0], [x + 96.0, x + 150.0, y - 138.0], [x - 26.0, x + 34.0, y - 200.0]]:
		var b := RockShelf.add(level, q[0], q[1], q[2], 1 if q[0] < x + 50.0 else -1, 0.0, "bough")
		b.set_phase(level.sky.phase if level.sky else "day")
		b.add_to_group("boughs")
		_keep(b)
	var cat := AnimatedSprite2D.new()
	cat.sprite_frames = StoryLevel.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/cat", Vector2i(32, 26), {"sit": {"frames": 4, "fps": 2.0, "loop": true}})
	cat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cat.position = Vector2(x + 2.0, y - 212.0)
	level.add_child(cat)
	cat.play("sit")
	_keep(cat)
	_keep(level._person("granny", x - 40.0, y))
	_spot(x - 40.0, y, "[E] talk", func(): _say([["granny", "Granny", "The cat is up there. It says it lives there now."]]), "cat")
	_spot(x + 2.0, y - 200.0, "[E] take the cat", func():
		_done("cat")
		cat.queue_free()
		AudioManager.play_sfx("human_pickup")
		await _say([["cat", "Cat", "Mrr. I was just about to come down."]])
		_give("wood", 8), "cat")

# ------------------------------------------------------------------ two men want to be paid

func _toll(x: float, y: float) -> void:
	var men: Array = []
	for i in 2:
		var f := Foe.create("rogue" if i == 0 else "brute")
		f.asleep = true
		f.facing = -1.0
		f.position = Vector2(x + i * 44.0, y - Foe.KINDS[f.kind]["size"].y * 0.5 - 1.0)
		f.remove_from_group("foes")
		level.add_child(f)
		_keep(f)
		men.append(f)
	_toll_wait(x, men)

func _toll_wait(x: float, men: Array) -> void:
	while men.all(func(m): return is_instance_valid(m)) and (absf(level.player.global_position.x - x) > 90.0 or not level.player.is_on_floor() or PlayerInput.locked):
		await get_tree().physics_frame
		if not is_inside_tree() or "toll" in data()["done"]:
			return
	if not men.all(func(m): return is_instance_valid(m)):
		return
	_busy = true
	var run := func() -> void:
		for m in men:
			if is_instance_valid(m):
				m.set_physics_process(false)
				m.facing = 1.0
				m._sprite.flip_h = false
				m._play("run")
				var tw := create_tween()
				tw.tween_property(m, "position:x", m.position.x + 520.0, 2.2)
				tw.tween_callback(m.queue_free)
	if _bear():
		await DialogueBox.say(level, [["rogue", "Bandit", "Road toll! Five w... mother."]])
		run.call()
		_busy = false
		_done("toll")
		_give("wood", 10)
		return
	var answers := ["Pay (5 wood)", "Fight"]
	if "bear" in GameState.story_forms:
		answers.append("Let the bear answer")
	var i: int = await ChoiceBox.ask(level, "Road toll! Five logs, and the road is yours.", answers)
	_busy = false
	if i == 0 and int(GameState.world["wood"]) >= 5:
		GameState.world["wood"] = int(GameState.world["wood"]) - 5
		_done("toll")
		run.call()
	elif i == 2:
		level.player.free_switching = true
		level.player.request_transformation_by_id("bear")
		level.player.free_switching = false
		await get_tree().create_timer(0.7).timeout
		AudioManager.play_sfx("yeti_roar")
		level.player.trigger_screen_shake(7.0, 0.4)
		run.call()
		_done("toll")
		_give("wood", 10)
	else:
		_done("toll")
		for m in men:
			m.asleep = false
			m.add_to_group("foes")
			_live.erase(m)

# ------------------------------------------------------------------ a wolf in a trap

func _trap(x: float, y: float) -> void:
	var w := AnimatedSprite2D.new()
	w.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	w.sprite_frames = StoryLevel.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/wolf", Vector2i(52, 34), {"hurt": {"frames": 3, "fps": 4.0, "loop": true}, "run": {"frames": 8, "fps": 13.0, "loop": true}, "idle": {"frames": 4, "fps": 5.0, "loop": true}})
	w.position = Vector2(x, y - 16.0)
	w.z_index = -1
	level.add_child(w)
	w.play("idle")
	_keep(w)
	var net := CampProps.picture("wolf_net", Vector2(x, y - 21.0), 1)
	level.add_child(net)
	_keep(net)
	var t := Target.make(Vector2(x, y), Vector2(48, 44), 2, func():
		if _bear() or level.player.weapons.armed() or level.player.held_item != null:
			level.player._show_feedback(tr("Careful! Claws will do"), Color(1.0, 0.85, 0.5))
			return false
		AudioManager.play_sfx("tiger_cut")
		ParticleBurst.spawn_at(level, net.position, 8, Color("c8a878"), Color("8a6a4c"), 30.0, 110.0, 0.4, 2, 200.0)
		return true)
	level.add_child(t)
	_keep(t)
	_spot(x, y, "[E] look closer", func(): _say([["hero", "Hero", "A wolf in a net. Claws would cut it."]]), "trap")
	_watch(t, func():
		_done("trap")
		if is_instance_valid(net):
			net.queue_free()
		w.play("run")
		create_tween().tween_property(w, "position:x", x + 620.0, 2.4)
		for s in level._slots:              # the pack has seen it: no wolf attacks till morning
			if s["spec"][0] == "wolf":
				s["dead"] = true
		level.player._show_feedback(tr("The wolves will remember this"), Color(0.8, 0.95, 1.0)))

# ------------------------------------------------------------------ a stone on the road

func _stone(x: float, y: float) -> void:
	var rock := CampProps.picture("boulder_2", Vector2.ZERO, -1)
	rock.position = Vector2(x, y - rock.texture.get_height() * 0.8)
	rock.scale = Vector2(1.6, 1.6)
	level.add_child(rock)
	_keep(rock)
	_keep(level._person("carter", x - 74.0, y))
	_spot(x - 74.0, y, "[E] talk", func(): _say([["carter", "Carter", "It rolled down at night. A mace would do. A bear would do better."]]), "stone")
	var t := Target.make(Vector2(x, y), Vector2(74, 60), 4, func():
		var w: Dictionary = level.player.weapons.current()
		if not _bear() and str(w.get("kind", w.get("id", ""))) != "mace":
			AudioManager.play_sfx("worm_clang", 0.1)
			level.player._show_feedback(tr("Too hard for this"), Color(1.0, 0.85, 0.5))
			return false
		AudioManager.play_sfx("bear_smash")
		level.player.trigger_screen_shake(5.0, 0.2)
		ParticleBurst.spawn_at(level, rock.position, 14, Color("b4b0a0"), Color("6c6664"), 50.0, 180.0, 0.6, 4, 400.0)
		return true)
	level.add_child(t)
	_keep(t)
	_watch(t, func():
		_done("stone")
		rock.queue_free()
		AudioManager.play_sfx("wall_break")
		_give("stone", 12))
