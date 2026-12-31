class_name Chapter2
extends StoryLevel

## Chapter 2: the road with the guide, an ambush, the wizard and his bear, the mark, the rage.

const ARENA_L := 2620.0
const ARENA_R := 3420.0

var _guide: AnimatedSprite2D
var _wizard: WizardBoss
var _bear: BearBoss
var _wizard_man: AnimatedSprite2D     # after the pendant breaks
var _bear_man: AnimatedSprite2D
var _walls: Array = []
## 0 wizard, 1 bear, 2 wizard again, 3 pendant broken
var boss_phase := 0
var _fighting := false
var _seen_intro := false
var _can_touch := false
var rage: RageSequence = null
var _guide_hidden := false
var _said_gap := false

func _setup() -> void:
	level_id = "chapter2"
	stage = "chapter2"
	time = "night"
	level_end = 3500.0
	solids = [
		[Vector2(-60, -500), Vector2(0, 380), false],
		[Vector2(0, 300), Vector2(760, 380), false],
		[Vector2(760, 262), Vector2(860, 380), false],
		[Vector2(860, 300), Vector2(1700, 380), false],       # ambush
		[Vector2(1120, 236), Vector2(1220, 248), true],
		[Vector2(1700, 256), Vector2(1780, 380), false],
		[Vector2(1780, 210), Vector2(1900, 380), false],
		[Vector2(2210, 240), Vector2(2460, 380), false],      # after the gap
		[Vector2(2460, 300), Vector2(3500, 380), false],      # circle of stones
		[Vector2(3500, -500), Vector2(3560, 380), false],
	]
	spawns = [Vector2(120, 270), Vector2(890, 270), Vector2(1830, 180), Vector2(2500, 270), Vector2(2900, 270)]

func _decorate() -> void:
	_prop("broken_cart", 560.0, 300.0)
	_prop("bandit_banner", 1560.0, 300.0)
	_prop("palisade", 1620.0, 300.0)
	for spec in [[2690.0, 1], [2810.0, 0], [2950.0, 2], [3090.0, 0], [3230.0, 1], [3350.0, 0]]:
		_prop("standing_stone_%d" % spec[1], spec[0], 300.0, spec[1] == 1)
	_guide = _person("guide", 90.0, 300.0)
	add_child(SwingVine.make(2062, -40, 190).grow_tree())
	add_child(WeaponChest.make("chapter2_ledge", "axe", Vector2(1170, 236)))

func _build_checkpoints() -> void:
	# the last one is only a save point after the fight, not a lantern
	var all := spawns
	spawns = all.slice(0, 4)
	super._build_checkpoints()
	spawns = all

func _build_encounters() -> void:
	var ambush := Encounter.new().setup(940.0, 1500.0, 300.0, [
		[["rogue", 1300.0], ["archer", 1440.0]], [["brute", 1460.0], ["wolf", 980.0]]])
	ambush.started.connect(func():
		_guide_hidden = true
		_shout("Ambush! I'll hide!"))
	ambush.cleared.connect(func():
		_guide_hidden = false
		_shout("Well done, lad!"))
	encounters = [ambush]

func _begin() -> void:
	AudioManager.set_music_state("exploration", "forest")
	_guide.position.x = player.global_position.x - 40.0
	if spawn_index == 0:
		_opening.call_deferred()
	elif spawn_index == 4:
		boss_phase = 3
		_place_people(Vector2(3150, 277), Vector2(3020, 277))
		_guide.position = Vector2(2850, 277)
		_offer_touch()

func _opening() -> void:
	PlayerInput.locked = true
	await _wait(1.0)
	_guide.play("talk")
	await DialogueBox.say(self, [
		["guide", "Guide", "The wizard lives beyond the forest, in the circle of old stones."],
		["hero", "Hero", "Stay close to me."],
		["guide", "Guide", "If it gets hot, I'll hide. I'm no fighter."],
	])
	_guide.play("idle")

## A short line over the guide's head
func _shout(text: String) -> void:
	var l := GamePopup.label(tr(text), 8, Color(1.0, 0.95, 0.8))
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	l.add_theme_constant_override("outline_size", 4)
	l.z_index = 20
	add_child(l)
	l.position = _guide.position + Vector2(-l.get_minimum_size().x * 0.5, -42)
	var tw := l.create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)

# ------------------------------------------------------------------ the guide walks along

func _tick(delta: float) -> void:
	if rage == null and boss_phase < 3 and not _talking:
		_move_guide(delta)
	if not _said_gap and player.global_position.x > 1790.0 and spawn_index < 3:
		_said_gap = true
		_shout("Fly over, I know a way around!")
	if not _fighting and boss_phase < 3 and not _talking and player.global_position.x > ARENA_L + 60.0:
		_start_fight()
	if _can_touch and not _talking and absf(player.global_position.x - _bear_man.position.x) < 46.0 and PlayerInput.is_action_just_pressed("interact"):
		_touch()

