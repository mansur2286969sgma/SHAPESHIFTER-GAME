class_name RiverRun
extends PathLevel

## Down the river: rafts drift along, rocks stand in the way, some stretches run against you.

func _setup() -> void:
	level_id = "run_river"
	stage = "run_river"
	time = "evening"
	camera_top = -500
	camera_bottom = 470
	world_bottom = 900.0
	death_y = 1100.0
	solids.append([Vector2(-60, -500), Vector2(0, 900), false])
	spawns = [Vector2(120, 270)]
	ground(420)
	_river(760, 150.0)
	ground(110, 10)
	_river(620, 190.0)
	ground(90, -50)
	vine(150, -225, 185)
	gap(320)
	ground(120, 40)
	_river(700, -70.0)
	ground(120)
	cliffs(-60, 640, -330)
	hook(165)
	hook(430)
	_river(600, 120.0)
	ground(110, 10)
	_river(900, 215.0)
	ground(120, -40)
	crumbs([[90, -10], [225, -30]])
	_river(330, 150.0)
	ground(120, 30)
	_river(700, 240.0)
	ground(900, 10)
	level_end = cx

func _river(width: float, v: float) -> void:
	avalanche(width, 0.0, "river")
	var a: Avalanche = _last_flow
	a.speed = v

func _begin() -> void:
	AudioManager.set_music_state("combat", "coast")
	_build_subtitles()
	line("Don't get your feet wet.", HER)

func _tick(delta: float) -> void:
	super._tick(delta)
	if player.global_position.x > level_end - 520.0 and not finished:
		finished = true
		go_to_stage("demo_world")
