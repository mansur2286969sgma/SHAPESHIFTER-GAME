class_name TrialMole
extends SpiritTrial

## Under the ground: dig forward, down and up, stones fall from the ceiling behind and ahead.

func _setup() -> void:
	time = "night"
	biome = "caves"
	background = "caves"
	camera_top = -500
	camera_bottom = 1500
	world_bottom = 1900.0
	death_y = 2200.0
	_frame("mole")
	words = ["Who is stamping up there? Come down.", "Mm. You smell of earth. That is praise.", "The ground knows you now."]
	tunnel(440, 130)
	station(-20, -20)
	dirt(150, 6, 6)
	_tip("The mole digs: just push into soft earth.", 300.0)
	tunnel(260, 96)
	station(-30, -20)
	_tip("Down: hold [S].", 130.0)
	plug()
	tunnel(420, 96)
	station(-190, -20)
	dirt(300, 4, 4)
	dirt(140, 5, 4)
	falling(-60, 92)
	tunnel(300, 120)
	station(-30, -20)
	falling(-220, 116)
	falling(-110, 116)
	plug()
	tunnel(200, 96)
	gap_in(120)
	tunnel(360, 140)
	station(-200, -20)
	dirt(260, 9, 6)
	plug()
	tunnel(520, 96)
	station(-280, -20)
	dirt(440, 5, 4)
	falling(-250, 92)
	dirt(200, 7, 4)
	tunnel(240, 130)
	falling(-150, 126)
	gap_in(130)
	tunnel(240, 130)
	station(-60, -20)
	plug()
	tunnel(620, 110)
	dirt(560, 6, 5)
	dirt(330, 4, 5)
	_end()

func gap_in(w: float) -> void:
	solids.append([Vector2(cx, camera_top), Vector2(cx + w, cy - 140.0), false])
	gap(w)

func _decorate() -> void:
	super._decorate()
	CampProps.wall(self, "mine_wall", Rect2(0, 120, level_end, 1100))
	for i in 14:
		var c := CampProps.picture("vial_1", Vector2(300.0 + i * 250.0, 0), -4)
		c.position.y = _floor_at(c.position.x) - c.texture.get_height() * 0.5
		add_child(c)
		if Settings.lighting:
			Lighting.add_light(c, Color(1.0, 0.8, 0.5), 0.5, 1.2)

func _floor_at(x: float) -> float:
	var y := INF
	for s in solids:
		if x >= s[0].x and x <= s[1].x and s[1].y >= world_bottom - 1.0:
			y = minf(y, s[0].y)
	return y if y < INF else 300.0
