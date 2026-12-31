class_name SeaCave
extends StoryLevel

## The cave under the sea. The blue dragon lies here; three thorns of the necromancer drink his
## power: one high up, one at the bottom of a pool, one behind a cracked wall. Whatever they have
## drunk gets out when they break. Then he tells where the marks come from.
## GameState.world.friends.blue = {step, thorns: [], breath}

const FLOOR := 300.0
const DRAGON := Vector2(1960, 300)
## id: [place, how it is broken]
const THORNS := {
	"high": [Vector2(1452, -20), "claws"],
	"deep": [Vector2(2400, 640), "water"],
	"stone": [Vector2(2880, 300), "bear"],
}
const POOLS := [Rect2(420, 322, 480, 238), Rect2(2230, 322, 330, 318)]
const SPILL := {
	"high": [["rogue", 1700.0], ["rogue", 1790.0]],
	"deep": [["wolf", 2060.0], ["wolf", 2130.0], ["archer", 1700.0]],
	"stone": [["brute", 2150.0], ["rogue", 1720.0]],
}
const LAST := [["brute", 1700.0], ["brute", 2180.0], ["rogue", 1620.0], ["archer", 1520.0]]

var dragon: AnimatedSprite2D
var _thorns := {}
var _cords := {}
var _shades: Array = []
var _busy := false
var _final := false
var _seen := false
var _pull := 0

static func data() -> Dictionary:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("blue") is Dictionary:
		f["blue"] = {"step": 0, "thorns": []}
	if not f["blue"].get("thorns") is Array:
		f["blue"]["thorns"] = []
	return f["blue"]

## His gift: the hero needs no air under water
static func gift() -> bool:
	return bool(data().get("breath", false))

func _setup() -> void:
	level_id = "sea_cave"
	stage = "demo_cave"
	biome = "caves"
	background = "caves"
	level_end = 3060.0
	camera_top = -470
	camera_bottom = 720
	world_bottom = 860.0
	death_y = 1300.0
	solids = [
		[Vector2(-60, -500), Vector2(0, 860), false], [Vector2(3000, -500), Vector2(3060, 860), false],
		[Vector2(0, -500), Vector2(900, 60), false], [Vector2(900, -500), Vector2(1380, 120), false],
		[Vector2(1380, -500), Vector2(2640, -280), false], [Vector2(2640, -500), Vector2(3000, 160), false],
		[Vector2(620, 60), Vector2(720, 440), false],             # one has to dive under it
		[Vector2(0, 300), Vector2(420, 860), false], [Vector2(420, 560), Vector2(900, 860), false],
		[Vector2(900, 300), Vector2(2230, 860), false], [Vector2(2230, 640), Vector2(2560, 860), false],
		[Vector2(2560, 300), Vector2(3000, 860), false],
		[Vector2(1380, -20), Vector2(1540, -4), true],
	]
	spawns = [Vector2(90, 270), Vector2(960, 270)]

func _build_checkpoints() -> void: pass

func _decorate() -> void:
	CampProps.wall(self, "mine_wall", Rect2(0, 40, 3000, 620))
	CampProps.wall(self, "mine_wall", Rect2(1376, -290, 1270, 340))
	for r in POOLS:
		_water(r)
	for p in [[1500.0, 1566.0, 228.0], [1590.0, 1650.0, 156.0], [1480.0, 1540.0, 84.0], [1570.0, 1624.0, 14.0]]:
		RockShelf.add(self, p[0], p[1], p[2], 0, 300.0)
	for q in [[2236.0, 2276.0, 560.0], [2520.0, 2558.0, 480.0], [2236.0, 2270.0, 400.0], [860.0, 898.0, 420.0]]:
		RockShelf.add(self, q[0], q[1], q[2], -1 if q[0] == 2236.0 else 1)
	for c in [["sea_crystal_0", 180, 300], ["sea_crystal_1", 330, 300], ["coral_0", 480, 560], ["sea_weed", 540, 560], ["coral_1", 780, 560], ["sea_weed", 830, 560], ["sea_crystal_1", 1010, 300], ["coral_2", 1100, 300],
			["sea_crystal_0", 1240, 300], ["sea_crystal_0", 1700, 300], ["coral_0", 1790, 300], ["sea_crystal_1", 2180, 300], ["sea_weed", 2300, 640], ["coral_2", 2350, 640], ["sea_weed", 2480, 640], ["coral_1", 2520, 640], ["sea_crystal_0", 2610, 300], ["sea_crystal_1", 2960, 300]]:
		var s := _prop(c[0], c[1], c[2])
		s.z_index = -4
		if Settings.lighting and c[0].begins_with("sea_crystal"):
			Lighting.add_light(s, Color(0.45, 0.8, 1.0), 0.7, 0.9)
	dragon = AnimatedSprite2D.new()
	dragon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dragon.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/blue_dragon", Vector2i(150, 140), {"sit": {"frames": 6, "fps": 4.0, "loop": true}})
	dragon.position = DRAGON - Vector2(0, 65)
	dragon.flip_h = true
	dragon.z_index = -2
	add_child(dragon)
	dragon.play("sit")
	if Settings.lighting:
		Lighting.add_light(dragon, Color(0.5, 0.75, 1.0), 0.8, 1.8)
	if int(data()["step"]) < 3:
		_wall()

