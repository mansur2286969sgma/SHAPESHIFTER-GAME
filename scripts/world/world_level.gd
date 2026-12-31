class_name WorldLevel
extends StoryLevel

## The open world after the demo: every place of chapter three and the ways between them in one
## piece, without loading. From the west: mountain, ruins, cave, village, forest, sawmill,
## bandit camp, mine, river, outpost, old tower with its cellar, sea shore.
## The ground is a line of SURFACE pieces with HOLES cut into it. Enemies appear near the hero
## only; what is dead stays dead till the next morning.

const WIDTH := 15600.0
const DEEP := 860.0
## [from, to, height]
const SURFACE := [
	[0, 160, -480], [160, 520, -640], [520, 640, -520], [640, 780, -400], [780, 960, -290], [960, 1090, -160],
	[1090, 1240, -40], [1240, 1400, 70], [1400, 1560, 170], [1560, 1720, 210],
	[1720, 2200, 300], [2200, 2700, 250], [2700, 3340, 300], [3340, 3560, 470], [3560, 4480, 300], [4480, 4600, 470],
	[4600, 6500, 300], [6500, 6800, 260], [6800, 7100, 300], [7100, 7300, 330], [7300, 7450, 300], [7450, 7620, 430],
	[7620, 9150, 300], [9150, 9420, 240], [9420, 10700, 300],
	[10700, 10850, 130], [10850, 11050, 40], [11050, 11350, -20], [11350, 11550, 40], [11550, 11700, 130],
	[11700, 11900, 300], [11900, 12300, 530], [12300, 14400, 300], [14400, 14800, 330], [14800, 15100, 350], [15100, 15220, 430], [15220, 15600, 580],
]
## Caves, the mine and the cellar, cut out of the ground
const HOLES := [
	Rect2(2755, 385, 590, 85), Rect2(2400, 370, 360, 150),
	Rect2(3555, 385, 350, 85), Rect2(3900, 390, 450, 250), Rect2(4345, 385, 140, 85),
	Rect2(10690, 210, 1020, 90), Rect2(11150, 295, 80, 350), Rect2(10850, 550, 750, 90),
	Rect2(14070, 290, 70, 275), Rect2(13560, 450, 585, 110),
	# the heart of the mountain: tunnel, spike hall, chimney, crystal hall, the way out to the top
	Rect2(1236, 240, 490, 60), Rect2(700, 60, 540, 360), Rect2(620, 60, 82, 240), Rect2(620, -232, 80, 294),
	Rect2(230, -370, 392, 140), Rect2(330, -232, 190, 60), Rect2(230, -642, 80, 274),
	# under the water of the river
	Rect2(12296, 440, 210, 90),
	# the hidden hall with the sword, behind a cracked wall of the chimney
	Rect2(240, 180, 380, 120),
	# the den under the boar forest (that makes 24 bare places for the shader: no more fit)
	Rect2(7618, 345, 562, 215),
]
const HEART := Rect2(225, -640, 1500, 1065)
## [area behind which the wall is drawn, tile]
const WALLS := [
	[Rect2(2400, 366, 1160, 158), "mine_wall"], [Rect2(3340, 304, 220, 170), "mine_wall"], [Rect2(3556, 366, 930, 278), "mine_wall"], [Rect2(4480, 304, 120, 170), "mine_wall"],
	[Rect2(7450, 304, 170, 130), "mine_wall"], [Rect2(10704, 200, 992, 104), "mine_wall"], [Rect2(10850, 300, 750, 344), "mine_wall"], [Rect2(13560, 304, 585, 260), "cellar_wall"],
	[Rect2(1236, 236, 486, 68), "mine_wall"], [Rect2(616, 56, 628, 368), "mine_wall"], [Rect2(616, -236, 88, 296), "mine_wall"], [Rect2(226, -374, 398, 206), "mine_wall"], [Rect2(226, -636, 88, 266), "mine_wall"], [Rect2(12300, 436, 210, 98), "mine_wall"], [Rect2(236, 176, 382, 128), "mine_wall"], [Rect2(7614, 341, 570, 223), "mine_wall"],
]
## Where it is dark
const DARK := [Rect2(2390, 365, 950, 170), Rect2(3560, 365, 920, 290), Rect2(10700, 200, 1000, 500), Rect2(13550, 420, 610, 160), Rect2(12310, 430, 200, 100)]
## [from, to, water, bed]
const WATERS := [[11900.0, 12300.0, 322.0, 530.0], [15100.0, 15600.0, 372.0, 580.0]]
## [from, name, new since the story, what is there]
const ZONES := [
	[0, "Lonely Mountain", true, "Stairs outside, or the hard way inside: the entrance is at the foot. A chest on the top and one in the heart."],
	[1720, "Old Ruins", false, "Bandits among the standing stones. Boulders."],
	[3300, "The Guide's Road", true, "Two ravines lead down into the caves. Wolves, a brute, a chest in the dark."],
	[4750, "Home Village", false, "Home. Everyone is by the fire."],
	[6350, "Boar Forest", true, "Boars below, a road in the treetops above: climb it at the first tree. A chest at its end."],
	[7800, "Abandoned Sawmill", true, "The carpenter lived here."],
	[9150, "Bandit Camp", false, "Guards. The grass hides you."],
	[10680, "Old Mine", false, "The tunnel you know. New: a shaft in the middle down to a deep hall with a chest."],
	[11720, "River", false, "Now you can swim. A cave under the right bank, a chest in it."],
	[12320, "Outpost", false, "Two towers with sentries."],
	[13780, "Old Tower", false, "The cellar stairs are behind the tower. A chest."],
	[14420, "Sea Shore", true, "A wreck lies on the bottom."],
]
const FIRES := [Vector2(330, -640), Vector2(2950, 300), Vector2(5325, 300), Vector2(7730, 300), Vector2(9080, 300), Vector2(11790, 300), Vector2(13650, 300), Vector2(14600, 330)]
const HOME_FIRE := 2
const MILL_X := 8500.0
## [kind, x, ground, when: any / day / night, route from, route to (0 = no guard, he simply attacks)]
const FOES := [
	["wolf", 1650, 210, "any"], ["wolf", 1900, 300, "night"], ["rogue", 2330, 250, "any"], ["archer", 2620, 250, "any"], ["wolf", 2450, 250, "night"],
	["wolf", 2560, 520, "any"], ["wolf", 3000, 470, "any"], ["brute", 4120, 640, "any"], ["wolf", 4000, 640, "any"],
	["wolf", 3800, 300, "day"], ["wolf", 4250, 300, "night"], ["rogue", 4050, 300, "night"],
	["boar", 6620, 260, "day"], ["boar", 6950, 300, "any"], ["boar", 7200, 330, "day"], ["wolf", 6700, 260, "night"], ["wolf", 7000, 300, "night"], ["wolf", 7380, 300, "night"],
	["boar", 7900, 300, "day"], ["wolf", 8900, 300, "night"], ["rogue", 9280, 240, "any"],
	["rogue", 9600, 300, "any", 9560, 9760], ["archer", 9900, 300, "any", 9850, 9960], ["brute", 10200, 300, "any", 10120, 10330], ["rogue", 10480, 300, "any", 10420, 10600],
	["rogue", 11000, 300, "any", 10900, 11110], ["rogue", 11500, 300, "any", 11300, 11620], ["brute", 11400, 640, "any"], ["wolf", 11000, 640, "any"],
	["wolf", 11100, -20, "any"], ["wolf", 11280, -20, "night"],
	["rogue", 12560, 300, "any", 12500, 12640], ["brute", 12980, 300, "any", 12930, 13060], ["rogue", 13380, 300, "any", 13330, 13500],
	["rogue", 13700, 560, "any", 13640, 13900], ["archer", 14000, 560, "any", 13920, 14040],
	["wolf", 14300, 300, "night"], ["boar", 14250, 300, "day"], ["wolf", 14950, 350, "night"],
]
## [x of the tower, light from, light to, side]
const TOWERS := [[12750.0, 12500.0, 12900.0, -1.0], [13200.0, 13000.0, 13480.0, 1.0]]
const MILL_WOLVES := [8310.0, 8400.0, 8620.0, 8700.0]
const PINES := [1800, 1980, 2120, 2790, 3130, 3640, 3760, 3980, 4180, 4390, 4700, 6400, 6560, 6730, 6860, 7040, 7360, 7690, 7990, 8080, 8170, 8230, 8800, 8860, 8980, 9210, 9340, 9470, 13760, 14220, 14340, 14480]
const STONES := [[1300, 70], [1470, 170], [880, -290], [590, -520], [2300, 250], [2680, 250], [2470, 520], [2640, 520], [4060, 640], [4200, 640], [7540, 430], [10770, 130], [11200, -20], [10920, 640], [11080, 640], [11330, 640], [11560, 640], [11760, 300], [14700, 330], [14900, 350]]
const BIG_TREES := [1770, 2830, 3230, 3700, 4080, 4330, 4660, 6330, 6470, 6606, 6702, 6826, 7052, 7292, 7388, 7646, 7870, 8130, 8930, 9060, 9380, 9540, 10050, 10640, 11740, 12380, 12860, 13540, 14180, 14380]

