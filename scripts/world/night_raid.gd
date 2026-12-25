class_name NightRaid
extends Node

## The night of fire. Bandits come to the village from both sides, men with torches run to the
## houses, the red dragon passes over, and at the end the chief himself. Everyone the hero has
## helped fights next to him. GameState.world.friends.raid = {step, wave, burnt, sword}
##   0 nothing · 1 ready · 2 the night is on · 3 won, the third shard · 4 the wizard has it

signal over()

const LEFT := 4860.0
const RIGHT := 6400.0
const MIDDLE := 5600.0
const WAVES := [
	[["rogue", -1], ["rogue", 1], ["rogue", 1], ["archer", -1]],
	[["rogue", -1], ["rogue", 1], ["brute", -1], ["archer", 1]],
	[["brute", 1], ["rogue", -1], ["rogue", 1], ["rogue", -1], ["archer", 1]],
]
const TORCHES := [0, 2, 3]

var level: WorldLevel
var allies: Array = []
var daughter: Ally
var boss: ChiefBoss
var on := false
var _foes: Array = []
var _torches: Array = []
var _busy := false
var _fires: Array = []
var _walls: Array = []
var _gift := false

static func data() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("raid") is Dictionary:
		f["raid"] = {"step": 0, "wave": 0, "burnt": 0}
	return f["raid"]

static func houses() -> Array:
	var out: Array = [5130.0]
	if "tavern" in GameState.world["built"]:
		out.append(5850.0)
	if "house2" in GameState.world["built"]:
		out.append(4960.0)
	return out

func start() -> void:
	if on:
		return
	on = true
	_busy = true
	data()["step"] = 2
	level._site_changed()
	await level.smith._veiled(func():
		GameState.world["clock"] = 0.72
		level.sky.jump()
		level._clear_foes()
		_empty_streets()
		_barricades()
		_call_friends()
		level.smith._move_hero(MIDDLE))
	AudioManager.set_boss_music(true)
	PlayerInput.locked = true
	await level._wait(0.4)
	if int(data().get("wave", 0)) == 0:
		await DialogueBox.say(level, [
			["trainer", "Old Warrior", "Torches on the road. From both sides. A lot of them."],
			["daughter", "Warrior's Daughter", "Good. I was afraid they'd come when I'm asleep."],
			["trainer", "Old Warrior", "Those with torches run to the houses. Catch them first. The rest will come to you by themselves."],
		])
	PlayerInput.locked = false
	_busy = false
	_wave(int(data().get("wave", 0)))

## Those who don't fight hide in the tavern
func _empty_streets() -> void:
	for c in level.get_children():
		if c is StoryTalk and c.who != null and is_instance_valid(c.who) and c.who.position.x > 4700.0 and c.who.position.x < 6500.0 and c.who.position.y < 400.0:
			c.enabled = false
			c.who.visible = false
	for k in level._people:
		var a: AnimatedSprite2D = level._people[k]
		if is_instance_valid(a) and a.position.x > 4700.0 and a.position.x < 6500.0 and a.position.y < 400.0:
			a.visible = false

func _barricades() -> void:
	for x in [LEFT - 40.0, RIGHT + 20.0]:
		var b := CampProps._body(Vector2(20, 900), false)
		b.position = Vector2(x, -150)
		level.add_child(b)
		_walls.append(b)
		var s := level._prop("palisade", x, 300.0)
		s.z_index = 3
		_walls.append(s)

func _call_friends() -> void:
	var list: Array = [["trainer", 5360.0]]
	if BearFriend.step_of() >= 4:
		list.append(["bear", 5760.0])
	if WolfHunt.choice() == "calm":
		list.append(["wolf", 6080.0])
	if SkyGuest.step_of() >= 7:
		list.append(["white", 5060.0])
	daughter = Ally.make("daughter_excalibur" if bool(data().get("sword", false)) else "daughter", 5560.0)
	_gift = bool(data().get("sword", false))
	allies = [daughter]
	level.add_child(daughter)
	for a in list:
		var f := Ally.make(a[0], a[1])
		level.add_child(f)
		allies.append(f)

