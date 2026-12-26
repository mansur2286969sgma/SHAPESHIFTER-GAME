class_name Chapter3Ambush
extends StoryLevel

## The evening ambush. There are too many of them, and for the first time the hero calls the
## Bear himself. It obeys, almost. Behind the hill lies the bandits' camp.

const ARENA_L := 700.0
const ARENA_R := 1500.0
const TIGHT_L := 860.0                   # how small the ring of fire gets by the last wave
const TIGHT_R := 1340.0
const CREEP := 11.0                      # px per second
const FIRST_MAX := 14                    # bandits before the Bear, if the hero holds out that long
## Big trees in the arena: the bandits hide behind them
const TREES := [760.0, 905.0, 1035.0, 1160.0, 1290.0, 1440.0]
## Waves for the Bear: [kind, side]
const WAVES := [
	[["rogue", -1], ["rogue", 1], ["archer", 1], ["wolf", -1]],
	[["brute", 1], ["wolf", -1], ["wolf", 1], ["rogue", -1]],
	[["rogue", -1], ["rogue", 1], ["archer", -1], ["archer", 1], ["wolf", 1]],
	[["brute", -1], ["brute", 1], ["rogue", -1], ["rogue", 1]],
	[["wolf", -1], ["wolf", 1], ["rogue", -1], ["rogue", 1], ["brute", 1], ["archer", -1]],
]
enum Ph { ROAD, TALK, MANY, CALL, BEAR, DONE, CAMP }

var ph: Ph = Ph.ROAD
var spawned := 0
var wave := 0
var _t := 0.0
var _fire_ring: Encounter
var _filter: RageFilter
var _leader: Foe
var _wild_told := false
var _called := false
var _said_fire := false
var _trainer: AnimatedSprite2D

func _setup() -> void:
	level_id = "chapter3_ambush"
	stage = "chapter3_ambush"
	time = "evening"
	level_end = 3500.0
	solids = [
		[Vector2(-60, -500), Vector2(0, 380), false],
		[Vector2(0, 300), Vector2(1760, 380), false],
		[Vector2(980, 226), Vector2(1080, 239), true],
		[Vector2(1200, 226), Vector2(1300, 239), true],
		[Vector2(1760, 262), Vector2(1860, 380), false],
		[Vector2(1860, 222), Vector2(1980, 380), false],
		[Vector2(1980, 184), Vector2(2420, 380), false],      # the hill over the camp
		[Vector2(2420, 300), Vector2(3500, 380), false],
		[Vector2(3500, -500), Vector2(3560, 380), false],
	]
	# not lanterns, only places to come back to
	spawns = [Vector2(120, 270), Vector2(640, 270), Vector2(2040, 154)]

func _build_checkpoints() -> void: pass

func _decorate() -> void:
	_prop("broken_cart", 420.0, 300.0, true)
	_prop("bandit_banner", 1560.0, 300.0)
	# the camp below
	for x in [2620.0, 2716.0, 3360.0]:
		_prop("palisade", x, 300.0).z_index = -6
	_prop("bandit_banner", 2560.0, 300.0)
	_prop("tent", 2860.0, 300.0)
	_prop("tent", 3230.0, 300.0, true)
	_fire(3080.0, 300.0, 24.0, 26.0)
	_trainer = _person("trainer", 2990.0, 300.0)
	for spec in [["rogue", 2920.0, 1.0], ["rogue", 3050.0, -1.0], ["brute", 3150.0, -1.0]]:
		var f := Foe.create(spec[0])
		f.asleep = true
		f.facing = spec[2]
		f.position = Vector2(spec[1], 300.0 - Foe.KINDS[spec[0]]["size"].y * 0.5 - 1.0)
		f.remove_from_group("foes")
		add_child(f)
	for x in TREES:
		_prop("big_tree_evening", x, 304.0).z_index = -6
	_fire_ring = Encounter.new().setup(ARENA_L, ARENA_R, 300.0, [])
	_fire_ring.is_cleared = true
	add_child(_fire_ring)

func _begin() -> void:
	AudioManager.set_music_state("exploration", "forest")
	player.beast.broke_out.connect(_on_wild)
	if spawn_index == 2:
		ph = Ph.DONE
	elif spawn_index == 0:
		_hint("Go to the smoke.", func(): return player.global_position.x > 420.0)

func _knows_bear() -> bool:
	return _called or (not GameState.test_mode and "bear" in GameState.story_forms)

# ------------------------------------------------------------------ flow

func _tick(delta: float) -> void:
	_t += delta
	var x := player.global_position.x
	match ph:
		Ph.ROAD:
			if x > ARENA_L + 90.0:
				_talk()
		Ph.MANY:
			_many()
		Ph.CALL:
			_calling()
		Ph.BEAR:
			_close_in(delta)
			if _alive().is_empty():
				if wave < WAVES.size():
					_next_wave()
				elif not player.beast.wild:
					_won()
		Ph.DONE:
			if x > 2330.0:
				_see_camp()