var sky: WorldSky
var ui: WorldHud
var site: BuildingSite
var friend: BearFriend
var mill: Sawmill
var guest: SkyGuest
var smith: Blacksmith
var hunt: WolfHunt
var tale: DragonTale
var _mill_pic: Sprite2D
var _old_bridge: Array = []
var tavern: TavernRoom
var _dark: Darkness
var _fires: Array = []
var _gather: Array = []
var _slots: Array = []            # {spec, node, dead}
var _zone := -1
var _busy := false
var _people := {}
var _carpenter: AnimatedSprite2D
var _mill := 0                    # 0 far, 1 the fight, 2 free
var _mill_wolves: Array = []
var _safe := Vector2.ZERO
var _spawn_check := 0.0
var _sea_seen := false

# ------------------------------------------------------------------ ground

## SURFACE minus HOLES as boxes that go down to DEEP
static func carve() -> Array:
	var xs := {}
	for s in SURFACE:
		xs[float(s[0])] = true
		xs[float(s[1])] = true
	for h in HOLES:
		xs[h.position.x] = true
		xs[h.end.x] = true
	var cuts: Array = xs.keys()
	cuts.sort()
	var out: Array = []
	var open: Array = []          # [x0, x1, spans]
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		var mid := (a + b) * 0.5
		var top := 300.0
		for s in SURFACE:
			if mid > s[0] and mid < s[1]:
				top = s[2]
		var spans: Array = [[top, DEEP]]
		for h in HOLES:
			if mid > h.position.x and mid < h.end.x:
				var next: Array = []
				for sp in spans:
					if h.end.y <= sp[0] or h.position.y >= sp[1]:
						next.append(sp)
						continue
					if h.position.y > sp[0]:
						next.append([sp[0], h.position.y])
					if h.end.y < sp[1]:
						next.append([h.end.y, sp[1]])
				spans = next
		if not open.is_empty() and str(open.back()[2]) == str(spans):
			open.back()[1] = b
		else:
			open.append([a, b, spans])
	for o in open:
		for sp in o[2]:
			out.append([Vector2(o[0], sp[0]), Vector2(o[1], sp[1]), false])
	return out

## The sawmill is abandoned only until it works again
static func zone_name(z: int) -> String:
	return "Sawmill" if z == 5 and Sawmill.step_of() >= 3 else ZONES[z][1]

static func ground_at(x: float) -> float:
	for s in SURFACE:
		if x >= s[0] and x < s[1]:
			return s[2]
	return 300.0

func _setup() -> void:
	level_id = "world"
	stage = "demo_world"
	var w: Dictionary = GameState.world
	if GameState.story_stage == "demo_end":
		GameState.set_story_stage("demo_world")
	time = WorldSky.phase_at(w["clock"])
	level_end = WIDTH
	world_bottom = DEEP
	death_y = 1100.0          # below it only the room of the tavern, see _physics_process
	camera_top = -1100
	solids = carve()
	solids.append([Vector2(-60, -1400), Vector2(0, DEEP), false])
	solids.append([Vector2(WIDTH, -1400), Vector2(WIDTH + 60, DEEP), false])
	# grassy ledges on the way up the mountain
	for l in [[1724, 255, 46]]:
		solids.append([Vector2(l[0], l[1]), Vector2(l[0] + l[2], l[1] + 12), true])
	var at := int(w["fire"])
	if at < 0 or at >= FIRES.size():
		at = HOME_FIRE
	spawns = [FIRES[at] + Vector2(26, -26)]

func _build_checkpoints() -> void: pass
func _deep_room() -> bool: return tavern != null and tavern.inside

## Where a pool is, for swimming; the cave under the river bank is full of water too
static func pools() -> Array:
	return WATERS.map(func(w): return Rect2(w[0], w[2], w[1] - w[0], w[3] - w[2])) + [Rect2(12290, 400, 216, 130)]