func _wave(n: int) -> void:
	data()["wave"] = n
	if n >= WAVES.size():
		_dragon_passes()
		return
	level.player._show_feedback(tr("Wave %d of %d") % [n + 1, WAVES.size()], Color(1.0, 0.8, 0.5))
	# more friends, more enemies
	var extra: Array = []
	for i in maxi(0, allies.size() - 2):
		extra.append(["rogue", 1 if i % 2 else -1])
	for s in WAVES[n] + extra:
		var f := Foe.create(s[0])
		f.hunter = true
		f.position = Vector2((LEFT + randf_range(10, 70)) if s[1] < 0 else (RIGHT - randf_range(20, 80)), 300.0 - Foe.KINDS[s[0]]["size"].y * 0.5 - 1.0)
		level.add_child(f)
		_foes.append(f)
	var h := houses()
	for i in TORCHES[n]:
		var goal: float = h[i % h.size()]
		var t := TorchMan.new()
		t.raid = self
		t.goal = goal
		t.wait = 1.5 + i * 2.6
		t.position = Vector2(LEFT + 12.0 if goal > MIDDLE else RIGHT - 24.0, 278.0)
		level.add_child(t)
		_torches.append(t)
	if n > 0:
		level.player._show_feedback(tr("Men with torches!"), Color(1.0, 0.65, 0.35))

func burn(x: float) -> void:
	data()["burnt"] = int(data().get("burnt", 0)) + 1
	AudioManager.play_sfx("wall_break")
	level.player._show_feedback(tr("The house is on fire!"), Color(1.0, 0.5, 0.3))
	for q in [-34.0, 8.0, 42.0]:
		var f := level._fire(x + q, 216.0 if q == 8.0 else 262.0, 26.0, 46.0, -3)
		_fires.append(f)

func _process(_delta: float) -> void:
	if not on or level.player == null:
		return
	GameState.world["clock"] = 0.72
	if _busy:
		return
	if boss != null and is_instance_valid(boss):
		if not _gift and boss.current_health < boss.max_health * 0.6 and level.player.is_on_floor() and boss.is_on_floor():
			_the_sword()
		return
	if int(data().get("wave", 0)) < WAVES.size() and not _foes.is_empty() and (_foes + _torches).all(func(f): return not is_instance_valid(f) or f.is_dead):
		_foes.clear()
		_torches.clear()
		_busy = true
		await level._wait(1.6)
		if not on:
			return
		level.player.heal_fraction(0.35)
		_busy = false
		_wave(int(data()["wave"]) + 1)

# ------------------------------------------------------------------ the dragon and the chief

func _dragon(size := 1.0) -> AnimatedSprite2D:
	var d := AnimatedSprite2D.new()
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	d.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/objects", Vector2i(200, 200), {"dragon": {"frames": 8, "fps": 10.0, "loop": true}, "dragon_fire": {"frames": 8, "fps": 10.0, "loop": true}})
	d.scale = Vector2(size, size)
	d.z_index = 12
	level.add_child(d)
	return d

func _dragon_passes() -> void:
	_busy = true
	AudioManager.play_sfx("yeti_roar")
	level.player.trigger_screen_shake(6.0, 0.8)
	await DialogueBox.say(level, [["daughter", "Warrior's Daughter", "The sky! Get down! Don't stand where the ground glows!"]])
	for side: float in [1.0, -1.0]:
		var d := _dragon()
		d.play("dragon_fire")
		d.flip_h = side < 0.0
		var x0: float = level.player.global_position.x - side * 520.0
		d.position = Vector2(x0, 90.0)
		AudioManager.play_sfx("bird_dive")
		var t := 0.0
		var laid: float = x0
		while t < 2.9 and on:
			await level.get_tree().physics_frame
			var dt := level.get_physics_process_delta_time()
			t += dt
			d.position.x = x0 + side * t * 370.0
			d.position.y = 90.0 + sin(t * 1.2) * 14.0
			if absf(d.position.x - laid) > 56.0:
				laid = d.position.x
				if laid > LEFT and laid < RIGHT:
					var r := FireRune.new()
					r.delay = 0.7
					r.position = Vector2(laid + side * 60.0, 300.0)
					level.add_child(r)
		d.queue_free()
		if not on:
			return
		await level._wait(0.7)
	if on:
		_chief()

