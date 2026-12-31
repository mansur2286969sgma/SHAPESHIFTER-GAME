class_name DlcChapel
extends DlcLevel

## The seal under water: the pike swims in, the squirrel rises on the breath of the well.

func _setup() -> void:
	time = "evening"
	camera_top = -1300
	camera_bottom = 760
	world_bottom = 1200.0
	death_y = 1400.0
	next = "dlc_burrow"
	lend = ["fish", "squirrel"]
	_part("dlc_chapel")
	ground(420)
	_tip("These animals are with you here: [Animal1] the fish, [Animal2] the squirrel.", 500.0)
	pool(860, 300)
	reef(640, 60, 120, 300)
	window(360, 60, 210, 285, 300)
	reef(170, 60, 90, 300)
	ground(420, -30)
	band(170, ["rogue", "archer"])
	checkpoint(380)
	gate(60, -80, "squirrel")
	updraft(190, 140, 520)
	bough(380, -250, 100)
	updraft(730, 140, 640)
	bough(960, -330, 100)
	gap(1300)
	ground(360, -60)
	checkpoint(320)
	gate(-40, -50, "fish")
	pool(560, 340)
	window(400, 70, 40, 110, 340)
	window(180, 70, 255, 325, 340)
	ground(70, -30)
	pool(420, 240)
	reef(230, 60, 60, 240)
	ground(320, -20)
	checkpoint(280)
	spring(60, 780)
	gate(40, -210, "squirrel")
	updraft(330, 140, 620)
	bough(560, -320, 90)
	updraft(900, 140, 700)
	gap(1180)
	ground(980, 40)
	checkpoint(900)
	seal_here(420)
	_close_end()

func _decorate() -> void:
	super._decorate()
	for q in [[1500.0, 0], [3420.0, 1], [5400.0, 0]]:
		_prop("sky_pillar_%d" % q[1], q[0], _top(q[0]))
	for x in [level_end - 820.0, level_end - 610.0, level_end - 220.0, level_end - 70.0]:
		var s := _prop("sky_pillar_%d" % (int(x) % 2), x, cy)
		s.modulate = Color(0.72, 0.66, 0.86)

func _top(x: float) -> float:
	var y := cy
	for s in solids:
		if x > s[0].x and x < s[1].x and s[1].y >= world_bottom - 1.0:
			y = s[0].y
	return y

func _story() -> void:
	AudioManager.set_music_state("exploration", "coast")
	if spawn_index == 0:
		line("The river has come into the chapel. The first seal is behind it.", HER, 3.6)

func _seal_broken() -> void:
	line("...hhhhh...", DEEP, 1.6)
	super._seal_broken()