## No grass underground, sand by the sea
func _bare_floors() -> void:
	var rects: Array = [Rect2(3336, 380, 228, 110), Rect2(4476, 380, 128, 110), Rect2(7446, 330, 178, 120), Rect2(11890, 510, 420, 40)]
	for h in HOLES:
		rects.append(h.grow_individual(4, 0, 4, 16))
	var list := PackedVector4Array()
	for r in rects:
		list.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	list.resize(24)
	for c in get_node("TerrainArt").get_children():
		if c is ColorRect:
			c.material.set_shader_parameter("bare", list)
			c.material.set_shader_parameter("bare_count", rects.size())
			c.material.set_shader_parameter("sand_from", 14640.0)
	var deco := get_node_or_null("GroundDeco")
	if deco:
		for s in deco.get_children():
			if s.position.x > 14640.0 or rects.any(func(r): return r.has_point(s.position + Vector2(0, 8))):
				s.queue_free()

# ------------------------------------------------------------------ places

func _decorate() -> void:
	for w in WALLS:
		CampProps.wall(self, w[1], w[0])
	for w in WATERS:
		if w[0] < 15000.0:
			_water(w[0], w[1], w[2], w[3])
	_water(15100.0, 15220.0, 372.0, 430.0)
	_water(15220.0, 15600.0, 372.0, 580.0)
	_water(12300.0, 12506.0, 440.0, 530.0, false)
	for x in BIG_TREES:
		var tree := _timed("big_tree_%s", x, ground_at(x) + 4.0, -7)
		if x > 6350 and x < 7950:
			# the road in the crowns is high: the trunk goes on above the picture
			for k in 2:
				var up := _timed("big_tree_%s", x, 0.0, -8)
				up.region_enabled = true
				up.region_rect = Rect2(0, 8, up.texture.get_width(), 150)
				up.position = Vector2(tree.position.x, tree.position.y - tree.texture.get_height() * 0.5 - 71.0 - k * 150.0)
	for x in PINES:
		_grow("wood", Vector2(x, ground_at(x) + 1.0), int(x))
	for s in STONES:
		_grow("stone", Vector2(s[0], s[1] + 1.0))
	for i in FIRES.size():
		var f := WorldFire.make(i, FIRES[i])
		add_child(f)
		f.reached.connect(_fire_reached)
		f.rest.connect(_sleep)
		_fires.append(f)
	_slopes()
	_mountain_and_ruins()
	_cave_ways()
	_village()
	_forest_and_mill()
	_camp_and_mine()
	_east()
	_heart_of_the_mountain()
	_treetops()
	_under_water()

func _grow(kind: String, pos: Vector2, look := 0) -> void:
	var g := GatherNode.make(kind, pos, look)
	add_child(g)
	g.gathered.connect(func(what, n):
		ui.got(what)
		_site_changed()
		player._show_feedback("+%d %s" % [n, tr("wood" if what == "wood" else "stone")], Color(1.0, 0.93, 0.7)))
	_gather.append(g)

var _timed_props: Array = []

func _timed(pattern: String, x: float, ground: float, z: int) -> Sprite2D:
	var s := _prop(pattern % time, x, ground)
	s.z_index = z
	_timed_props.append([s, pattern])
	return s

func _water(x0: float, x1: float, top: float, bed: float, waves := true) -> void:
	var w := CampProps.picture("water_deep", Vector2((x0 + x1) * 0.5, (top + bed) * 0.5), 2)
	w.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	w.region_enabled = true
	w.region_rect = Rect2(0, 0, x1 - x0, bed - top)
	w.modulate = Color(0.5, 0.85, 0.75, 0.62)
	add_child(w)
	if not waves:
		return
	var fx := WaterSurfaceFX.new()
	fx.size = w.region_rect.size
	fx.position = w.position
	add_child(fx)
	fx.z_index = 3

## A shelf of rock; what stands under the open sky changes its colour with the light
func _shelf(x0: float, x1: float, y: float, side := 0, pillar := 0.0, outside := false) -> void:
	var s := RockShelf.add(self, x0, x1, y, side, pillar, WorldSky.BIOMES[time] if outside else "caves")
	if outside:
		s.add_to_group("sky_lit")

func _bough(x0: float, x1: float, y: float, side: int) -> void:
	var s := RockShelf.add(self, x0, x1, y, side, 0.0, "bough")
	s.set_phase(time)
	s.add_to_group("boughs")

## [lower corner x, its height, how high, 1 up to the right / -1 up to the left]
const SLOPES := [[1400, 170, 100, -1], [1240, 70, 110, -1], [1090, -40, 120, -1], [960, -160, 130, -1], [780, -290, 110, -1], [640, -400, 120, -1], [520, -520, 120, -1],
	[10850, 130, 90, 1], [11050, 40, 60, 1], [11350, 40, 60, -1], [11550, 130, 90, -1]]

func _slopes() -> void:
	for q in SLOPES:
		var dx := roundf(q[2] * 0.72)
		var s := LynxSlope.make(Vector2(q[0] - dx * q[3], q[1]), Vector2(dx, q[2]), WorldSky.BIOMES[time], q[3])
		s.add_to_group("sky_lit")
		add_child(s)

func _ring(x: float, y: float) -> void:
	var r := GrappleRing.new()
	r.rock = "_moss"
	r.position = Vector2(x, y)
	add_child(r)

func _list(props: Array) -> void:
	for p in props:
		var s := _prop(p[0], p[1], ground_at(p[1]), p.size() > 2 and p[2])
		if p[0] in ["palisade", "stone_arch", "village_house", "village_house_burnt", "sawmill", "old_tower"]:
			s.z_index = -6

func _mountain_and_ruins() -> void:
	# hooks: the quick way up for a man
	_prop("mine_gate", 1716.0, 300.0, true)
	for r in [[1470, 60], [1300, -70], [1160, -160], [1020, -290], [860, -420], [700, -540], [560, -680]]:
		_ring(r[0], r[1])
		var n := _timed("needle_%s", r[0], r[1] + 474.0, -8)
		n.light_mask = 0
	_list([["standing_stone_0", 210], ["standing_stone_2", 470], ["signpost", 1740], ["standing_stone_1", 1300]])
	add_child(WeaponChest.make("world_summit", "greatsword", Vector2(400, -640)))
	_list([["stone_arch", 2060], ["standing_stone_0", 2240], ["standing_stone_1", 2380], ["standing_stone_2", 2540], ["standing_stone_0", 2660], ["stone_arch", 2880, true], ["standing_stone_1", 3080], ["barrel", 2985]])