func _move_guide(delta: float) -> void:
	var goal := player.global_position.x - 44.0 * player.facing_direction
	if _guide_hidden:
		goal = 880.0
	if _fighting:
		goal = ARENA_L - 90.0
	var dx := goal - _guide.position.x
	if absf(dx) > 700.0 or (absf(dx) > 260.0 and not _guide_hidden and not _fighting):
		# he knows short cuts: appears a little behind, out of sight
		_guide.position.x = player.global_position.x - 260.0 * signf(dx)
	if absf(dx) > 16.0:
		_guide.position.x += signf(dx) * minf(absf(dx), (170.0 if absf(dx) < 60.0 else 250.0) * delta)
		_guide.flip_h = dx < 0.0
		if _guide.animation != "walk":
			_guide.play("walk")
	elif _guide.animation == "walk":
		_guide.play("idle")
		_guide.flip_h = player.global_position.x < _guide.position.x
	var q := PhysicsRayQueryParameters2D.create(Vector2(_guide.position.x, player.global_position.y - 110.0), Vector2(_guide.position.x, 460.0), 2)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	_guide.visible = not hit.is_empty()   # over the chasm there is nothing to stand on
	if _guide.visible:
		_guide.position.y = move_toward(_guide.position.y, hit["position"].y - 23.0, 260.0 * delta)

# ------------------------------------------------------------------ the fight

func _start_fight() -> void:
	_fighting = true
	for x in [ARENA_L - 12.0, ARENA_R + 12.0]:
		var b := StaticBody2D.new()
		b.collision_layer = 2
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(16, 800)
		cs.shape = r
		b.add_child(cs)
		b.position = Vector2(x, -100)
		add_child(b)
		var f := FireFX.make(20.0, 80.0)
		f.position = Vector2(0, 400)
		b.add_child(f)
		_walls.append(b)
	if boss_phase == 1:
		_spawn_wizard(true)
		_wizard.shield_up(Vector2(3020, 150))
		_spawn_bear()
		return
	_spawn_wizard(boss_phase == 2)
	if boss_phase == 0 and not _seen_intro:
		_seen_intro = true
		_talking = true
		PlayerInput.locked = true
		player.velocity.x = 0.0
		await DialogueBox.say(self, [
			["hero", "Hero", "Why did you set the bandits on my village?"],
			["wizard", "Wizard", "Leave. Or stay among these stones forever."],
		])
		_talking = false
	AudioManager.set_boss_music(true)
	hud.show_boss_intro(tr("WIZARD"), tr("Master of the old stones"))
	_wizard.begin()

func _spawn_wizard(second: bool) -> void:
	_wizard = WizardBoss.new()
	_wizard.second_phase = second
	_wizard.arena_left = ARENA_L
	_wizard.arena_right = ARENA_R
	_wizard.floor_y = 300.0
	_wizard.position = Vector2(3100, 277)
	add_child(_wizard)
	_wizard.half.connect(_on_half)
	_wizard.beaten.connect(_on_wizard_beaten)

func _spawn_bear() -> void:
	_bear = BearBoss.new()
	_bear.arena_left = ARENA_L
	_bear.arena_right = ARENA_R
	_bear.floor_y = 300.0
	_bear.position = Vector2(clampf(player.global_position.x + 260.0, ARENA_L + 60.0, ARENA_R - 60.0), 277)
	add_child(_bear)
	_bear.beaten.connect(_on_bear_beaten)
	_bear.show_bar()
	AudioManager.set_boss_music(true)
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(6.0, 0.6)

func _clear_shots() -> void:
	for b in get_tree().get_nodes_in_group("boss_projectiles"):
		b.queue_free()

func _on_half() -> void:
	boss_phase = 1
	_talking = true
	_clear_shots()
	PlayerInput.locked = true
	_wizard.shield_up(Vector2(3020, 150))
	await _wait(0.5)
	await DialogueBox.say(self, [
		["wizard", "Wizard", "Enough! Rise, beast!"],
		["hero", "Hero", "That pendant on his chest... it's glowing!"],
	])
	_talking = false
	hud.show_boss_intro(tr("GREAT BEAR"), tr("Called by the pendant"))
	_spawn_bear()

