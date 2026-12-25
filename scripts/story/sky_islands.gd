class_name SkyIslands
extends StoryLevel

## The islands of the winged people. The way up: warm air for the wings, clouds that sink,
## rings, guards. Then the square: the white-winged one fights too, and loses. The hero is thrown
## down, lets go and comes back as an eagle.

const FLOOR := 100.0
const LEFT := 3700.0
const RIGHT := 4520.0

var white: AnimatedSprite2D
var boss: WingBoss
var act := 0                       # 0 the way, 1 the first fight, 2 the fall, 3 the second fight, 4 over
var _guards: Array = []
var _spots := [[1450, 90], [1580, 60], [2330, 50], [2480, 20], [2860, -270], [3290, -240]]
var _busy := false
var _white_t := 3.0
var _people_: Array = []
var _follow := true
var _left := 999                   # what the boss still had when the hero fell: a fall doesn't undo the fight

func _setup() -> void:
	level_id = "sky_islands"
	stage = "demo_sky"
	time = "day"
	background = "heaven"
	biome = "heaven"
	level_end = 4640.0
	camera_top = -620
	camera_bottom = 400
	world_bottom = 460.0
	death_y = 900.0
	for i in [[0, 460, 300], [650, 900, 180], [1290, 1640, 200], [2220, 2560, 160], [2750, 3000, -160], [3170, 3420, -120], [3700, 4520, 100]]:
		solids.append([Vector2(i[0], i[2]), Vector2(i[1], i[2] + (64 if i[1] - i[0] < 500 else 90)), false])
	solids.append([Vector2(-60, -900), Vector2(0, 700), false])
	spawns = [Vector2(90, 270), Vector2(1330, 170), Vector2(2790, -190), Vector2(3750, 70)]

func _decorate() -> void:
	for c in [[985, 160, 0], [1090, 120, 0], [1195, 160, 0], [1740, 190, 1], [3085, -140, 0], [3540, 40, 1]]:
		add_child(Cloud.make(Vector2(c[0], c[1]), c[2]))
	for u in [[555, 210, 320], [2652, -20, 440], [3482, 0, 330]]:
		var z := UpdraftZone.new()
		z.zone_size = Vector2(150, u[2])
		z.position = Vector2(u[0], u[1])
		add_child(z)
	var m := MovingPlatform.new()
	m.size = Vector2(64, 12)
	m.travel = Vector2(150, -20)
	m.period = 4.4
	m.position = Vector2(1850, 170)
	add_child(m)
	for r in [[2090, 60], [2190, 40]]:
		var g := GrappleRing.new()
		g.position = Vector2(r[0], r[1])
		add_child(g)
	for q in [["sky_pillar_0", 60, 300], ["sky_pillar_1", 380, 300], ["sky_pillar_1", 690, 180], ["sky_pillar_0", 1310, 200], ["sky_pillar_0", 1610, 200], ["sky_pillar_1", 1470, 200], ["sky_pillar_0", 2250, 160], ["sky_pillar_1", 2400, 160], ["sky_pillar_0", 2530, 160], ["sky_pillar_1", 2970, -160], ["sky_pillar_0", 3200, -120],
			["sky_pillar_0", 3730, 100], ["sky_pillar_1", 3900, 100], ["sky_pillar_0", 4100, 100], ["sky_pillar_1", 4300, 100], ["sky_pillar_0", 4490, 100]]:
		_prop(q[0], q[1], q[2])
	# those he has shut in
	for x in [3990.0, 4030.0, 4230.0]:
		var a := _person("birdman_white", x, FLOOR, "kneel")
		a.modulate = Color(0.86, 0.9, 1.0)
		a.scale = Vector2(0.85, 0.85)
		a.position.y = FLOOR - 19.0
		a.z_index = -3
		_people_.append(a)
	if bool(SkyGuest.data().get("taken", false)):
		_people_.append(_person("guide", 4190.0, FLOOR + 7.0, "sit"))

func _begin() -> void:
	AudioManager.set_music_state("exploration", "sky")
	white = SkyGuest.flyer("birdman_white", player.global_position + Vector2(-60, 20), "fly")
	add_child(white)
	_put_guards()
	if spawn_index == 0:
		_arrive.call_deferred()