func _cave_ways() -> void:
	# two ravines with steps, and the road over them
	CampProps.planks(self, 3420.0, 3480.0, 300.0)
	for p in [[3342, 3410, 418], [3490, 3558, 366], [3342, 3410, 322], [4482, 4530, 418], [4550, 4598, 366], [4484, 4535, 336], [4540, 4600, 300]]:
		_shelf(p[0], p[1], p[2], -1 if p[0] in [3342, 4482, 4484] else 1)
	for p in [[4250, 4345, 590], [4120, 4200, 540], [4240, 4345, 496], [3905, 3980, 590], [4010, 4080, 540], [3905, 3985, 500]]:
		_shelf(p[0], p[1], p[2], 1 if p[0] > 4200 else (-1 if p[0] < 4000 else 0), 640.0 if p[0] in [4120, 4010] else 0.0)
	for x in [2850.0, 3100.0, 3650.0, 3820.0]:
		_prop("mine_support", x, 471.0)
	add_child(WeaponChest.make("world_cave", "axe", Vector2(2440, 520)))
	_list([["broken_cart", 3900], ["signpost", 3620], ["signpost", 4720]])

func _village() -> void:
	_list([["village_house", 5130], ["barrel", 5075], ["barrel", 5420], ["camp_table", 5428], ["camp_pot", 5450], ["weapon_rack", 6230],
		["ring_fence", 6100], ["ring_fence", 6196], ["signpost", 6372], ["broken_cart", 4760]])
	# the tents go when there is a real roof
	if not "house2" in GameState.world["built"]:
		_list([["tent_home_0", 5035], ["tent_home_1", 5500, true], ["tent_home_0", 5600], ["washing", 5670]])
	else:
		_list([["washing", 5540], ["log_pile", 5640]])
	site = BuildingSite.make(self)
	add_child(site)
	site.changed.connect(_site_changed)
	site.finished_building.connect(_opening_day)
	for x in [5060.0, 5220.0, 5560.0, 6052.0]:
		CampProps.lantern(self, x, 300.0)
	for s in [["guide", 5225.0, "sit", false, 307.0], ["woman", 5262.0, "idle", false, 300.0], ["wizard_free", 5412.0, "sit", true, 307.0], ["villager", 5150.0, "idle", false, 300.0],
			["bear_man", 6170.0, "idle", true, 300.0], ["trainer", 6120.0, "idle", false, 300.0], ["daughter", 6080.0, "sit", false, 307.0]]:
		_people[s[0]] = _person(s[0], s[1], s[4], s[2])
		_people[s[0]].flip_h = s[3]
	var cat := AnimatedSprite2D.new()
	cat.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/cat", Vector2i(32, 26), {"sit": {"frames": 4, "fps": 2.0, "loop": true}})
	cat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cat.position = Vector2(5386, 288)
	cat.flip_h = true
	cat.play("sit")
	add_child(cat)
	_people["cat"] = cat

func _forest_and_mill() -> void:
	_shelf(7450.0, 7500.0, 300.0, -1, 0.0, true)
	_shelf(7570.0, 7620.0, 300.0, 1, 0.0, true)
	_shelf(7452.0, 7515.0, 378.0, -1)
	_shelf(7560.0, 7618.0, 336.0, 1)
	for x in [6440.0, 6980.0, 7400.0, 8020.0]:
		_grass(x, 1 + int(x) % 2)
	_list([["signpost", 7820], ["log_pile", 8265], ["log_pile", 8318, true], ["broken_cart", 8760], ["barrel", 8640], ["crate", 8245], ["signpost", 9110]])
	_mill_pic = _prop("sawmill", MILL_X, 300.0)
	_mill_pic.z_index = -6
	# the roof can be stood on
	CampProps.crates(self, [[8372.0, 2]])
	var roof := CampProps._body(Vector2(186, 10), true)
	roof.position = Vector2(MILL_X, 195)
	add_child(roof)
	CampProps.lantern(self, 8610.0, 300.0)

func _grass(x: float, n: int) -> void:
	var g := HidingGrass.make(x, ground_at(x) + 1.0, n, time)
	add_child(g)
	var i := 0
	for s in g._sway:
		_timed_props.append([s, "tall_grass_%s_" + str(i % 2)])
		i += 1

func _camp_and_mine() -> void:
	_list([["palisade", 9490], ["palisade", 9586], ["bandit_banner", 9540], ["tent", 9700], ["tent", 10300], ["bandit_banner", 10390], ["palisade", 10560], ["weapon_rack", 9820], ["camp_table", 10080], ["barrel", 10180], ["barrel", 10204], ["log_pile", 10440]])
	for x in [9800.0, 10260.0]:
		CampProps.lantern(self, x, 300.0)
		CampProps.sleeper(self, x + 70.0, 300.0, x > 10000.0)
	for x in [9640.0, 10068.0, 10380.0]:
		_grass(x, 1)
	CampProps.crates(self, [[10110.0, 2]])
	_prop("mine_gate", 10706.0, 300.0)
	_prop("mine_gate", 11694.0, 300.0, true)
	for x in [10800.0, 10900.0, 11020.0, 11300.0, 11420.0, 11540.0]:
		_prop("mine_support", x, 302.0)
	# over the hill
	for p in [[10640, 10702, 250], [10600, 10660, 200], [10650, 10702, 165], [11698, 11760, 250], [11740, 11800, 200], [11698, 11750, 165], [10790, 10850, 85], [11000, 11050, 10], [11350, 11400, 10], [11550, 11610, 85]]:
		if p[0] in [10790, 11000, 11350, 11550]:
			continue               # slopes are there now
		_shelf(p[0], p[1], p[2], 1 if p[1] == 10702 else (-1 if p[0] == 11698 else 0), 0.0 if p[1] == 10702 or p[0] == 11698 else 300.0, true)
	# down the shaft
	_shelf(11192.0, 11230.0, 300.0, 1)
	for p in [[11150, 11188, 352], [11192, 11230, 404], [11150, 11188, 456], [11192, 11230, 508], [11150, 11188, 556], [11160, 11222, 604]]:
		_shelf(p[0], p[1], p[2], 0 if p[2] == 604 else (-1 if p[0] == 11150 else 1), 640.0 if p[2] == 604 else 0.0)
	add_child(WeaponChest.make("world_mine", "mace", Vector2(11540, 640)))