func _alive() -> Array:
	return get_tree().get_nodes_in_group("foes").filter(func(f): return not f.is_dead and f.has_meta("ambush"))

func _foe(kind: String, x: float) -> Foe:
	var f := Foe.create(kind)
	f.set_meta("ambush", true)
	f.max_attackers = 3 if ph == Ph.MANY else 2
	f.position = Vector2(clampf(x, _fire_ring.left + 24.0, _fire_ring.right - 24.0), 300.0 - Foe.KINDS[kind]["size"].y * 0.5 - 1.0)
	add_child(f)
	return f

## Someone runs out from behind a tree on that side, never right on top of the hero
func _from_tree(kind: String, side: float) -> void:
	var px := player.global_position.x
	var best := -1.0
	var score := -9999.0
	for x: float in TREES:
		if x < _fire_ring.left + 20.0 or x > _fire_ring.right - 20.0 or absf(x - px) < 75.0:
			continue
		var v := (300.0 if signf(x - px) == side else 0.0) - absf(x - px) * 0.5 + randf_range(0.0, 90.0)
		if v > score:
			score = v
			best = x
	if best < 0.0:
		best = _fire_ring.left + 30.0 if px > (_fire_ring.left + _fire_ring.right) * 0.5 else _fire_ring.right - 30.0
	var f := _foe(kind, best)
	f.asleep = true
	f.z_index = -7                       # still behind the trunk
	f.facing = signf(px - best) if px != best else 1.0
	f.modulate = Color(0.35, 0.3, 0.45)
	ParticleBurst.spawn_at(self, Vector2(best, 210), 9, Color(0.75, 0.42, 0.35), Color(1.0, 0.75, 0.4), 20.0, 70.0, 0.9, 3, 90.0)
	AudioManager.play_sfx("step", 0.1)
	await _wait(randf_range(0.2, 0.55))
	if not is_instance_valid(f) or f.is_dead:
		return
	f._play("run")
	var tw := f.create_tween()
	tw.tween_property(f, "position:x", clampf(best + f.facing * 38.0, _fire_ring.left + 24.0, _fire_ring.right - 24.0), 0.28)
	tw.parallel().tween_property(f, "modulate", Color.WHITE, 0.28)
	tw.tween_callback(func():
		f.z_index = 0
		f.asleep = false
		f._enter(Foe.State.CHASE))

## The fire creeps in, wave after wave
func _close_in(delta: float) -> void:
	var k := clampf(float(wave) / float(WAVES.size() - 1), 0.0, 1.0)
	var l := move_toward(_fire_ring.left, lerpf(ARENA_L, TIGHT_L, k), CREEP * delta)
	var rr := move_toward(_fire_ring.right, lerpf(ARENA_R, TIGHT_R, k), CREEP * delta)
	if l != _fire_ring.left or rr != _fire_ring.right:
		if not _said_fire and wave > 1:
			_said_fire = true
			player._show_feedback(tr("The fire is closing in!"), Color(1.0, 0.65, 0.35))
		_fire_ring.set_bounds(l, rr)

func _talk() -> void:
	ph = Ph.TALK
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_clear_hints()
	_leader = _foe("rogue", player.global_position.x + 130.0)
	_leader.asleep = true
	if spawn_index == 0:
		spawn_index = 1
		GameState.set_story_checkpoint(1, stage)
		await DialogueBox.say(self, [
			["rogue", "Bandit", "Lost, traveller? What a pity. For you."],
			["hero", "Hero", "I don't want trouble. I'm looking for an old warrior."],
			["rogue", "Bandit", "Everybody here is looking for something. Take him, boys!"],
		])
	PlayerInput.locked = false
	_leader.asleep = false
	_fire_ring.set_bounds(ARENA_L, ARENA_R)
	_fire_ring._wall(ARENA_L - 14.0)
	_fire_ring._wall(ARENA_R + 14.0)
	AudioManager.set_boss_music(true)
	wave = 0
	if _knows_bear():
		ph = Ph.BEAR
		_hint("[Animal1]: call the Bear.", func(): return player.current_form.form_id == "bear" or ph != Ph.BEAR, true)
		_teach()
	else:
		ph = Ph.MANY
		spawned = 1
		_t = 0.0

func _many() -> void:
	var alive := _alive().size()
	if spawned < FIRST_MAX and alive < 5 and _t > 0.9:
		_t = 0.0
		_from_tree(["rogue", "archer", "rogue", "wolf", "rogue", "archer", "rogue", "wolf"][spawned % 8], -1.0 if spawned % 2 else 1.0)
		spawned += 1
	if player.hp_frac <= 0.45 or (spawned >= FIRST_MAX and alive <= 2):
		_call()