func _arrive() -> void:
	PlayerInput.locked = true
	await _wait(0.8)
	await DialogueBox.say(self, [
		["birdman_white", "White-Winged", "We're here. You looked down after all."],
		["hero", "Hero", "Just once. The whole time."],
		["birdman_white", "White-Winged", "I can't carry you further, the wing is shaking. But the warm air can. Open your wings over it."],
		["birdman_white", "White-Winged", "The clouds hold too. For a moment. Don't stand and think on them."],
	])
	_hint("[Space] in the air, then hold: wings. Warm air lifts them.", func(): return player.global_position.x > 640.0)

func _put_guards() -> void:
	for g in _guards:
		if is_instance_valid(g):
			g.queue_free()
	_guards.clear()
	for s in _spots:
		if s[0] > spawns[spawn_index].x - 100.0:
			var g := SkyGuard.make(Vector2(s[0], s[1]))
			add_child(g)
			_guards.append(g)

func _after_fall() -> void:
	_put_guards()
	if act == 1 or act == 3:
		# the fight goes on from its beginning, the fall is not lived through twice
		_left = boss.current_health + 4
		boss.stop()
		boss.queue_free()
		boss = null
		var a := act
		act = 0
		_fight.call_deferred(a == 3)

func _tick(delta: float) -> void:
	var at := player.global_position
	# the clouds below give him back
	if at.y > 440.0 and act != 2:
		player.hazard_hit(1)
	if _follow and white and act == 0:
		var want := at + Vector2(-player.facing_direction * 58.0, -44.0)
		white.position = white.position.lerp(want, 1.0 - exp(-2.4 * delta))
		white.flip_h = at.x < white.position.x
		if white.animation != &"fly":
			white.play("fly")
	if act == 0 and not _busy and at.x > LEFT + 90.0 and player.is_on_floor():
		_meet()
	if act == 1 and boss and not _busy:
		_help(delta)
		if boss.current_health <= boss.max_health * 0.55:
			_thrown()

# ------------------------------------------------------------------ the square

func _meet() -> void:
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_make_boss()
	boss.position = Vector2(LEFT + 380.0, FLOOR - 200.0)
	boss.play("fly")
	focus(Vector2(LEFT + 300.0, 20.0), 3.0)
	await create_tween().tween_property(boss, "position:y", FLOOR - 23.0, 1.2).set_trans(Tween.TRANS_QUAD).finished
	boss.play("idle")
	var taken := bool(SkyGuest.data().get("taken", false))
	await DialogueBox.say(self, [
		["birdman_black", "Black-Winged", "You came back. And brought an earth child with you."],
		["birdman_white", "White-Winged", "Let them go. Your quarrel is with me."],
		["guide", "Guide", "Boy! You look thin. Did you eat?"] if taken else ["birdman_black", "Black-Winged", "I have no quarrel with you. I have an order here. And you break it."],
		["hero", "Hero", "I'm fine! Hold on, I'll be quick!" if taken else "There are two of us."],
		["birdman_black", "Black-Winged", "In the sky everyone is alone."],
	])
	_busy = false
	_fight(false)

func _make_boss() -> void:
	boss = WingBoss.new()
	boss.arena_left = LEFT + 20.0
	boss.arena_right = RIGHT - 10.0
	boss.floor_y = FLOOR
	boss.high_y = FLOOR - 230.0
	boss.position = Vector2(LEFT + 420.0, FLOOR - 23.0)
	add_child(boss)
	boss.beaten.connect(_beaten)

func focus(at: Vector2, t: float) -> void:
	player.focus_camera_on(at, t)

func _fight(second: bool) -> void:
	if boss == null:
		_make_boss()
	act = 3 if second else 1
	if second:
		boss.second = true
		boss.current_health = int(boss.max_health * 0.55)
	boss.current_health = mini(boss.current_health, _left)
	AudioManager.set_boss_music(true)
	if spawn_index < 3:
		_reach(3)
	white.play("fly")
	if second:
		white.position = Vector2(LEFT + 60.0, FLOOR - 51.0)
		white.play("kneel")
	boss.begin()