func _east() -> void:
	var first := get_child_count()
	for p in [[11896, 11965, 300], [12005, 12090, 284], [12130, 12205, 270], [12235, 12304, 300]]:
		CampProps.planks(self, p[0], p[1], p[2], 530.0)
	for i in range(first, get_child_count()):
		_old_bridge.append(get_child(i))
	for t in TOWERS:
		TowerWatch.tower(self, t[0], 300.0, t[1], t[2], t[3]).queue_free()       # only the wood; the sentry comes with the others
	_list([["palisade", 12420], ["palisade", 13040], ["bandit_banner", 12470], ["tent", 12620], ["tent", 13120, true], ["tent", 13430], ["weapon_rack", 12830], ["camp_table", 13300], ["barrel", 12690], ["barrel", 13360], ["old_tower", 13950], ["barrel", 14160], ["signpost", 14410]])
	CampProps.crates(self, [[12960.0, 2], [13270.0, 2]])
	for x in [12540.0, 12800.0, 13080.0, 13400.0]:
		_grass(x, 1)
	for x in [12900.0, 13500.0, 13860.0]:
		CampProps.lantern(self, x, 300.0)
	# the stairs behind the tower
	CampProps.planks(self, 14108.0, 14140.0, 300.0)
	for p in [[14070, 14104, 352], [14106, 14140, 404], [14070, 14104, 456], [14106, 14140, 508]]:
		CampProps.planks(self, p[0], p[1], p[2])
	for q in [["wine_rack", 13640.0], ["wine_rack", 13780.0], ["barrel", 13850.0], ["wine_rack", 13960.0]]:
		_prop(q[0], q[1], 560.0)
	add_child(WeaponChest.make("world_cellar", "short_sword", Vector2(13590, 560)))
	_prop("old_boat", 15010.0, 352.0)
	_prop("signpost", 14850.0, 350.0)

func _spikes(x: float, y: float, w: float, angle := 0.0) -> void:
	var s := Spikes.new()
	s.width = w
	s.angle_deg = angle
	s.position = Vector2(x, y)
	add_child(s)

func _crumble(x: float, y: float, w := 48.0) -> void:
	var c := CrumblePlatform.new()
	c.platform_size = Vector2(w, 12)
	c.skin = "shelf_cave_62"
	c.position = Vector2(x, y + 6.0)
	add_child(c)

func _spring(x: float, y: float, force: float) -> void:
	var s := SpringPad.new()
	s.launch_velocity = force
	s.look = "steam" if y < 0.0 else "mushroom"
	s.position = Vector2(x, y)
	add_child(s)

func _crystal(x: float, y: float) -> void:
	var c := DashCrystal.new()
	c.position = Vector2(x, y)
	add_child(c)

## The hard way up: through the mountain. The stairs outside stay for everyone else.
func _heart_of_the_mountain() -> void:
	for x in [1680.0, 1500.0, 1320.0]:
		_prop("mine_support", x, 301.0)
	CampProps.lantern(self, 1590.0, 300.0)
	CampProps.lantern(self, 1275.0, 300.0)
	# 1. the spike hall, from right to left
	for x in range(728, 1236, 56):
		_spikes(x, 420.0, 56.0)
	_crumble(1180, 292)
	add_child(SwingVine.make(1068, 62, 196))
	var knob := RockHook.new()          # the rope over a knob in the ceiling
	knob.look = "_bare"
	knob.position = Vector2(924, 92)
	add_child(knob)
	add_child(SwingVine.make(778, 62, 180))
	CampProps.lantern(self, 640.0, 300.0)
	# 2. the chimney: from wall to wall, with places to breathe
	for q in [[620, 648, 228], [672, 700, 156], [620, 650, 84], [670, 700, -62], [620, 648, -132], [672, 700, -196]]:
		_shelf(q[0], q[1], q[2], -1 if q[0] < 640 else 1)
	# 3. the crystal hall: jump, dash, and again
	_spikes(425, -172, 184)
	_crystal(456, -282)
	_crystal(392, -276)
	CampProps.lantern(self, 556.0, -230.0)
	_grow("stone", Vector2(590, -229))
	add_child(WeaponChest.make("world_heart", "axe", Vector2(318, -230)))
	# 4. up and out
	_spring(262, -230, 660)
	_shelf(280.0, 310.0, -392.0, 1)
	_shelf(230.0, 262.0, -462.0, -1)
	_shelf(280.0, 310.0, -532.0, 1)
	_shelf(230.0, 258.0, -590.0, -1)
	_shelf(230.0, 310.0, -640.0, 0, 0.0, true)

## A road in the crowns over the boar forest
func _treetops() -> void:
	# every bough grows out of the big tree beside it
	for p in [[6400, 6450, 236, 1], [6496, 6544, 172, -1], [6520, 6584, 118, 1], [6848, 6900, 104, -1], [7076, 7130, 96, -1], [7210, 7270, 84, 1], [7410, 7480, 70, -1], [7672, 7740, 84, -1], [7752, 7846, 150, 1], [7790, 7850, 222, 1]]:
		_bough(p[0], p[1], p[2], p[3])
	add_child(SwingVine.make(6700, -70, 176).grow_tree("_day"))
	_crumble(6990, 100, 56.0)
	RockShelf.add(self, 6964.0, 7016.0, 118.0, 0, 304.0, WorldSky.BIOMES[time]).add_to_group("sky_lit")
	add_child(SwingVine.make(7336, -100, 172).grow_tree("_day"))
	_crystal(7566, 26)
	add_child(WeaponChest.make("world_treetop", "greatsword", Vector2(7694, 84)))
	for x in [6560.0, 6832.0, 7446.0]:
		var l := _prop("lantern_post", x, 0.0)
		l.position.y = {6560.0: 118.0, 6832.0: 104.0, 7446.0: 70.0}[x] - l.texture.get_height() * 0.5 + 1.0

func _under_water() -> void:
	add_child(WeaponChest.make("world_river", "short_sword", Vector2(12470, 530)))
	var wreck := _prop("old_boat", 15420.0, 582.0, true)
	wreck.rotation = 0.12
	add_child(WeaponChest.make("world_sea", "greatsword", Vector2(15530, 580)))

# ------------------------------------------------------------------ start

