class_name DlcBurrow
extends DlcLevel

## The seal under the ground: the mole digs, the fox flies through what falls.

func _setup() -> void:
	time = "night"
	biome = "caves"
	background = "caves"
	camera_top = -500
	camera_bottom = 1300
	world_bottom = 1700.0
	death_y = 2000.0
	next = "dlc_crag"
	lend = ["mole", "fox"]
	_part("dlc_burrow")
	tunnel(460, 150)
	_tip("[Animal1] the mole digs soft earth, [Animal2] the fox dashes over gaps.", 500.0)
	dirt(130, 5, 7)
	tunnel(420, 130)
	band(160, ["rogue", "archer"])
	plug()
	tunnel(420, 150)
	checkpoint(330)
	falling(-250, 146)
	falling(-150, 146)
	gate(70, -60, "fox")
	_chasm(330)
	tunnel(120, 150)
	_chasm(340)
	tunnel(420, 150)
	band(150, ["brute"])
	dirt(60, 2, 7)
	plug()
	tunnel(360, 110)
	checkpoint(270)
	dirt(200, 6, 5)
	tunnel(160, 160)
	crystal(300, -70)
	_chasm(600, 190.0)
	tunnel(300, 160)
	falling(-200, 156)
	falling(-110, 156)
	dirt(70, 3, 7)
	tunnel(260, 170)
	plug()
	tunnel(1000, 230)
	checkpoint(900)
	seal_here(420)
	_close_end()

func _chasm(w: float, room := 170.0) -> void:
	solids.append([Vector2(cx, camera_top), Vector2(cx + w, cy - room), false])
	gap(w)

func _decorate() -> void:
	super._decorate()
	CampProps.wall(self, "mine_wall", Rect2(0, 100, level_end, 1100), -8)
	for i in 16:
		var x := 240.0 + i * 270.0
		var y := _floor_at(x)
		if y == INF:
			continue
		var c := CampProps.picture("vial_1", Vector2(x, y), -4)
		c.position.y = y - c.texture.get_height() * 0.5
		add_child(c)
		if Settings.lighting:
			Lighting.add_light(c, Color(0.7, 0.45, 1.0), 0.6, 1.3)

func _floor_at(x: float) -> float:
	var y := INF
	for s in solids:
		if x >= s[0].x and x <= s[1].x and s[1].y >= world_bottom - 1.0 and s[0].y > camera_top + 1.0:
			y = minf(y, s[0].y)
	return y

func _story() -> void:
	AudioManager.set_music_state("exploration", "caves")
	if spawn_index == 0:
		line("They have dug like moles. Well. So can I.", HER, 3.2)

func _seal_broken() -> void:
	line("...why... so... loud...", DEEP, 1.8)
	super._seal_broken()
