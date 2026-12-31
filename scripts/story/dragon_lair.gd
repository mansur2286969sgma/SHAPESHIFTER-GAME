class_name DragonLair
extends StoryLevel

## Behind the door in the tree. The hero and the warrior's daughter: rivers of fire, the hall of
## glass, the necromancer, and then his friend. GameState.world.friends.lair = {step, end}
##   1 the way · 2 the necromancer has been pushed out · 3 the hero is a dragon · 4 it is over

const HALL := 3080.0
const LEFT := 3420.0
const RIGHT := 4320.0
const LAVA := [Rect2(520, 330, 520, 90), Rect2(1300, 330, 620, 90)]

var girl: Ally
var necro: AnimatedSprite2D
var boss: RedBoss
var act := 0
var _busy := false
var _geysers: Array = []
var _shades: Array = []
var _met_glass := false
var _left := 999
var _tint: CanvasModulate

static func data() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("lair") is Dictionary:
		f["lair"] = {"step": 0}
	return f["lair"]

func _setup() -> void:
	level_id = "dragon_lair"
	stage = "demo_lair"
	biome = "lair"
	background = "caves"
	level_end = 4360.0
	camera_top = -140
	camera_bottom = 385
	world_bottom = 620.0
	death_y = 900.0
	solids = [
		[Vector2(-60, -400), Vector2(0, 620), false], [Vector2(4360, -400), Vector2(4420, 620), false],
		[Vector2(0, -400), Vector2(3300, -60), false], [Vector2(3300, -400), Vector2(4360, -130), false],
		[Vector2(0, 300), Vector2(520, 620), false], [Vector2(520, 420), Vector2(1040, 620), false],
		[Vector2(1040, 300), Vector2(1300, 620), false], [Vector2(1300, 420), Vector2(1920, 620), false],
		[Vector2(1920, 300), Vector2(4360, 620), false],
	]
	spawns = [Vector2(90, 270), Vector2(1110, 270), Vector2(2010, 270), Vector2(3150, 270)]

func _decorate() -> void:
	CampProps.wall(self, "lair_wall", Rect2(0, -80, 4360, 520))
	for r in LAVA:
		add_child(Lava.make(r))
	# over the first river: stones that crumble; over the second: crusts of stone that float
	for q in [[580.0, 286.0], [690.0, 250.0], [800.0, 276.0], [910.0, 236.0], [1000.0, 270.0]]:
		var c := CrumblePlatform.new()
		c.platform_size = Vector2(54, 12)
		c.position = Vector2(q[0], q[1])
		c.skin = "shelf_lair_62"
		add_child(c)
		var col := _prop("pillar_lair", q[0], 0.0)
		col.region_enabled = true
		col.region_rect = Rect2(0, 0, col.texture.get_width(), 344.0 - q[1])
		col.position.y = (q[1] + 8.0 + 344.0) * 0.5
		col.z_index = -4
	# the second river carries crusts of cold stone: ride them
	var river := Avalanche.new()
	river.kind = "lava"
	river.speed = 85.0
	river.width = 620.0
	river.drop = 0.0
	river.level = self
	river.position = Vector2(1300, 318)
	add_child(river)
	for x in [740.0, 960.0, 1500.0, 1780.0]:
		_geysers.append([x, 330.0, randf_range(0.5, 2.0)])
	for g in [["gold_0", 200, 300], ["gold_1", 380, 300], ["gold_0", 1180, 300], ["gold_0", 2960, 300], ["gold_1", 3200, 300], ["gold_1", 3500, 300], ["gold_0", 3660, 300], ["gold_1", 4060, 300], ["gold_1", 4240, 300]]:
		_prop(g[0], g[1], g[2]).z_index = -4
	# the hall of glass
	for i in 9:
		var v := _prop("vial_%d" % (1 if i == 4 else 0), 2140.0 + i * 62.0, 300.0)
		v.z_index = -4
		if i == 4 and Settings.lighting:
			Lighting.add_light(v, Color(0.5, 0.85, 1.0), 0.9, 0.9)
	for x in [60.0, 470.0, 1240.0, 1980.0, 2760.0, 3060.0, 3380.0, 4330.0]:
		_fire(x, 300.0, 16.0, 30.0, -3)
	RockShelf.add(self, 3560.0, 3640.0, 212.0, 0, 300.0, "lair")
	RockShelf.add(self, 3830.0, 3910.0, 212.0, 0, 300.0, "lair")
	RockShelf.add(self, 4100.0, 4180.0, 212.0, 0, 300.0, "lair")