func _chief() -> void:
	_busy = true
	PlayerInput.locked = true
	level.player.velocity.x = 0.0
	level.player.heal_full()
	boss = ChiefBoss.new()
	boss.arena_left = LEFT
	boss.arena_right = RIGHT
	boss.floor_y = 300.0
	var side := 1.0 if level.player.global_position.x < MIDDLE else -1.0
	boss.position = Vector2(clampf(level.player.global_position.x + side * 250.0, LEFT + 40.0, RIGHT - 40.0), 276.0)
	boss.facing = -side
	level.add_child(boss)
	boss.set_physics_process(false)
	boss.play("idle")
	boss.sprite.flip_h = side > 0.0
	boss.beaten.connect(_beaten)
	level.player.facing_direction = side
	level.player.update_facing_visuals()
	await level._wait(0.5)
	if int(data().get("met", 0)) == 0:
		data()["met"] = 1
		await DialogueBox.say(level, [
			["chief", "Chief", "Thirty men. Thirty! I send thirty men to a village of ten old folks, and I have to come myself."],
			["hero", "Hero", "There are eleven of us."],
			["chief", "Chief", "Give back the gold with the scales, and I'll burn only half. The master is generous today."],
			["daughter", "Warrior's Daughter", "I sat in your cellar for a year. Come closer, I'll tell you what I was thinking about."],
		])
	boss.set_physics_process(true)
	boss.show_bar()
	PlayerInput.locked = false
	_busy = false