func _water(r: Rect2) -> void:
	var w := CampProps.picture("water_deep", r.get_center(), 2)
	w.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	w.region_enabled = true
	w.region_rect = Rect2(Vector2.ZERO, r.size)
	w.modulate = Color(0.4, 0.75, 0.95, 0.55)
	add_child(w)
	var fx := WaterSurfaceFX.new()
	fx.size = r.size
	fx.position = r.get_center()
	add_child(fx)
	fx.z_index = 3

func _wall() -> void:
	var w: BreakableWall = preload("res://scenes/objects/breakable_wall.tscn").instantiate()
	w.wall_size = Vector2(28, 140)
	w.tint = Color(0.7, 0.72, 0.95)
	w.position = Vector2(2660, 230)
	add_child(w)

func _begin() -> void:
	AudioManager.set_music_state("exploration", "caves")
	player.swim.pools = POOLS
	if int(data()["step"]) >= 3:
		add_child(StoryTalk.make(self, dragon, [
			[["blue_dragon", "Blue Dragon", "You again. Sit down. It's rare to have a guest who doesn't want to drain you."]],
			[["blue_dragon", "Blue Dragon", "The wound heals slowly. I'm not in a hurry. I've never been in a hurry."]]]))
		_leave_spot()
		return
	for id in THORNS:
		_make_thorn(id)
	_look()
	_leave_spot()
	if spawn_index == 0:
		_hint("Dive under the rock. Watch the bubbles.", func(): return player.global_position.x > 760.0)

func _leave_spot() -> void:
	add_child(WorldSpot.make(Vector2(40, 300), "[E] back to the sea", _go_home, func(): return not _busy, 60.0))

func _go_home() -> void:
	GameState.world["fire"] = 7
	go_to_stage("demo_world")

func broken(id: String) -> bool:
	return id in data()["thorns"]

func _make_thorn(id: String) -> void:
	var t := Thorn.new()
	t.level = self
	t.id = id
	t.position = THORNS[id][0]
	add_child(t)
	_thorns[id] = t
	if broken(id):
		t.show_broken()
	else:
		var c := Line2D.new()
		c.width = 3.0
		c.default_color = Color(0.45, 0.8, 1.0, 0.75)
		c.z_index = -3
		var a: Vector2 = THORNS[id][0] + Vector2(0, -40)
		var b := DRAGON + Vector2(0, -70)
		for i in 21:
			var k := i / 20.0
			c.add_point(a.lerp(b, k) + Vector2(0, sin(k * PI) * 46.0))
		add_child(c)
		_cords[id] = c
	if id == "deep":
		add_child(WorldSpot.make(THORNS[id][0], "[E] tear out the thorn", _tug, func(): return not broken("deep") and not _busy, 60.0))

func _look() -> void:
	var left: int = 3 - data()["thorns"].size()
	dragon.modulate = Color(1, 1, 1).lerp(Color(0.52, 0.55, 0.66), left / 3.0)