func _begin() -> void:
	AudioManager.set_music_state("exploration", "caves")
	GameState.story_slots()
	if int(data()["step"]) < 1:
		data()["step"] = 1
	girl = Ally.make("daughter_excalibur", player.global_position.x - 40.0)
	girl.range_ = 260.0
	add_child(girl)
	_shade_guards()
	if spawn_index == 0:
		_arrive.call_deferred()

func _shade_guards() -> void:
	for f in _shades:
		if is_instance_valid(f):
			f.queue_free()
	_shades.clear()
	for s in [["rogue", 1190.0], ["archer", 1260.0], ["brute", 2620.0], ["rogue", 2700.0], ["rogue", 2820.0], ["archer", 2900.0]]:
		if s[1] < spawns[spawn_index].x:
			continue
		var f := Foe.create(s[0])
		f.shade = true
		f.position = Vector2(s[1], 300.0 - Foe.KINDS[s[0]]["size"].y * 0.5 - 1.0)
		add_child(f)
		_shades.append(f)

func _arrive() -> void:
	PlayerInput.locked = true
	await _wait(0.8)
	await DialogueBox.say(self, [
		["daughter", "Warrior's Daughter", "It's hot. It smells of ash. And there's so much gold that it's boring to look at."],
		["hero", "Hero", "You could have stayed."],
		["daughter", "Warrior's Daughter", "I could have. I've got a sword that's looking for its master, and a friend who holds it like a frying pan. Of course I came."],
		["daughter", "Warrior's Daughter", "Don't touch the lava. I'm serious. I know you."],
	])
	PlayerInput.locked = false

func _tick(delta: float) -> void:
	var at := player.global_position
	for r in LAVA:
		if at.x > r.position.x and at.x < r.end.x and at.y + 24.0 > r.position.y:
			player.hazard_hit(1)
			# always back to the bank: the stone you stood on may be gone already
			if player.current_hp > 0:
				player.global_position = Vector2(r.position.x - 40.0, 270.0)
				player.velocity = Vector2.ZERO
				player.invuln_timer = maxf(player.invuln_timer, 1.0)
	for g in _geysers:
		g[2] -= delta
		if g[2] <= 0.0:
			g[2] = 2.7
			if absf(g[0] - at.x) < 420.0:
				var f := FireRune.new()
				f.delay = 0.8
				f.position = Vector2(g[0], g[1])
				add_child(f)
	# she keeps up: over the fire she appears on the next piece of ground
	if act < 2 and girl and not girl.off:
		var want := at.x - player.facing_direction * 46.0
		for r in LAVA:
			if want > r.position.x - 20.0 and want < r.end.x + 20.0:
				want = r.end.x + 34.0 if at.x > r.end.x - 10.0 else r.position.x - 34.0
		if absf(want - girl.position.x) > 330.0 or LAVA.any(func(r): return (girl.position.x < r.position.x) != (want < r.position.x)):
			girl.position.x = want
			ParticleBurst.spawn_at(self, girl.position + Vector2(0, -20), 8, Color("ffe9a0"), Color.WHITE, 20.0, 70.0, 0.4, 2, 0.0)
		girl.home = want
	if _busy:
		return
	if not _met_glass and at.x > 2330.0 and at.x < 2700.0 and player.is_on_floor():
		_glass()
	elif act == 0 and at.x > HALL + 60.0 and player.is_on_floor():
		if int(data()["step"]) >= 2:
			_wake(true)
		else:
			_meet()
	elif act == 1 and boss and is_instance_valid(boss) and boss.current_health <= boss.max_health * 0.4:
		_thrown_down()