## Her blade breaks. The hero has claws, and she needs a sword
func _the_sword() -> void:
	_busy = true
	_gift = true
	data()["sword"] = true
	var p := level.player
	PlayerInput.locked = true
	p.velocity.x = 0.0
	boss.set_physics_process(false)
	boss.velocity = Vector2.ZERO
	boss.play("block")
	for a in allies:
		a.off = true
	for r in level.get_tree().get_nodes_in_group("boss_projectiles"):
		r.queue_free()
	var side := signf(boss.global_position.x - p.global_position.x)
	daughter.position.x = clampf(p.global_position.x - side * 46.0, LEFT, RIGHT)
	daughter.sprite.flip_h = side < 0.0
	AudioManager.play_sfx("ice_break")
	ParticleBurst.spawn_at(level, daughter.position + Vector2(side * 14.0, -26), 22, Color("aeb9cc"), Color.WHITE, 50.0, 180.0, 0.7, 3, 260.0)
	await level._wait(0.6)
	await DialogueBox.say(level, [
		["daughter", "Warrior's Daughter", "My sword! Father's sword..."],
		["hero", "Hero", "Take mine!"],
		["daughter", "Warrior's Daughter", "And you?"],
		["hero", "Hero", "I've got claws. And a bear. And I've never really known how to hold it properly."],
	])
	PlayerInput.locked = true
	_take_excalibur()
	var s := Sprite2D.new()
	s.texture = WeaponRegistry.icon("excalibur")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = 12
	s.position = p.global_position + Vector2(0, -20)
	level.add_child(s)
	var tw := create_tween()
	tw.tween_property(s, "position", (p.global_position + daughter.position) * 0.5 + Vector2(0, -90), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(s, "position", daughter.position + Vector2(0, -28), 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(s, "rotation", TAU * 2.0, 0.28)
	await tw.finished
	s.queue_free()
	daughter.wear("daughter_excalibur")
	AudioManager.play_sfx("achievement")
	p.trigger_screen_shake(5.0, 0.3)
	ParticleBurst.spawn_at(level, daughter.position + Vector2(0, -26), 40, Color("ffe9a0"), Color("9fe0ff"), 40.0, 200.0, 1.0, 3, -20.0)
	await DialogueBox.say(level, [["daughter", "Warrior's Daughter", "It's warm... It fits my hand, as if it had been waiting."], ["chief", "Chief", "Are you done with your presents?"]])
	for a in allies:
		a.off = false
	p.heal_fraction(0.4)
	boss.set_physics_process(true)
	GameState.save_progress()
	PlayerInput.locked = false
	_busy = false

## The sword leaves the hero's slots, wherever it was
func _take_excalibur() -> void:
	for i in 3:
		if str(GameState.weapon_slots[i].get("id", "")) == "excalibur":
			if level.player.weapons.active == i:
				level.player.weapons.put_away()
			GameState.set_weapon(i, {})
	var r := Blacksmith.rack()
	for w in r.duplicate():
		if str(w.get("id", "")) == "excalibur":
			r.erase(w)
	for c in level.get_children():
		if c is WeaponPickup and str(c.weapon.get("id", "")) == "excalibur":
			c.queue_free()

func _beaten(_b: StoryBoss) -> void:
	_busy = true
	AudioManager.set_boss_music(false)
	PlayerInput.locked = true
	var p := level.player
	p.velocity.x = 0.0
	for r in level.get_tree().get_nodes_in_group("boss_projectiles"):
		r.queue_free()
	for a in allies:
		a.off = true
	if not _gift:       # beaten too fast: the sword changes hands anyway, later
		_take_excalibur()
		data()["sword"] = true
	boss.play("kneel")
	await level._wait(1.0)
	if p.current_form.form_id != "human":
		p.request_transformation_by_id("human")
	await DialogueBox.say(level, [
		["chief", "Chief", "Heh... Fool. I'm only the one who knocks at the door."],
		["chief", "Chief", "The master is coming in by himself."],
	])
	PlayerInput.locked = true
	await _the_red_one()
	on = false
	data()["step"] = 3
	GameState.world["day"] = int(GameState.world["day"]) + 1
	GameState.world["clock"] = 0.05
	GameState.world["fire"] = WorldLevel.HOME_FIRE
	GameState.world["wood"] = maxi(0, int(GameState.world["wood"]) - 3 * int(data().get("burnt", 0)))
	over.emit()
	GameState.save_progress()
	level.go_to_stage("demo_world")

func _the_red_one() -> void:
	var p := level.player
	var side := 1.0 if p.global_position.x < MIDDLE else -1.0
	var d := _dragon(1.25)
	d.play("dragon")
	d.flip_h = side > 0.0
	d.position = Vector2(p.global_position.x + side * 420.0, -80.0)
	p.facing_direction = side
	p.update_facing_visuals()
	p.focus_camera_on(p.global_position + Vector2(side * 90.0, -90.0), 90.0)
	AudioManager.play_sfx("yeti_roar")
	p.trigger_screen_shake(9.0, 1.0)
	var rider := AnimatedSprite2D.new()
	rider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	StoryLevel.set_person(rider, "necromancer")
	rider.play("idle")
	rider.scale = Vector2(0.72, 0.72)
	rider.flip_h = d.flip_h
	rider.position = Vector2(-side * 2.0, -30.0)
	rider.show_behind_parent = true
	d.add_child(rider)
	await create_tween().tween_property(d, "position", Vector2(p.global_position.x + side * 190.0, 150.0), 1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).finished
	var hover := create_tween().set_loops()
	hover.tween_property(d, "position:y", 142.0, 0.5).set_trans(Tween.TRANS_SINE)
	hover.tween_property(d, "position:y", 154.0, 0.5).set_trans(Tween.TRANS_SINE)
	await DialogueBox.say(level, [
		["red_dragon", "Red Dragon", "So this is what my gold smells of now. Bear. And soup."],
		["hero", "Hero", "I didn't steal it. I pulled it out of a stone."],
		["red_dragon", "Red Dragon", "I don't care whose hands. I care whose gold."],
		["necromancer", "Necromancer", "Wait, friend. Look at his arm."],
		["necromancer", "Necromancer", "It didn't burn him out. It took root! Thirty years... Boy, do you even know how long I've been looking for you?"],
		["daughter", "Warrior's Daughter", "Don't answer him."],
		["necromancer", "Necromancer", "Come to me. By yourself. I don't want to take you by force, I've had enough of force. Come, and I'll ask him not to touch anyone here."],
		["red_dragon", "Red Dragon", "Three days. Only because it's you who asks."],
		["necromancer", "Necromancer", "Thank you, old friend. You've already done so much for me today."],
	])
	PlayerInput.locked = true
	hover.kill()
	AudioManager.play_sfx("bird_dive")
	d.flip_h = not d.flip_h
	rider.flip_h = d.flip_h
	await create_tween().tween_property(d, "position", Vector2(p.global_position.x + side * 640.0, -260.0), 1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).finished
	d.queue_free()
	await DialogueBox.say(level, [
		["hero", "Hero", "He was talking to him the way I talk to you."],
		["daughter", "Warrior's Daughter", "I noticed. That's what scares me."],
		["trainer", "Old Warrior", "The chief ran off. But he dropped this. It burns my hand."],
	])
	p._show_feedback(tr("A shard of the pendant: 3 of 3"), Color(1.0, 0.7, 0.6))
	AudioManager.play_sfx("achievement")
	await level._wait(1.4)

## He fell: the night begins again from the same wave
func reset() -> void:
	if not on:
		return
	on = false
	_busy = false
	AudioManager.set_boss_music(false)
	for list in [_foes, _torches, allies, _fires, _walls]:
		for n in list:
			if is_instance_valid(n):
				n.queue_free()
		list.clear()
	if boss != null and is_instance_valid(boss):
		boss.hud_call("hide_boss_bar", [])
		boss.queue_free()
	boss = null
	for r in level.get_tree().get_nodes_in_group("boss_projectiles"):
		r.queue_free()
	start.call_deferred()


## Runs to a house with a torch. Stop him on the way
class TorchMan extends CharacterBody2D:
	var raid: NightRaid
	var goal := 0.0
	var wait := 0.0
	var hp := 5
	var is_dead := false
	var enemy_size := Vector2(18, 40)
	var _s: AnimatedSprite2D
	var _flash := 0.0

	func _ready() -> void:
		add_to_group("enemies")
		collision_layer = 8
		collision_mask = 2
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = enemy_size
		cs.shape = r
		add_child(cs)
		_s = AnimatedSprite2D.new()
		_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_s.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/rogue", Vector2i(64, 48), {"idle": {"frames": 4, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 14.0, "loop": true}, "hurt": {"frames": 3, "fps": 10.0, "loop": false}})
		_s.position.y = -3.0
		add_child(_s)
		_s.play("idle")
		var f := FireFX.make(9.0, 20.0)
		f.position = Vector2(signf(goal - position.x) * 14.0, -14.0)
		add_child(f)

	func _physics_process(delta: float) -> void:
		if is_dead:
			return
		wait -= delta
		_flash = maxf(0.0, _flash - delta)
		_s.modulate = Color(3, 3, 3) if _flash > 0.0 else Color.WHITE
		velocity.y += 1200.0 * delta
		var dx := goal - global_position.x
		velocity.x = 0.0 if wait > 0.0 else signf(dx) * 96.0
		_s.flip_h = dx < 0.0
		if wait <= 0.0 and _s.animation != &"run":
			_s.play("run")
		move_and_slide()
		if absf(dx) < 12.0:
			is_dead = true
			raid.burn(goal)
			_go()

	func apply_knockback(v: Vector2) -> void:
		position.x += signf(v.x) * 8.0

	func stagger(time: float) -> void:
		wait = maxf(wait, time)

	func take_damage(amount: int, _source: String) -> void:
		if is_dead:
			return
		hp -= amount
		_flash = 0.08
		wait = maxf(wait, 0.35)
		AudioManager.play_sfx("attack_hit", 0.1)
		if hp <= 0:
			is_dead = true
			AudioManager.play_sfx("enemy_die")
			ParticleBurst.spawn_at(get_parent(), global_position, 14, Color("ff9a3c"), Color("ffe08a"), 40.0, 140.0, 0.5, 3, 200.0)
			_go()

	func _go() -> void:
		collision_layer = 0
		remove_from_group("enemies")
		_s.play("hurt")
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.5)
		tw.tween_callback(queue_free)