func _tick(_delta: float) -> void:
	var at := player.global_position
	player.camera.limit_bottom = int(clampf(at.y + 150.0, 392.0, 720.0))
	if spawn_index == 0 and at.x > 930.0 and player.is_on_floor():
		_reach(1)
	for id in _cords:
		var c: Line2D = _cords[id]
		c.default_color.a = 0.55 + 0.3 * sin(Time.get_ticks_msec() * 0.006 + c.points[0].x)
	if int(data()["step"]) >= 3 or _busy:
		return
	if not _seen and at.x > 1430.0 and player.is_on_floor():
		_first_look()
	elif _final and _shades.all(func(f): return not is_instance_valid(f) or f.is_dead) and player.is_on_floor():
		_truth()
	elif not _final and data()["thorns"].size() == 3 and _shades.all(func(f): return not is_instance_valid(f) or f.is_dead) and at.x > 1390.0 and at.x < 2600.0:
		_last_wave()

func _first_look() -> void:
	_seen = true
	if not data()["thorns"].is_empty():
		return
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	player.focus_camera_on(DRAGON + Vector2(-60, -90), 12.0)
	await _wait(1.2)
	await DialogueBox.say(self, [
		["hero", "Hero", "It was you. Over the sea."],
		["blue_dragon", "Blue Dragon", "Closer you shouldn't come, little one. They drink from everyone who stands near."],
		["hero", "Hero", "Who are they?"],
		["blue_dragon", "Blue Dragon", "Three thorns. One drinks from above, one from the water, one from behind the stone. I got as far as the sea with them. Further I couldn't."],
		["hero", "Hero", "Then lie still. I'll be quick."],
		["blue_dragon", "Blue Dragon", "I'm good at lying still. It's nearly everything I can do now."],
	])
	player._cam_focus_timer = 0.0
	PlayerInput.locked = false
	_busy = false

## What was drunk gets out
func _spill(list: Array) -> void:
	for s in list:
		var f := Foe.create(s[0])
		f.shade = true
		f.position = Vector2(s[1], FLOOR - Foe.KINDS[s[0]]["size"].y * 0.5 - 1.0)
		add_child(f)
		_shades.append(f)
		ParticleBurst.spawn_at(self, f.position, 16, Color("3f9be0"), Color("1a0c20"), 30.0, 130.0, 0.8, 3, -20.0)

func crack(id: String) -> void:
	if broken(id):
		return
	data()["thorns"].append(id)
	GameState.save_progress()
	_thorns[id].show_broken()
	if _cords.has(id):
		_cords[id].queue_free()
		_cords.erase(id)
	AudioManager.play_sfx("wall_break")
	AudioManager.play_sfx("ice_break")
	player.trigger_screen_shake(8.0, 0.4)
	ParticleBurst.spawn_at(self, THORNS[id][0] + Vector2(0, -44), 40, Color("9fe0ff"), Color("3f9be0"), 60.0, 240.0, 1.0, 4, 60.0)
	ParticleBurst.spawn_at(self, DRAGON + Vector2(0, -60), 24, Color("9fe0ff"), Color.WHITE, 20.0, 110.0, 1.2, 3, -40.0)
	_look()
	player._show_feedback(tr("Thorns left: %d") % (3 - data()["thorns"].size()), Color(0.7, 0.92, 1.0))
	_spill.call_deferred(SPILL[id])

## Under water one can't strike: pull it out
func _tug() -> void:
	_pull += 1
	AudioManager.play_sfx("worm_clang", 0.1)
	player.trigger_screen_shake(2.0 + _pull, 0.12)
	ParticleBurst.spawn_at(self, THORNS["deep"][0] + Vector2(0, -20), 6, Color("9fe0ff"), Color.WHITE, 20.0, 70.0, 0.6, 2, -60.0)
	if _pull >= 4:
		crack("deep")

func _last_wave() -> void:
	_busy = true
	_shades.clear()
	PlayerInput.locked = true
	player.velocity.x = 0.0
	await _wait(0.6)
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(7.0, 0.7)
	await DialogueBox.say(self, [["blue_dragon", "Blue Dragon", "Careful. What he drank from me has got used to his hands. It doesn't want to go home."]])
	_spill(LAST)
	_final = true
	PlayerInput.locked = false
	_busy = false