func _on_bear_beaten(_b: StoryBoss) -> void:
	boss_phase = 2
	_talking = true
	PlayerInput.locked = true
	var at := _bear.global_position
	_bear.play("hurt")
	await _wait(0.6)
	player.trigger_screen_shake(4.0, 0.3)
	ShockRing.spawn(self, at, Color(0.5, 0.95, 1.0), 60.0, 0.5, 3.0)
	ParticleBurst.spawn_at(self, at, 34, Color(0.45, 0.3, 0.2), Color(0.5, 0.95, 1.0), 50.0, 190.0, 0.8, 4, 60.0)
	AudioManager.play_sfx("transform_first")
	_bear.queue_free()
	_bear_man = _person("bear_man", at.x, 300.0, "kneel")
	await _wait(0.8)
	await DialogueBox.say(self, [
		["hero", "Hero", "It's... a man?!"],
		["wizard", "Wizard", "Useless beast. I'll finish this myself."],
	])
	_talking = false
	player.heal_full()
	_wizard.queue_free()
	_spawn_wizard(true)
	_wizard.position = Vector2(3020, 240)
	_wizard.begin()

func _on_wizard_beaten(_b: StoryBoss) -> void:
	boss_phase = 3
	_talking = true
	_clear_shots()
	PlayerInput.locked = true
	AudioManager.set_boss_music(false)
	_wizard.play("hurt")
	_wizard.modulate.a = 1.0
	create_tween().tween_property(_wizard, "position:y", 277.0, 0.4)
	await _wait(0.7)
	# the pendant breaks
	var at := Vector2(_wizard.position.x, 273.0)
	for i in 3:
		ShockRing.spawn(self, at, Color(1.0, 0.25, 0.35), 20.0 + i * 16.0, 0.3, 2.0)
		AudioManager.play_sfx("worm_clang")
		player.trigger_screen_shake(3.0 + i * 2.0, 0.2)
		await _wait(0.35)
	ParticleBurst.spawn_at(self, at, 40, Color(1.0, 0.2, 0.3), Color(1.0, 0.85, 0.9), 60.0, 260.0, 0.9, 3, 260.0)
	AudioManager.play_sfx("ice_break")
	_wizard.queue_free()
	for w in _walls:
		w.queue_free()
	_walls.clear()
	var bx := _bear_man.position.x if _bear_man else at.x - 90.0
	if absf(bx - at.x) < 60.0:
		at.x = clampf(bx + 90.0, ARENA_L + 40.0, ARENA_R - 40.0)
	_place_people(at, Vector2(bx, 277.0))
	_guide.visible = true
	_guide.position = Vector2(clampf(player.global_position.x - 60.0, ARENA_L, ARENA_R), 277.0)
	_guide.play("idle")
	_guide.flip_h = false
	await _wait(1.0)
	await DialogueBox.say(self, [
		["wizard_free", "Wizard", "Where am I?.. What have I done?"],
		["hero", "Hero", "You set the bandits on us. You sent a bear at me!"],
		["wizard_free", "Wizard", "I remember nothing. Only the pendant, and then darkness."],
		["guide", "Guide", "So the pendant ruled him. And who is this man?"],
		["wizard_free", "Wizard", "I don't know him. I have never seen him before."],
		["hero", "Hero", "There is a mark on his arm. I have the same one on my neck!"],
	])
	spawn_index = 4
	GameState.set_story_checkpoint(4, stage)
	_offer_touch()

func _place_people(wizard_at: Vector2, bear_at: Vector2) -> void:
	_wizard_man = _person("wizard_free", wizard_at.x, 300.0, "kneel")
	if _bear_man == null:
		_bear_man = _person("bear_man", bear_at.x, 300.0, "kneel")

func _offer_touch() -> void:
	_talking = false
	_can_touch = true
	if Settings.lighting:
		Lighting.add_light(_bear_man, Color(0.4, 0.95, 1.0), 0.9, 0.45, Vector2(6, 6))
	_hint("Come up to the kneeling man and touch the mark: [E].", func(): return not _can_touch, true)

func _after_fall() -> void:
	if not _fighting:
		return
	_fighting = false
	_clear_shots()
	hud.hide_boss_bar()
	AudioManager.set_boss_music(false)
	for b in [_wizard, _bear]:
		if is_instance_valid(b):
			b.queue_free()
	for w in _walls:
		w.queue_free()
	_walls.clear()

# ------------------------------------------------------------------ the mark

func _touch() -> void:
	_can_touch = false
	_talking = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	player.facing_direction = signf(_bear_man.position.x - player.global_position.x)
	player.update_facing_visuals()
	player.story_anim = "pickup"
	await DialogueBox.say(self, [["hero", "Hero", "Our marks... they are glowing!"]])
	PlayerInput.locked = true
	player.story_anim = ""
	rage = RageSequence.new()
	rage.level = self
	rage.left = ARENA_L - 60.0
	rage.right = ARENA_R + 40.0
	rage.people = {"guide": _guide, "wizard": _wizard_man, "bear_man": _bear_man}
	add_child(rage)
	rage.finished.connect(func(): go_to_stage("chapter2_cave"))
	rage.start(_bear_man.position + Vector2(8, -2))