func _begin() -> void:
	player.beast.always = false
	player.swim.pools = pools()
	sky = WorldSky.new()
	sky.setup(self, get_node("Backdrop"))
	for t in _timed_props:
		sky.track(t[0], t[1])
	add_child(sky)
	sky.shade(_gather.map(func(g): return g._sprite) + _gather.map(func(g): return g._rest))
	_bare_floors()
	sky.changed.connect(func(_p): _music())
	sky.new_day.connect(func(_d): _morning())
	ui = WorldHud.new()
	add_child(ui)
	_dark = Darkness.new()
	_dark.player = player
	_dark.strength = 0.0
	add_child(_dark)
	for f in FOES:
		_slots.append({"spec": f, "node": null, "dead": false})
	for t in TOWERS:
		_slots.append({"spec": ["sentry", t[0], 300, "any"], "tower": t, "node": null, "dead": false})
	_talks()
	_set_carpenter()
	_site_changed()
	_safe = player.global_position
	_music()
	if int(GameState.world["day"]) == 1 and float(GameState.world["clock"]) < 0.08 and int(GameState.world["carpenter"]) == 0:
		_opening.call_deferred()

func _opening() -> void:
	PlayerInput.locked = true
	await _wait(1.0)
	await DialogueBox.say(self, [
		["guide", "Guide", "Morning, boy. The ash is gone. And the houses still have no roofs."],
		["guide", "Guide", "We need a carpenter. The best one lived at the sawmill, east of the forest. Haven't heard from him for a long time."],
		["hero", "Hero", "I'll find him."],
	])
	PlayerInput.locked = false
	_hint("The whole world is open. Trees give wood, boulders give stone. Fires remember you.", func(): return absf(player.global_position.x - 5325.0) > 420.0)

func _music() -> void:
	var x := player.global_position.x
	AudioManager.set_music_state("village" if x > 4750.0 and x < 6350.0 else "exploration", "forest")

func _talks() -> void:
	for id in {"guide": 1, "woman": 1, "wizard_free": 1, "villager": 1, "bear_man": 1, "trainer": 1, "daughter": 1, "cat": 1}:
		var t: Array = {
			"guide": [[["guide", "Guide", "The sawmill is east, past the forest. Follow the signs."]], [["guide", "Guide", "West are the ruins and the mountain. From the top you can see everything, even the sea."]]],
			"woman": [[["woman", "Townswoman", "Eat while it's hot, dragon or no dragon."]], [["woman", "Townswoman", "The boars come out in the daytime. At night it's wolves. Better boars."]]],
			"wizard_free": [[["wizard_free", "Wizard", "Ash... Where do I know that smell from?"]], [["wizard_free", "Wizard", "There's a cave under the road. Dark. I went in once and came out very quickly."]]],
			"villager": [[["villager", "Townsman", "I saw boards. The boards are almost straight!"]]] if Sawmill.step_of() >= 3 else [[["villager", "Townsman", "I'd build it myself. But then it would have to be built again."]]],
			"bear_man": [[["bear_man", "Bear Man", "Mine hasn't lain down yet. But it listens."]]],
			"trainer": [[["trainer", "Old Warrior", "Rest. The next road will be longer."]], [["trainer", "Old Warrior", "An axe for trees, a mace for stone. And a bear for both, if you're in a hurry."]]],
			"daughter": [[["daughter", "Warrior's Daughter", "Father smiled today. I'd forgotten he could."]]],
			"cat": [[["hero", "Hero", "You again. And how did you get here before me?"]]],
		}[id]
		if id == "bear_man":
			continue
		var talk := StoryTalk.make(self, _people[id], t)
		if id in ["guide", "daughter"]:
			talk.special = _worried.bind(id)
		if id == "trainer":
			talk.special = func(): return await smith.trainer_talk() or await tale.trainer_talk()
		elif id == "woman":
			talk.special = func(): return await hunt.woman_talk()
		elif id == "wizard_free":
			talk.special = func(): return await hunt.wizard_talk() or await tale.wizard_talk()
		add_child(talk)
	friend = BearFriend.make(self)
	add_child(friend)
	tavern = TavernRoom.make(self)
	add_child(tavern)
	mill = Sawmill.make(self)
	add_child(mill)
	guest = SkyGuest.make(self)
	add_child(guest)
	smith = Blacksmith.make(self)
	add_child(smith)
	hunt = WolfHunt.make(self)
	add_child(hunt)
	tale = DragonTale.make(self)
	add_child(tale)

## The guide and the daughter have something to say about the bear man
func _worried(id: String) -> bool:
	if id == "guide" and friend.guide_lines().is_empty() and await guest.guide_talk():
		_site_changed()
		return true
	var lines: Array = friend.guide_lines() if id == "guide" else friend.daughter_lines()
	if lines.is_empty():
		return false
	player.velocity.x = 0.0
	await DialogueBox.say(self, lines)
	if id == "guide":
		friend.guide_done()
	else:
		friend.daughter_done()
	_site_changed()
	return true

# ------------------------------------------------------------------ the carpenter

func _set_carpenter() -> void:
	if int(GameState.world["carpenter"]) == 0:
		_carpenter = _person("carpenter", MILL_X + 52.0, 197.0, "sit")
		_carpenter.flip_h = true
		ui.quest = "Find the carpenter: the sawmill in the east"
	else:
		_carpenter = _person("carpenter", 5716.0, 300.0)
		_carpenter.flip_h = true
		_carpenter_talk()
		_mill = 2

func _carpenter_talk() -> void:
	add_child(StoryTalk.make(self, _carpenter, [], _ask_carpenter))
	_site_changed()

func _say(lines: Array) -> void:
	player.velocity.x = 0.0
	var side := signf(player.global_position.x - _carpenter.position.x)
	_carpenter.flip_h = side < 0.0
	_carpenter.play("talk")
	await DialogueBox.say(self, lines)
	if is_instance_valid(_carpenter):
		_carpenter.play("idle")

func _site_changed() -> void:
	if ui and friend:
		ui.quest2 = friend.errand()
		if ui.quest2 == "" and not friend.guide_lines().is_empty():
			ui.quest2 = "The guide wants to talk to you"
	if ui and mill:
		ui.quest3 = mill.errand()
	if ui and guest:
		ui.quest4 = guest.errand()
	if ui and smith:
		ui.quest5 = smith.errand()
	if ui and hunt:
		ui.quest6 = hunt.errand()
	if ui and tale:
		ui.quest7 = tale.errand()
	if ui == null or int(GameState.world["carpenter"]) == 0:
		return
	if mill and mill.away():
		ui.quest = ""
		return
	if site.working():
		ui.quest = site.job_text()
	elif site.resting():
		ui.quest = tr("The building goes on tomorrow. Sleep by the fire")
	elif site.active():
		var l := site.lacks()
		ui.quest = tr("Talk to the carpenter: time to build") if l[0] + l[1] == 0 else tr("For the next stage gather: %d stone, %d wood") % l
	elif site.left().is_empty():
		ui.quest = ""
	else:
		ui.quest = tr("Talk to the carpenter: what do we build?")

