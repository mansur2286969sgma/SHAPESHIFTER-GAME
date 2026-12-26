class_name ShowRocks
extends ChaseLevel

## Part two: the lynx. Up the frozen rocks, stones fall, shadows run beside.

var _packs: Array = []              # [x, wolves]
var _foes: Array = []

func _setup() -> void:
	level_id = "show_rocks"
	stage = "show_rocks"
	biome = "peak"
	background = "forest"
	time = "evening"
	camera_top = -1900
	camera_bottom = 520
	world_bottom = 1000.0
	death_y = 1200.0
	solids.append([Vector2(-60, -1900), Vector2(0, 1000), false])
	spawns = [Vector2(200, 270)]
	ground(620)
	falling(-190)
	gap(240)
	ground(330, -10)
	wall(250)
	ground(520)
	_packs.append([cx - 160.0, 2])
	falling(-330)
	gap(560)
	cx -= 560.0
	crumbs([[100, -10], [260, -40], [430, -20]])
	cx += 560.0
	ground(300, 20)
	checkpoint(220)
	wall(240)
	ground(130)
	wall(240)
	ground(560)
	falling(-420)
	falling(-280)
	falling(-140)
	gap(280)
	ground(420, 60)
	_packs.append([cx - 180.0, 3])
	gap(620)
	cx -= 620.0
	ring(150, -120)
	ring(330, -150)
	ring(500, -120)
	cx += 620.0
	ground(360, 30)
	checkpoint(280)
	ground(280, 80)
	ground(280, 80)
	falling(-140)
	ground(280, 80)
	gap(240)
	ground(260, 30)
	wall(320)
	ground(420)
	_packs.append([cx - 200.0, 2])
	falling(-60)
	gap(300)
	ground(260, 80)
	gap(300)
	ground(260, 90)
	gap(260)
	ground(800, 60)
	level_end = cx

func _decorate() -> void:
	super._decorate()
	AmbientFX.add_to(self, "snow", 60)
	for x in [level_end - 60.0, level_end - 300.0]:
		_prop("stone_arch", x, cy)

func _begin() -> void:
	super._begin()
	AudioManager.set_music_state("combat", "peak")
	dark.on = true
	dark.place(player.global_position.x - 470.0)
	_put_foes()
	line("Still there.", HER)

func _put_foes() -> void:
	for f in _foes:
		if is_instance_valid(f):
			f.queue_free()
	_foes.clear()
	for q in _packs:
		if q[0] < spawns[spawn_index].x:
			continue
		var y := _ground_at(q[0])
		for i in q[1]:
			var f := Foe.create("wolf")
			f.shade = true
			f.position = Vector2(q[0] + i * 46.0, y - 14.0)
			add_child(f)
			_foes.append(f)

func _ground_at(x: float) -> float:
	for s in solids:
		if x >= s[0].x and x <= s[1].x and s[1].y >= world_bottom and s[0].y > camera_top + 10.0:
			return s[0].y
	return 300.0

func _after_fall() -> void:
	super._after_fall()
	_put_foes()

func _tick(delta: float) -> void:
	super._tick(delta)
	var x := player.global_position.x
	if x > 700.0 and once("hint"):
		_hint("The lynx: [J] claws, [L] a pounce.", func(): return false)
	if x > _packs[1][0] - 700.0 and once("v"):
		line("Those who run are easy to find.", VOICE, 2.8)
	if x > level_end - 760.0 and once("cave"):
		line("A cave. In, quickly!")
	if x > level_end - 60.0 and not finished:
		finished = true
		go_to_stage("show_cave")