## The white-winged one strikes from time to time
func _help(delta: float) -> void:
	_white_t -= delta
	var side := signf(boss.global_position.x - white.position.x)
	if _white_t > 0.5:
		var want := boss.global_position + Vector2(-side * 120.0, -70.0 + sin(_white_t * 3.0) * 10.0)
		white.position = white.position.lerp(want, 1.0 - exp(-1.8 * delta))
		if white.animation != &"fly":
			white.play("fly")
	elif _white_t > 0.0:
		white.play("dive")
		white.position = white.position.lerp(boss.global_position + Vector2(-side * 20.0, -10.0), 1.0 - exp(-9.0 * delta))
	else:
		_white_t = randf_range(3.2, 4.6)
		boss.take_damage(1, "White wings")
		ParticleBurst.spawn_at(self, boss.global_position, 10, Color("f4f1e6"), Color.WHITE, 40.0, 150.0, 0.5, 3, 40.0)
	white.flip_h = side < 0.0

func _thrown() -> void:
	_busy = true
	act = 2
	_left = 999
	boss.stop()
	PlayerInput.locked = true
	_clear_hints()
	player.velocity = Vector2.ZERO
	if player.current_form.form_id != "human":
		player.request_transformation_by_id("human")
	await _wait(0.5)
	# first the white one
	boss.facing = signf(white.position.x - boss.position.x)
	boss.play("windup")
	boss._update_look(0.0)
	await create_tween().tween_property(white, "position", boss.position + Vector2(boss.facing * 50.0, -26.0), 0.35).finished
	boss.play("attack")
	AudioManager.play_sfx("bear_smash")
	player.trigger_screen_shake(7.0, 0.3)
	white.play("hurt")
	ParticleBurst.spawn_at(self, white.position, 24, Color("f4f1e6"), Color("c8d0dc"), 50.0, 200.0, 0.9, 3, 80.0)
	await create_tween().tween_property(white, "position", Vector2(LEFT + 60.0, FLOOR - 51.0), 0.6).set_trans(Tween.TRANS_QUAD).finished
	white.play("kneel")
	white.flip_h = false
	await DialogueBox.say(self, [["birdman_black", "Black-Winged", "Again. How many times do I have to win?"], ["birdman_white", "White-Winged", "Run... please..."], ["birdman_black", "Black-Winged", "And you, earth child. You wear our wings. Let's see if they are yours."]])
	PlayerInput.locked = true
	# then the hero
	player.set_physics_process(false)
	player.anim_sprite.play("hurt")
	boss.play("grab")
	var by := Vector2(0, -34)
	await create_tween().tween_property(boss, "position", player.global_position + by, 0.35).finished
	AudioManager.play_sfx("bird_dive")
	var up := create_tween().set_parallel()
	var to := Vector2(RIGHT + 90.0, FLOOR - 330.0)
	up.tween_property(boss, "position", to + by, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	up.tween_property(player, "global_position", to, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await up.finished
	await DialogueBox.say(self, [["birdman_black", "Black-Winged", "The one who has wings doesn't fall. Goodbye."]])
	PlayerInput.locked = true
	player.anim_sprite.play("fall")
	await create_tween().tween_property(player, "global_position:y", FLOOR + 260.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).finished
	await LettingGo.play(self).finished
	_eagle_comes()

func _eagle_comes() -> void:
	GameState.unlock_story_form("bird", 3)
	player.available_forms["bird"].unlocked = true
	player.global_position = Vector2(LEFT + 210.0, FLOOR + 210.0)
	player.set_physics_process(true)
	player.velocity = Vector2.ZERO
	player.invuln_timer = 3.0
	player.heal_full()
	player.apply_form(player.available_forms["bird"], false)
	player.flight_time_remaining = 3.6
	PlayerInput.locked = true
	player.set_physics_process(false)
	player.anim_sprite.play("fly")
	boss.position = Vector2(LEFT + 470.0, FLOOR - 23.0)
	boss.play("idle")
	AudioManager.play_sfx("bird_dive")
	await create_tween().tween_property(player, "global_position", Vector2(LEFT + 250.0, FLOOR - 130.0), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).finished
	ParticleBurst.spawn_at(self, player.global_position, 30, Color("7df0ff"), Color("fff2b0"), 60.0, 220.0, 0.9, 3, 0.0)
	player.set_physics_process(true)
	await DialogueBox.say(self, [["birdman_white", "White-Winged", "He let go..."], ["birdman_black", "Black-Winged", "An eagle? In an earth child?!"]])
	_hint("You are the eagle: [Animal2]. Attack strikes with talons, [L] dives. When the wind presses you down, turn back into a man.", func(): return act != 3)
	_busy = false
	_fight(true)

# ------------------------------------------------------------------ the end

func _beaten(_b: StoryBoss) -> void:
	act = 4
	_busy = true
	boss.set_gust(false)
	AudioManager.set_boss_music(false)
	_clear_hints()
	PlayerInput.locked = true
	await _wait(0.3)
	boss.sprite.modulate = Color.WHITE
	boss.play("hurt")
	await create_tween().tween_property(boss, "position:y", FLOOR - 23.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).finished
	player.trigger_screen_shake(6.0, 0.3)
	boss.play("kneel")
	AudioManager.play_sfx("wall_break")
	await _wait(1.0)
	if player.current_form.form_id != "human":
		player.request_transformation_by_id("human")
	white.play("idle")
	var taken := bool(SkyGuest.data().get("taken", false))
	await DialogueBox.say(self, [
		["birdman_black", "Black-Winged", "Finish it. That's how it's done here."],
		["hero", "Hero", "Where I live it isn't."],
		["birdman_white", "White-Winged", "Nobody will finish anybody. You can stay. You can answer for it. Together with everyone."],
		["birdman_black", "Black-Winged", "Answer? You still don't understand anything. And you, eagle... We'll meet again. In the sky there are few roads."],
	])
	PlayerInput.locked = true
	boss.play("fly")
	AudioManager.play_sfx("bird_dive")
	boss.sprite.flip_h = false
	await create_tween().tween_property(boss, "position", Vector2(RIGHT + 420.0, FLOOR - 460.0), 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).finished
	for a in _people_:
		if a.animation == &"kneel":
			a.play("idle")
	AudioManager.play_sfx("achievement")
	var last: Array = [
		["birdman_white", "White-Winged", "He flew away. He'll be alone for a long time. I'm even sorry for him."],
		["birdman_white", "White-Winged", "They ask me to stay. Someone has to teach the young ones not to be afraid. Now I know how."],
		["birdman_white", "White-Winged", "You are ours now, too. One eagle, one roof. Even if the roof is a cloud."],
	]
	if taken:
		last.append_array([["guide", "Guide", "Cools, warms, binds. You remembered! I'm proud, boy. I'd cry, but the wind dries it."], ["guide", "Guide", "Let's go home. The soup up here smells of nothing."]])
	else:
		last.append(["hero", "Hero", "If you get bored, come down. We have soup."])
	await DialogueBox.say(self, last)
	SkyGuest.data()["step"] = 7
	SkyGuest.data()["taken"] = false
	GameState.world["fire"] = WorldLevel.HOME_FIRE
	GameState.world["day"] = int(GameState.world["day"]) + 1
	GameState.world["clock"] = 0.05
	PlayerInput.locked = true
	go_to_stage("demo_world")


## A cloud one can stand on: it sinks slowly under the feet and rises again
class Cloud extends AnimatableBody2D:
	var look := 0
	var _y := 0.0
	var _sink := 0.0

	static func make(at: Vector2, k: int) -> Cloud:
		var c := Cloud.new()
		c.position = at
		c.look = k
		return c

	func _ready() -> void:
		collision_layer = 2
		collision_mask = 0
		sync_to_physics = false
		_y = position.y
		var w: float = [60.0, 96.0, 144.0][look]
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(w, 10)
		cs.shape = r
		cs.position.y = 5
		cs.one_way_collision = true
		add_child(cs)
		add_child(CampProps.picture("cloud_%d" % look, Vector2(0, 9), 0))

	func _physics_process(delta: float) -> void:
		var p := get_tree().get_first_node_in_group("player") as Player
		var on: bool = p != null and p.is_on_floor() and absf(p.global_position.x - position.x) < 80.0 and absf(p.global_position.y + 24.0 - position.y) < 12.0
		_sink = clampf(_sink + (46.0 if on else -60.0) * delta, 0.0, 90.0)
		position.y = _y + _sink + sin(Time.get_ticks_msec() * 0.0015 + _y) * 2.0