func _ask_carpenter() -> void:
	if _busy or PlayerInput.locked:
		return
	if await mill.talk():
		_site_changed()
		return
	if site.working():
		await _say([["carpenter", "Carpenter", ["Break up those black beams. A bear would do it in no time.", "Logs are in the pile on the right. A bear carries two at once.", "Take the shingles up the scaffold. I'm not climbing any roof ever again."][int(site.state()["stage"])]]])
	elif site.resting():
		await _say([["carpenter", "Carpenter", "That's all for today. Wood has to settle, and so do I. Come tomorrow."]])
	elif site.active():
		var l := site.lacks()
		if l[0] + l[1] > 0:
			await _say([["carpenter", "Carpenter", "Not enough for the next stage. Trees in the forest, boulders at the ruins and the mine."]])
		else:
			await _say([["carpenter", "Carpenter", ["First we clear the place. Everything black goes.", "Now the walls. I hold, you carry.", "The roof! My favourite part, when someone else does it."][int(site.state()["stage"])]]])
			site.start_stage()
	elif site.left().is_empty():
		await _say([["carpenter", "Carpenter", "Two houses and nobody fell off a roof. A good season."]])
	else:
		if GameState.world["built"].is_empty():
			await _say([["carpenter", "Carpenter", "I've had a look. Hm. Well. A nightmare."], ["carpenter", "Carpenter", "Two places are worth the work. One now, the other later. Which one first, you decide."]])
		else:
			await _say([["carpenter", "Carpenter", "One stands. Shall we take the second?"]])
		var panel := BuildPanel.open(self, site.left())
		panel.chosen.connect(func(id):
			site.choose(id)
			_ask_carpenter.call_deferred())
	_site_changed()

## A finished house: everyone comes to look
func _opening_day(id: String) -> void:
	_busy = true
	PlayerInput.locked = true
	await _wait(1.2)
	var x: float = BuildingSite.PLANS[id]["x"]
	for i in 4:
		ParticleBurst.spawn_at(self, Vector2(x - 60.0 + i * 40.0, 150.0), 14, Color("ffd873"), Color("ff9a8c"), 30.0, 120.0, 1.2, 3, 70.0)
	AudioManager.play_sfx("achievement")
	await DialogueBox.say(self, {
		"tavern": [["carpenter", "Carpenter", "There. A tavern. It even stands straight, look."], ["guide", "Guide", "The village smelled of smoke for so long. Tonight it will smell of soup."], ["carpenter", "Carpenter", "And I'll put a proper table in. For arms, not for plates."]],
		"house2": [["carpenter", "Carpenter", "Two floors! I only fell once, and not far."], ["woman", "Townswoman", "A roof. A real one. Take the tents down before I start crying."], ["guide", "Guide", "For now everyone sleeps here. Later we'll see what this house wants to be."]],
	}[id])
	PlayerInput.locked = false
	_busy = false
	_site_changed()

func _mill_tick() -> void:
	if _mill == 2:
		return
	var x := player.global_position.x
	if _mill == 0 and absf(x - MILL_X) < 330.0:
		_mill = 1
		_mill_wolves.clear()
		for wx in MILL_WOLVES:
			var f := Foe.create("wolf")
			f.position = Vector2(wx, 300.0 - Foe.KINDS["wolf"]["size"].y * 0.5 - 1.0)
			add_child(f)
			_mill_wolves.append(f)
		_call_for_help()
	elif _mill == 1:
		if _mill_wolves.all(func(f): return not is_instance_valid(f) or f.is_dead):
			if not _busy and player.is_on_floor():
				_saved()
		elif absf(x - MILL_X) > 1100.0:
			for f in _mill_wolves:
				if is_instance_valid(f):
					f.queue_free()
			_mill = 0

func _call_for_help() -> void:
	_carpenter.play("talk")
	player.focus_camera_on(Vector2(MILL_X, 230), 1.6)
	player._show_feedback(tr("\"Hey! Up here! Wolves!\""), Color(1.0, 0.9, 0.6))
	AudioManager.play_sfx("yeti_roar")