func _glass() -> void:
	_met_glass = true
	if spawn_index >= 3:
		return
	_busy = true
	player.velocity.x = 0.0
	await DialogueBox.say(self, [
		["hero", "Hero", "Glass. There are names on it. \"Miller's son, 14.\" \"A traveller, no name.\" All of them are empty."],
		["daughter", "Warrior's Daughter", "And this one is full. There's a date on it. Next week."],
		["hero", "Hero", "He was already getting ready for the next one."],
		["daughter", "Warrior's Daughter", "Then we've come just in time."],
	])
	_busy = false

# ------------------------------------------------------------------ the necromancer

func _meet() -> void:
	_busy = true
	if spawn_index < 3:
		_reach(3)
	PlayerInput.locked = true
	player.velocity.x = 0.0
	if player.current_form.form_id != "human":
		player.request_transformation_by_id("human")
	girl.off = true
	necro = _person("necromancer", HALL + 260.0, 300.0, "idle")
	necro.flip_h = true
	player.focus_camera_on(Vector2(HALL + 170.0, 200), 60.0)
	await _wait(1.0)
	await DialogueBox.say(self, [
		["necromancer", "Necromancer", "You came by yourself. Thank you. I made tea. It's stupid, I know. I haven't had guests for so long that I've forgotten how it's done."],
		["hero", "Hero", "How many of them were there? In the glass."],
		["necromancer", "Necromancer", "A hundred and six. I know them by name. Do you think I sleep at night?"],
		["daughter", "Warrior's Daughter", "But you get up in the morning and carry on."],
		["necromancer", "Necromancer", "He'll be alone. Do you understand? A thousand years. When I was nine, he covered me with his wing in the cold. Nobody had ever covered me before. How can I just take and die?"],
		["hero", "Hero", "Did you ask him?"],
		["necromancer", "Necromancer", "What?"],
		["hero", "Hero", "If he wants that. At such a price."],
		["necromancer", "Necromancer", "...Forgive me, boy. You're the only one in whom it took root. It won't hurt."],
	])
	PlayerInput.locked = true
	necro.play("cast")
	AudioManager.play_sfx("shadow_shift")
	for i in 5:
		ParticleBurst.spawn_at(self, necro.position.lerp(player.global_position, i / 4.0), 14, Color("6ac8ff"), Color.WHITE, 20.0, 90.0, 0.7, 3, 0.0)
		await _wait(0.12)
	player.story_anim = "kneel"
	await Possession.play(self).finished
	PlayerInput.locked = true
	player.story_anim = ""
	player.trigger_screen_shake(9.0, 0.5)
	ParticleBurst.spawn_at(self, player.global_position, 50, Color("ffb84a"), Color("7df0ff"), 60.0, 260.0, 1.0, 4, 0.0)
	necro.play("hurt")
	await create_tween().tween_property(necro, "position:x", necro.position.x + 120.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).finished
	necro.play("kneel")
	await _wait(0.7)
	await DialogueBox.say(self, [
		["necromancer", "Necromancer", "There was no room... You aren't fighting with them. All these years I was looking for an empty one."],
		["hero", "Hero", "There are no empty ones. You just didn't ask who lives there."],
		["red_dragon", "Red Dragon", "WHAT HAVE YOU DONE TO HIM?!"],
	])
	data()["step"] = 2
	GameState.save_progress()
	await _wake(false)

