class_name Chapter3Pass
extends PathLevel

## Chapter 3: the road to the tower is watched, so the hero goes over the mountains at night.
## Slopes, the rope, a chimney, falling stones, and an avalanche on the way down.

var _tips: Array = []

func _tip(text: String, long: float) -> void:
	_tips.append([cx - 230.0, text, cx + long])

func _setup() -> void:
	level_id = "chapter3_pass"
	stage = "chapter3_pass"
	time = "night"
	biome = "peak"
	background = "mountains"
	camera_top = -1900
	camera_bottom = 520
	world_bottom = 1200.0
	death_y = 1500.0
	solids.append([Vector2(-60, -1900), Vector2(0, 1200), false])
	spawns = [Vector2(120, 270)]
	ground(520)
	wall(220)
	ground(200)
	wall(180)
	ground(360)
	checkpoint(270)
	cliffs(-40, 1000, -330)
	hook(165)
	gap(400)
	ground(220)
	hook(165)
	hook(430)
	gap(610)
	ground(420, 20)
	checkpoint(330)
	_tip("Two walls close together: jump from one to the other.", 60.0)
	shaft(290)
	ground(520)
	falling(-330)
	falling(-190)
	falling(-60)
	gap(170)
	ground(320, 20)
	spring(50, 800)
	ground(280, -220)
	wall(250)
	ground(420)
	checkpoint(330)
	cliffs(-60, 620)
	crumbs([[95, -6], [225, -30], [360, -6], [490, -34]])
	gap(580)
	ground(420, 20)
	falling(-200)
	checkpoint(300)
	_tip("An avalanche! Jump on the blocks of snow, they ride down.", 760.0)
	cliffs(-120, 1000, -250)
	avalanche(900, 260)
	ground(360)
	checkpoint(280)
	avalanche(760, 240)
	ground(300)
	ground(280, 80)
	ground(900, 80)
	level_end = cx

func _decorate() -> void:
	super._decorate()
	AmbientFX.add_to(self, "snow", 50)

func _begin() -> void:
	AudioManager.set_music_state("exploration", "sky")
	_build_subtitles()
	if spawn_index == 0:
		line("The road is watched. Over the mountain, then.", HER, 3.2)

func _tick(delta: float) -> void:
	super._tick(delta)
	var x := player.global_position.x
	for t in _tips:
		if x > t[0] and x < t[2] and once(t[1]):
			var to: float = t[2]
			_hint(t[1], func(): return player.global_position.x > to)
	if x > spawns[4].x + 60.0 and once("top"):
		line("There. The tower. And the river.", HER, 3.0)
	if x > level_end - 60.0 and not finished:
		finished = true
		go_to_stage("chapter3_tower")