func _saved() -> void:
	_mill = 2
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	await _wait(0.6)
	# he climbs down at last
	var side := -1.0 if player.global_position.x < MILL_X else 1.0
	_carpenter.play("idle")
	var tw := create_tween()
	tw.tween_property(_carpenter, "position:x", MILL_X + side * 104.0, 0.7)
	tw.tween_property(_carpenter, "position:y", 277.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_carpenter.flip_h = side < 0.0
	await tw.finished
	AudioManager.play_sfx("step_heavy")
	player.facing_direction = signf(_carpenter.position.x - player.global_position.x)
	player.update_facing_visuals()
	_carpenter.flip_h = player.global_position.x < _carpenter.position.x
	_carpenter.play("talk")
	await DialogueBox.say(self, [
		["carpenter", "Carpenter", "Two days! Two days on that roof! I ate moss, boy."],
		["hero", "Hero", "Are you the carpenter?"],
		["carpenter", "Carpenter", "After the wolves, the first thing you ask about is work. I like you."],
		["hero", "Hero", "Our village burned down. We need houses."],
		["carpenter", "Carpenter", "Houses I can do. The sawmill's a wreck, but the hands are fine. Bring wood and stone, I'll wait for you there."],
	])
	PlayerInput.locked = true
	GameState.world["carpenter"] = 1
	GameState.save_progress()
	AudioManager.play_sfx("star")
	_carpenter.flip_h = true
	_carpenter.play("walk")
	PlayerInput.locked = false
	_busy = false
	var old := _carpenter
	var go := create_tween()
	go.tween_property(old, "position:x", old.position.x - 260.0, 2.8)
	go.parallel().tween_property(old, "modulate:a", 0.0, 0.8).set_delay(2.0)
	go.tween_callback(old.queue_free)
	_set_carpenter()

# ------------------------------------------------------------------ every moment

func _tick(delta: float) -> void:
	if finished:
		return
	var at := player.global_position
	# the camera shows the ground a little below the middle, underground too
	if tavern.inside:
		ui.quiet = true
		return
	player.camera.limit_bottom = int(maxf(392.0, at.y + 128.0))
	var dark := 0.0
	for r in DARK:
		if r.has_point(at):
			dark = maxf(dark, clampf(minf(at.x - r.position.x, r.end.x - at.x) / 60.0, 0.0, 1.0) * clampf((at.y - r.position.y) / 40.0, 0.0, 1.0))
	_dark.strength = move_toward(_dark.strength, dark, delta * 2.5)
	if Input.is_action_just_pressed("map") and not PlayerInput.locked and not _busy:
		MapPanel.open(self)
	var z := 0
	for i in ZONES.size():
		if at.x >= ZONES[i][0]:
			z = i
	if WolfHunt.DEN.has_point(at):
		z = 4               # the den belongs to the boar forest
	if z != _zone:
		if _zone >= 0:
			_music()
		_zone = z
		ui.place(zone_name(z))
		if not z in GameState.world["seen"]:
			GameState.world["seen"].append(z)
	if at.x > 15020.0 and not _sea_seen:
		_sea_seen = true
		player._show_feedback(tr("Only the sea from here on. For now."), Color(0.85, 0.95, 1.0))
	ui.quiet = _hint_panel.visible
	sky.shore(clampf((at.x - 14480.0) / 420.0, 0.0, 1.0))
	_teach(at)
	_mill_tick()
	_spawn_check -= delta
	if _spawn_check <= 0.0:
		_spawn_check = 0.25
		_stream()

var _taught := {}

func _teach(at: Vector2) -> void:
	if not _taught.has("map") and absf(at.x - 5325.0) > 440.0:
		_taught["map"] = true
		_hint("[M]: map of the world. Gold names are new places.", func(): return Input.is_action_just_pressed("map"))
	if not _taught.has("swim") and player.swim.active:
		_taught["swim"] = true
		_hint("In the water: up and down steer, jump at the surface leaps out. Watch the bubbles, that is your air.", func(): return not player.swim.active)
	if not _taught.has("edge") and ((at.x < 1770.0 and at.y < 290.0) or (at.x > 6380.0 and at.x < 7850.0 and at.y < 190.0)):
		_taught["edge"] = true
		_hint("Hold toward an edge in the air: you catch it and climb up. Jump at a vine to swing.", func(): return player.holds.busy())

## Enemies live only near the hero
func _stream() -> void:
	if tale and tale.raid.on:
		return
	var at := player.global_position
	var night := sky.phase == "night"
	for s in _slots:
		var f = s["node"]
		if f != null:
			if not is_instance_valid(f) or f.is_dead:
				s["node"] = null
				s["dead"] = true
			elif absf(f.global_position.x - at.x) > 1100.0 or absf(f.global_position.y - at.y) > 800.0:
				f.queue_free()
				s["node"] = null
			continue
		if s["dead"]:
			continue
		var sp: Array = s["spec"]
		if (sp[3] == "night" and not night) or (sp[3] == "day" and night):
			continue
		var d := absf(sp[1] - at.x)
		if d < 430.0 and absf(sp[2] - at.y) < 260.0 or d > 760.0 or absf(sp[2] - at.y) > 620.0:
			continue            # never in plain sight, never too far
		s["node"] = _make(s)

func _make(s: Dictionary) -> Foe:
	var sp: Array = s["spec"]
	if s.has("tower"):
		var t: Array = s["tower"]
		return TowerWatch.sentry(self, t[0], 300.0, t[1], t[2], t[3])
	var f: Foe
	if sp.size() > 4:
		f = Watch.guard(sp[0], sp[4], sp[5], sp[2], 1.0 if int(sp[1]) % 20 == 0 else -1.0)
	else:
		f = Foe.create(sp[0])
		f.position = Vector2(sp[1], sp[2] - Foe.KINDS[sp[0]]["size"].y * 0.5 - 1.0)
		if sp[0] == "wolf":      # her pack remembers how the hunt ended
			f.tame = WolfHunt.choice() == "calm"
			f.extra_hp = 3 if WolfHunt.choice() == "kill" else 0
	add_child(f)
	return f

## Test Mode: jump to a place from the map
func travel_to(zone: int) -> void:
	_clear_foes()
	var x := clampf(ZONES[zone][0] + 130.0, 60.0, WIDTH - 60.0)
	player.respawn_at(Vector2(x, ground_at(x) - 30.0))
	player.velocity = Vector2.ZERO

func _clear_foes() -> void:
	for s in _slots:
		if s["node"] != null and is_instance_valid(s["node"]):
			s["node"].queue_free()
		s["node"] = null

# ------------------------------------------------------------------ fires, nights, falls

func _fire_reached(i: int) -> void:
	if int(GameState.world["fire"]) == i:
		return
	GameState.world["fire"] = i
	spawns[0] = FIRES[i] + Vector2(26, -26)
	player.heal_full()
	GameState.save_progress()
	AudioManager.play_sfx("checkpoint")

func _sleep(i: int) -> void:
	if _busy:
		return
	if get_tree().get_nodes_in_group("foes").any(func(f): return not f.is_dead and f.global_position.distance_to(player.global_position) < 260.0):
		player._show_feedback(tr("Not with enemies around"), Color(1.0, 0.8, 0.5))
		return
	_busy = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_fire_reached(i)
	player.story_anim = "kneel"
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	var veil := ColorRect.new()
	veil.color = Color(0.03, 0.03, 0.08, 0.0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(veil)
	await create_tween().tween_property(veil, "color:a", 1.0, 0.9).finished
	GameState.world["day"] = int(GameState.world["day"]) + 1
	GameState.world["clock"] = 0.0
	sky.jump()
	_clear_foes()
	_morning()
	player.heal_full()
	await _wait(0.5)
	await create_tween().tween_property(veil, "color:a", 0.0, 1.0).finished
	layer.queue_free()
	player.story_anim = ""
	PlayerInput.locked = false
	_busy = false

func _morning() -> void:
	mill.morning()
	for s in _slots:
		s["dead"] = false
	_site_changed()
	for g in _gather:
		if not g.visible or absf(g.global_position.x - player.global_position.x) > 20.0:
			g.refresh()
	GameState.save_progress()

func _after_fall() -> void:
	_clear_foes()
	smith.reset()
	hunt.reset()
	tale.raid.reset()
	for s in _slots:
		s["dead"] = false
	if _mill == 1:
		for f in _mill_wolves:
			if is_instance_valid(f):
				f.queue_free()
		_mill = 0

func _exit_tree() -> void:
	if GameState.story_stage == stage or GameState.test_mode:
		GameState.save_progress()