func _wake(again: bool) -> void:
	_busy = true
	PlayerInput.locked = true
	act = 1
	if spawn_index < 3:
		_reach(3)
	if necro == null:
		necro = _person("necromancer", RIGHT - 30.0, 300.0, "kneel")
	necro.position.x = RIGHT - 30.0
	necro.flip_h = true
	girl.off = false
	girl.home = LEFT + 200.0
	girl.range_ = 900.0
	boss = RedBoss.new()
	boss.arena_left = LEFT
	boss.arena_right = RIGHT
	boss.floor_y = 300.0
	boss.arena_top = -130.0
	boss.position = Vector2(RIGHT - 120.0, 0)
	boss.facing = -1.0
	add_child(boss)
	boss.current_health = mini(boss.current_health, _left)
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(12.0, 1.2)
	player._cam_focus_timer = 0.0
	player.global_position.x = maxf(player.global_position.x, LEFT + 60.0)
	var b := CampProps._body(Vector2(20, 700), false)
	b.position = Vector2(LEFT - 14.0, 0)
	b.add_to_group("lair_wall")
	add_child(b)
	await _wait(1.0)
	if not again:
		await DialogueBox.say(self, [["daughter", "Warrior's Daughter", "When he falls down, hit him together with me! And keep moving!"]])
	AudioManager.set_boss_music(true)
	PlayerInput.locked = false
	_busy = false
	boss.begin()

func _after_fall() -> void:
	_shade_guards()
	for b in get_tree().get_nodes_in_group("lair_wall"):
		b.queue_free()
	for r in get_tree().get_nodes_in_group("boss_projectiles"):
		r.queue_free()
	if boss != null and is_instance_valid(boss):
		_left = boss.current_health + 12
		boss.hud_call("hide_boss_bar", [])
		boss.queue_free()
	boss = null
	act = 0
	_busy = false
	AudioManager.set_boss_music(false)