# ------------------------------------------------------------------ the call

func _call() -> void:
	ph = Ph.CALL
	_called = true
	player.story_safe = true
	player.free_switching = true
	GameState.unlock_story_form("bear", 2)
	player.available_forms["bear"].unlocked = true
	player.current_stamina = player.max_stamina
	_filter = RageFilter.new()
	add_child(_filter)
	_filter.fade_to(0.5, 0.08)
	AudioManager.play_sfx("yeti_roar")
	_hint("There are too many of them... The beast inside asks to be let out. Press [Animal1]!", func(): return ph != Ph.CALL, true)
	if hud.board:
		hud.board.queue_redraw()

func _calling() -> void:
	# time almost stands still until the player decides
	if not get_tree().paused:
		Engine.time_scale = 0.08
	player.invuln_timer = 0.0
	player.visuals_node.modulate.a = 1.0
	if player.current_form.form_id != "bear":
		return
	ph = Ph.BEAR
	Engine.time_scale = 1.0
	player.free_switching = false
	player.hp_frac = maxf(player.hp_frac, 0.7)
	player._sync_hp()
	_filter.fade_to(0.0, 0.8)
	player.trigger_screen_shake(9.0, 0.5)
	ShockRing.spawn(self, player.global_position, Color(1.0, 0.5, 0.3), 150.0, 0.5, 4.0)
	AudioManager.play_sfx("bear_smash")
	for f in _alive():
		f.apply_knockback(Vector2(signf(f.global_position.x - player.global_position.x) * 420.0, -260.0))
		f._enter(Foe.State.STUNNED, 1.3)
	get_tree().create_timer(1.0, false).timeout.connect(func(): player.story_safe = false)
	_teach()

func _teach() -> void:
	_hint("You are the Bear: [J] smashes, [L] is stronger. The red bar is its rage.", func(): return player.beast.rage > 45.0 or ph != Ph.BEAR)
	_hint("Rage grows while you are the Bear. [Animal1] again: you are a man and it calms down.", func(): return player.current_form.form_id != "bear" or player.beast.wild or ph != Ph.BEAR)

func _on_wild() -> void:
	if _wild_told or finished:
		return
	_wild_told = true
	_clear_hints()
	_hint("The Bear is not listening! Press [Block] again and again to hold it back!", func(): return not player.beast.wild, true)

func _next_wave() -> void:
	for spec in WAVES[wave]:
		_from_tree(spec[0], spec[1])
	wave += 1

func _won() -> void:
	ph = Ph.TALK
	_fire_ring._drop_walls()
	AudioManager.set_boss_music(false)
	AudioManager.play_sfx("star")
	_clear_hints()
	await _wait(0.9)
	PlayerInput.locked = true
	player.velocity.x = 0.0
	if player.current_form.form_id != "human":
		player.apply_form(player.available_forms["human"], true)
	await _wait(0.5)
	await DialogueBox.say(self, [
		["hero", "Hero", "I called it. Myself. And it came..."],
		["hero", "Hero", "A little longer, and it would not have let me go. I need that old man."],
	])
	spawn_index = 2
	GameState.set_story_checkpoint(2, stage)
	player.heal_full()
	ph = Ph.DONE
	_hint("The smoke rises behind the hill.", func(): return player.global_position.x > 1900.0)

## The hero fell: the fight starts over, now with the Bear if it was already called
func _after_fall() -> void:
	Engine.time_scale = 1.0
	player.story_safe = false
	player.free_switching = false
	if _filter:
		_filter.fade_to(0.0, 0.2)
	if ph in [Ph.DONE, Ph.CAMP]:
		return
	for f in get_tree().get_nodes_in_group("foes"):
		if f.has_meta("ambush"):
			f.remove_from_group("foes")
			f.queue_free()
	_fire_ring._drop_walls()
	AudioManager.set_boss_music(false)
	ph = Ph.ROAD

func _exit_tree() -> void:
	Engine.time_scale = 1.0

# ------------------------------------------------------------------ the camp

func _see_camp() -> void:
	ph = Ph.CAMP
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_clear_hints()
	player.focus_camera_on(Vector2(2960, 230), 60.0)
	await _wait(1.6)
	_trainer.play("talk")
	await DialogueBox.say(self, [
		["trainer", "Old Warrior", "Shield higher! Again! You swing it like a broom!"],
		["hero", "Hero", "A bandit camp... And that old man. He fights like a soldier."],
		["hero", "Hero", "It's him. But why is he teaching bandits?"],
		["hero", "Hero", "Too many eyes. I'll have to go in quietly."],
	])
	_trainer.play("idle")
	end_chapter("chapter3_camp", "Chapter three, part one", GameState.STORY_SCENES["chapter3_camp"])