func _truth() -> void:
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	if player.current_form.form_id != "human":
		player.request_transformation_by_id("human")
	await _wait(1.0)
	player.facing_direction = signf(DRAGON.x - player.global_position.x)
	player.update_facing_visuals()
	dragon.flip_h = player.global_position.x < DRAGON.x
	player.focus_camera_on((player.global_position + DRAGON) * 0.5 + Vector2(0, -60), 90.0)
	ParticleBurst.spawn_at(self, DRAGON + Vector2(0, -60), 50, Color("9fe0ff"), Color.WHITE, 30.0, 180.0, 1.6, 3, -30.0)
	AudioManager.play_sfx("star")
	player.heal_full()
	await DialogueBox.say(self, [
		["blue_dragon", "Blue Dragon", "How quiet. They buzzed for so many years that I took it for my own thoughts."],
		["hero", "Hero", "Who did this to you?"],
		["blue_dragon", "Blue Dragon", "A man. He came not with a sword but with a question: \"How do you manage to live so long?\" I was flattered. I answered."],
		["blue_dragon", "Blue Dragon", "He has a friend. A red one. The friend will live a thousand years, and the man another forty. He couldn't put up with that."],
		["blue_dragon", "Blue Dragon", "So he drinks my power by drops and pours it into people. He's looking for a vessel he could move into himself. That's what your mark is. A drop."],
		["hero", "Hero", "So I'm... yours?"],
		["blue_dragon", "Blue Dragon", "You're your own. Only the drop is mine. It doesn't put a beast in. It wakes the one who has always slept there."],
		["hero", "Hero", "And those in whom nobody woke up?"],
		["blue_dragon", "Blue Dragon", "I remember each of them."],
		["hero", "Hero", "There's a boy in our village. Son of a she-wolf. He was born with a mark."],
		["blue_dragon", "Blue Dragon", "Born... So it can be passed on. The man doesn't know that. Let him never find out."],
		["blue_dragon", "Blue Dragon", "Here. Someone with a wolf's eyes left this with me. He said: when all three come together, a door will open. And he went to look for that door himself."],
	])
	data()["breath"] = true
	data()["step"] = 3
	GameState.save_progress()
	AudioManager.play_sfx("achievement")
	player._show_feedback(tr("A shard of the pendant: 2 of 3"), Color(1.0, 0.7, 0.6))
	await _wait(1.0)
	await DialogueBox.say(self, [
		["blue_dragon", "Blue Dragon", "And one more thing. Breathe under water as you like. It's a small thing, but I have no big ones left."],
		["hero", "Hero", "And you? Come with us."],
		["blue_dragon", "Blue Dragon", "I can barely lift my tail. But hurry home. The red one is looking for his gold, and he already knows where it smells."],
	])
	player._cam_focus_timer = 0.0
	PlayerInput.locked = true
	_go_home()

func _after_fall() -> void:
	for f in _shades:
		if is_instance_valid(f):
			f.queue_free()
	_shades.clear()
	_final = false
	_pull = 0


## One of the three
class Thorn extends StaticBody2D:
	var level: SeaCave
	var id := ""
	var hp := 4
	var is_dead := false
	var enemy_size := Vector2(34, 84)
	var _s: Sprite2D
	var _wait := 0.0

	func _ready() -> void:
		add_to_group("enemies")
		collision_layer = 8
		collision_mask = 0
		z_index = -1
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = enemy_size
		cs.shape = r
		cs.position.y = -42
		add_child(cs)
		_s = CampProps.picture("thorn_0", Vector2(0, -47), 0)
		add_child(_s)
		if Settings.lighting:
			Lighting.add_light(_s, Color(0.45, 0.8, 1.0), 0.8, 0.8)

	func _process(delta: float) -> void:
		_wait = maxf(0.0, _wait - delta)
		_s.position.x = roundf(sin(_wait * 60.0) * 2.0) if _wait > 0.15 else 0.0

	func show_broken() -> void:
		is_dead = true
		collision_layer = 0
		remove_from_group("enemies")
		_s.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/thorn_1.png")

	func take_damage(_amount: int, _source: String) -> void:
		if is_dead or _wait > 0.0:
			return
		_wait = 0.35
		AudioManager.play_sfx("worm_clang", 0.15)
		var p := get_tree().get_first_node_in_group("player") as Player
		if THORNS[id][1] == "bear" and p.current_form.form_id != "bear":
			p._show_feedback(tr("Too hard for a man"), Color(1.0, 0.85, 0.5))
			return
		hp -= 1
		ParticleBurst.spawn_at(get_parent(), global_position + Vector2(0, -44), 10, Color("9fe0ff"), Color("6a6078"), 40.0, 150.0, 0.5, 3, 200.0)
		if hp <= 0:
			level.crack(id)
