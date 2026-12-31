class_name ChainRun
extends PathLevel

## The dance of the beasts: one long way where every piece needs another animal. Gates change the
## hero in the first half; in the second half he changes by himself.

var _tips: Array = []
var _waters: Array = []

func _tip(text: String, long := 300.0) -> void:
	_tips.append([cx - 230.0, text, cx + long])

func gate(dx: float, dy: float, id: String) -> void:
	add_at(FormGate.make(id, Vector2.ZERO), cx + dx, cy + dy)

func _setup() -> void:
	level_id = "run_chain"
	stage = "run_chain"
	time = "day"
	camera_top = -1600
	camera_bottom = 900
	world_bottom = 1300.0
	death_y = 1500.0
	lend = ["tiger", "squirrel", "fox", "mole", "fish", "bear", "bird"]
	solids.append([Vector2(-60, -1600), Vector2(0, 1300), false])
	spawns = [Vector2(120, 270)]
	# the tiger runs up, the squirrel sails
	ground(430)
	gate(-60, -44, "tiger")
	wall(230)
	ground(150)
	gate(50, -70, "squirrel")
	_air(330, 150, 460)
	gate(560, -190, "fox")
	crystal(760, -170)
	gap(1080)
	# the bear breaks the floor, the mole digs on
	ground(260, 40)
	checkpoint(200)
	gate(-40, -110, "bear")
	_tip("The bear: [S] + [J] in the air breaks the floor.", 200.0)
	_floor(110)
	tunnel_(230)
	gate(-120, -40, "mole")
	_dirt(80, 8, 4)
	tunnel_(280)
	ground(130, 0)
	gate(-40, -50, "fish")
	# the pike, and out in an arc
	_pool(520, 250)
	ground(70, -30)
	_pool(300, 190)
	gate(44, -84, "bird")
	ground(60, -20)
	gap(330)
	# up on the wings, down as whoever you like
	ground(200, -260)
	checkpoint(150)
	_tip("Now by yourself: [Animal1] [Animal2] [Animal3]. Each new animal in one leap brings its own jump and dash.", 700.0)
	gap(520)
	ground(150, 0)
	wall(170)
	ground(110)
	_air(360, 140, 420)
	gap(760)
	ground(140, 30)
	crystal(300, -60)
	gap(620)
	ground(900, 20)
	level_end = cx
	solids.append([Vector2(cx, -1600), Vector2(cx + 60, 1300), false])

func _air(dx: float, w: float, h: float) -> void:
	var z := UpdraftZone.new()
	z.zone_size = Vector2(w, h)
	z.rise_speed = 230.0
	add_at(z, cx + dx, cy + 160.0 - h * 0.5)

## A thin floor; under it a passage
func _floor(w: float) -> void:
	var at := Vector2(cx + w * 0.5, cy + 9.0)
	things.append(func():
		var b: BreakableWall = preload("res://scenes/objects/breakable_wall.tscn").instantiate()
		b.wall_size = Vector2(w, 18)
		b.use_sprite = false
		b.wall_color = Color("6a4a34")
		b.position = at
		add_child(b))
	cy += 200.0
	solids.append([Vector2(cx, cy), Vector2(cx + w, world_bottom), false])
	cx += w

func tunnel_(length: float) -> void:
	ground(length)
	solids.append([Vector2(cx - length, cy - 640.0), Vector2(cx, cy - 96.0), false])
	var r := Rect2(cx - length - 4.0, cy - 110.0, length + 8.0, 114.0)
	things.append(func(): CampProps.wall(self, "mine_wall", r, -7))

func _dirt(back: float, w: int, h: int) -> void:
	var f := DirtField.new()
	f.field_size = Vector2(w * 24, h * 24)
	add_at(f, cx - back + w * 12.0, cy - h * 12.0)

func _pool(width: float, depth: float) -> void:
	solids.append([Vector2(cx, cy + depth), Vector2(cx + width, world_bottom), false])
	var r := Rect2(cx, cy + 12.0, width, depth - 12.0)
	_waters.append(r)
	things.append(func(): SpiritTrial.fill(self, r))
	cx += width

func _begin() -> void:
	AudioManager.set_music_state("combat", "sky")
	_build_subtitles()
	player.swim.pools = _waters
	player.free_switching = true
	line("Nobody has ever run this road as one animal.", HER, 3.0)

func _tick(delta: float) -> void:
	super._tick(delta)
	var x := player.global_position.x
	for t in _tips:
		if x > t[0] and x < t[2] and once(t[1]):
			var to: float = t[2]
			_hint(t[1], func(): return player.global_position.x > to)
	if x > level_end - 560.0 and player.is_on_floor() and not finished:
		finished = true
		go_to_stage("demo_world")
