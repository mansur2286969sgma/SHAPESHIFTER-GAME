class_name TestModeLevel
extends Node2D

## Test Mode room: an arena, a pool, a jump tower, a long gap for gliding and one of
## every toy the animals can use. Built in code; the panel (Tab) does the rest.

const PlayerScene = preload("res://scenes/player/player.tscn")
const HudScene = preload("res://scenes/ui/hud.tscn")
const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const BOSSES := [
	["Thornback", "res://scenes/objects/boar_boss.tscn"], ["Yeti", "res://scenes/objects/yeti_boss.tscn"],
	["Great Burrower", "res://scenes/objects/burrower_boss.tscn"], ["Shadow", "res://scenes/objects/shadow_boss.tscn"],
	["Wizard", ""], ["Great Bear", ""], ["Commander", ""],
]
const FLOOR_Y := 300.0
const BOTTOM := 520.0
const START := Vector2(120, 270)
## [name, left top, right bottom, one-way]
const SOLIDS := [
	["WallL", Vector2(-60, -700), Vector2(0, 360), false],
	["Arena", Vector2(0, 300), Vector2(1180, 380), false],
	["PoolBottom", Vector2(1180, 470), Vector2(1480, 520), false],
	["Yard", Vector2(1480, 300), Vector2(2000, 380), false],
	["Tower", Vector2(2000, -120), Vector2(2180, 380), false],
	["Valley", Vector2(2180, 420), Vector2(2800, 480), false],
	["Landing", Vector2(2800, 120), Vector2(3160, 380), false],
	["WallR", Vector2(3160, -700), Vector2(3220, 380), false],
	["StepA", Vector2(1890, 240), Vector2(1960, 252), true],
	["StepB", Vector2(1770, 180), Vector2(1840, 192), true],
	["StepC", Vector2(1890, 120), Vector2(1960, 132), true],
	["StepD", Vector2(1770, 60), Vector2(1840, 72), true],
	["StepE", Vector2(1890, 0), Vector2(1960, 12), true],
	["StepF", Vector2(1770, -60), Vector2(1840, -48), true],
	["LedgeL", Vector2(480, 210), Vector2(580, 222), true],
	["LedgeR", Vector2(860, 210), Vector2(960, 222), true],
]

var player: Player
var hud: CanvasLayer
var _boss: Node2D = null

func _ready() -> void:
	GameState.current_level_id = ""
	_build_world()
	player = PlayerScene.instantiate()
	player.position = START
	add_child(player)
	hud = HudScene.instantiate()
	add_child(hud)
	player.set_camera_limits(-60, -480, 3220, int(BOTTOM))
	hud.setup_player(player)
	player.player_died.connect(func(): player.respawn_at(START))
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.set_music_state("exploration", "forest")
	Lighting.apply(self)

func _physics_process(_delta: float) -> void:
	if player:
		var x := player.global_position.x
		var deep := (x > 1150.0 and x < 1510.0) or (x > 2150.0 and x < 2830.0)
		player.camera.limit_bottom = int(move_toward(player.camera.limit_bottom, BOTTOM if deep else FLOOR_Y + 92.0, 4.0))
	if player and player.global_position.y > BOTTOM + 80.0:
		player.respawn_at(START)

func _build_world() -> void:
	Backdrop.apply(self, "forest", "day", FLOOR_Y)
	var terrain := Node2D.new()
	terrain.name = "Terrain"
	add_child(terrain)
	for spec in SOLIDS:
		var a: Vector2 = spec[1]
		var b: Vector2 = spec[2]
		var body := StaticBody2D.new()
		body.name = spec[0]
		body.collision_layer = 2
		body.collision_mask = 5
		body.position = (a + b) * 0.5
		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var r := RectangleShape2D.new()
		r.size = b - a
		cs.shape = r
		cs.one_way_collision = spec[3]
		body.add_child(cs)
		terrain.add_child(body)
	TerrainArt.build(self, "forest", BOTTOM + 60.0, true)
	TerrainArt.skin_ledges(self, terrain, "forest")

	for x in [300.0, 380.0]:
		_scene("dummy_target", Vector2(x, FLOOR_Y - 24))
	_scene("water_zone", Vector2(1330, 390), {"zone_size": Vector2(300, 160), "is_deep": true})
	_scene("breakable_wall", Vector2(3010, 72))
	_scene("cuttable", Vector2(2930, 84))
	_scene("climbable_wall", Vector2(1986, 90), {"wall_size": Vector2(28, 400)})
	for p in [Vector2(640, 130), Vector2(800, 110)]:
		_node(GrappleRing.new(), p)
	_node(PogoLantern.new(), Vector2(720, 215))
	_node(DashCrystal.new(), Vector2(1330, 200))
	_node(SpringPad.new(), Vector2(1700, FLOOR_Y))
	_node(SpringPad.new(), Vector2(2760, 420))
	var sp := Spikes.new()
	sp.width = 48
	_node(sp, Vector2(1580, FLOOR_Y))
	var up := UpdraftZone.new()
	up.zone_size = Vector2(80, 560)
	_node(up, Vector2(2240, 140))
	var kinds: Array = WeaponRegistry.ALL.keys()
	for i in kinds.size():
		WeaponPickup.spawn(self, Vector2(200 + i * 34, 270), WeaponRegistry.make(kinds[i], true))
	_sign(Vector2(170, 262), "Body parts: claws attack, wings glide.\n[Block] blocks, [Body] changes the body.")
	_sign(Vector2(2100, -158), "Jump off and hold [Space] in the air:\nglide to the other side!")
	AmbientFX.add_to(self, "fireflies", 30)

func _node(n: Node2D, pos: Vector2) -> void:
	n.position = pos
	add_child(n)

func _scene(id: String, pos: Vector2, props: Dictionary = {}) -> void:
	var n: Node2D = (load("res://scenes/objects/%s.tscn" % id) as PackedScene).instantiate()
	for k in props:
		n.set(k, props[k])
	_node(n, pos)

func _sign(pos: Vector2, text: String) -> void:
	_scene("hint_sign", pos, {"hint_text": text})

## One boss in the arena; a new one replaces the old one
func spawn_boss(index: int) -> void:
	if _boss and is_instance_valid(_boss):
		_boss.queue_free()
		hud.hide_boss_bar()
	if BOSSES[index][1] == "":
		# bosses of the new campaign are built in code
		var b: StoryBoss = WizardBoss.new() if BOSSES[index][0] == "Wizard" else (CaptainBoss.new() if BOSSES[index][0] == "Commander" else BearBoss.new())
		_boss = b
		b.floor_y = FLOOR_Y
		b.beaten.connect(func(x): x.queue_free())
	else:
		_boss = (load(BOSSES[index][1]) as PackedScene).instantiate()
	_boss.arena_left = 420.0
	_boss.arena_right = 1160.0
	_boss.position = Vector2(960, FLOOR_Y - 40)
	if _boss is BoarBoss:
		_boss.position.y = FLOOR_Y - 20
	if _boss is BurrowerBoss:
		_boss.floor_y = FLOOR_Y
		_boss.ceiling_y = FLOOR_Y - 280.0
		_boss.slabs = PackedFloat32Array([600.0, 940.0])
	add_child(_boss)
	player.respawn_at(Vector2(460, FLOOR_Y - 30))