## He is stronger. And then the wall breaks from the other side
func _thrown_down() -> void:
	_busy = true
	act = 2
	boss.stop()
	PlayerInput.locked = true
	player.velocity = Vector2.ZERO
	for r in get_tree().get_nodes_in_group("boss_projectiles"):
		r.queue_free()
	if player.current_form.form_id != "human":
		player.request_transformation_by_id("human")
	girl.off = true
	var mid := clampf(player.global_position.x, LEFT + 80.0, RIGHT - 300.0)
	player.global_position.x = mid
	player.focus_camera_on(Vector2(mid + 100.0, 200.0), 60.0)
	await create_tween().tween_property(boss, "position", Vector2(mid + 200.0, 160.0), 0.8).finished
	boss.facing = -1.0
	await DialogueBox.say(self, [["red_dragon", "Red Dragon", "Enough. I promised him not to kill you. I'll explain it to him later."]])
	PlayerInput.locked = true
	boss.sprite.play("dragon_fire")
	boss._jet.position = boss.mouth()
	boss._jet.target = player.global_position
	AudioManager.play_sfx("fox_dash")
	create_tween().tween_property(boss._jet, "power", 1.0, 0.3)
	player.story_anim = "kneel"
	player.trigger_screen_shake(10.0, 1.0)
	girl.position.x = player.global_position.x + 26.0
	girl.sprite.flip_h = false
	girl.sprite.play("windup")
	await _wait(1.0)
	await DialogueBox.say(self, [["daughter", "Warrior's Daughter", "I'm holding! I can't hold it for long! Think of something!"], ["hero", "Hero", "I... can't get up..."]])
	PlayerInput.locked = true
	AudioManager.play_sfx("wall_break")
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(14.0, 0.8)
	var blue := AnimatedSprite2D.new()
	blue.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	blue.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/blue_dragon", Vector2i(200, 200), {"fly": {"frames": 8, "fps": 11.0, "loop": true}})
	blue.position = Vector2(LEFT - 160.0, 40)
	blue.z_index = 4
	add_child(blue)
	blue.play("fly")
	ParticleBurst.spawn_at(self, Vector2(LEFT, 80), 60, Color("6e3128"), Color("9fe0ff"), 90.0, 320.0, 1.1, 5, 300.0)
	await create_tween().tween_property(blue, "position", boss.position + Vector2(-90, 10), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).finished
	boss._jet.power = 0.0
	AudioManager.play_sfx("bear_smash")
	player.trigger_screen_shake(14.0, 0.6)
	create_tween().tween_property(boss, "position", Vector2(minf(RIGHT - 60.0, mid + 330.0), 90.0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await create_tween().tween_property(blue, "position", player.global_position + Vector2(-30, -70), 0.9).finished
	girl.sprite.play("idle")
	await DialogueBox.say(self, [
		["hero", "Hero", "You could barely lift your tail!"],
		["blue_dragon", "Blue Dragon", "And I barely flew here. Listen. There's enough strength in me for one good flight. But not enough will. I'm old and I'm tired of being angry."],
		["blue_dragon", "Blue Dragon", "You have the will. Take the rest. Not a drop. All of it. I'm giving it myself, do you hear? Nobody has ever taken it like that before."],
		["hero", "Hero", "And you?"],
		["blue_dragon", "Blue Dragon", "And I'll finally get some sleep. Climb up, girl with the sword. A dragon shouldn't fly alone."],
		["daughter", "Warrior's Daughter", "I'm scared of heights. Just so you know."],
	])
	PlayerInput.locked = true
	for i in 6:
		ParticleBurst.spawn_at(self, blue.position.lerp(player.global_position, i / 5.0), 26, Color("9fe0ff"), Color.WHITE, 20.0, 140.0, 0.9, 4, -20.0)
		blue.modulate = Color(1, 1, 1).lerp(Color(2.5, 3.0, 3.5, 0.0), (i + 1) / 6.0)
		AudioManager.play_sfx_pitch("star", 0.7 + i * 0.12, 0.0)
		await _wait(0.22)
	var layer := CanvasLayer.new()
	layer.layer = 46
	add_child(layer)
	var white := ColorRect.new()
	white.color = Color(0.86, 0.97, 1.0, 0.0)
	white.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(white)
	AudioManager.play_sfx("transform_first")
	await create_tween().tween_property(white, "color:a", 1.0, 1.0).finished
	data()["step"] = 3
	GameState.unlock_story_form("dragon", 4)
	GameState.save_progress()
	boss.hud_call("hide_boss_bar", [])
	go_to_stage("demo_dragon")


## A river of fire
class Lava extends Node2D:
	var size := Vector2.ZERO
	var _t := 0.0

	static func make(r: Rect2) -> Lava:
		var l := Lava.new()
		l.position = r.position
		l.size = r.size
		return l

	func _ready() -> void:
		z_index = 2
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
		if Settings.lighting:
			for i in int(size.x / 170.0) + 1:
				Lighting.add_light(self, Color(1.0, 0.5, 0.2), 0.9, 1.2, Vector2(60.0 + i * 170.0, -10.0))

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0, 6, size.x, size.y), Color("8a1f14"))
		draw_rect(Rect2(0, 30, size.x, size.y - 24), Color("5a1210"))
		var x := 0.0
		while x < size.x:
			var h := roundf(sin(x * 0.05 + _t * 1.6) * 2.5 + sin(x * 0.021 - _t) * 2.0)
			draw_rect(Rect2(x, h, 8, 14), Color("e8542c"))
			draw_rect(Rect2(x, h, 8, 5), Color("ffb03c"))
			draw_rect(Rect2(x, h, 8, 2), Color("fff0a0"))
			x += 8.0
		for i in int(size.x / 60.0):
			var k := fmod(_t * 0.5 + i * 0.37, 1.0)
			var r := 7.0 * sin(k * PI)
			draw_circle(Vector2(i * 60.0 + 24.0 + (i % 3) * 9.0, 12.0 - k * 6.0), r, Color("ff9a3c"))
			draw_circle(Vector2(i * 60.0 + 23.0 + (i % 3) * 9.0, 10.0 - k * 6.0), r * 0.45, Color("ffe08a"))
