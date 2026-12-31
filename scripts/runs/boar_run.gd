class_name BoarRun
extends Chapter3Canopy

## A run after a big boar through the day forest. It ends when the hero reaches it, or the forest.

func _setup() -> void:
	level_id = "run_boar"
	stage = "run_boar"
	time = "day"
	camera_top = -900
	camera_bottom = 470
	world_bottom = 900.0
	death_y = 1100.0
	solids.append([Vector2(-60, -900), Vector2(0, 900), false])
	spawns = [Vector2(120, 270)]
	ground(620)
	block(180, 50, 40)
	gap(150)
	ground(340, 20)
	wall(150)
	ground(300)
	block(150, 46, 46)
	ground(260, 60)
	gap(170)
	ground(200, 10)
	vine(150, -235, 190)
	gap(330)
	ground(420, 20)
	block(280, 50, 44)
	block(120, 50, 60)
	wall(180)
	ground(260)
	gap(160)
	ground(240, 40)
	crumbs([[95, -10], [230, -30]])
	gap(330)
	ground(300, 30)
	ground(260, 60)
	gap(170)
	ground(320, -10)
	block(170, 60, 50)
	wall(130)
	ground(380)
	gap(170)
	ground(900, 60)
	level_end = cx

func _dress() -> void:
	_scout.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/wild_boar", Vector2i(64, 40), {"run": {"frames": 8, "fps": 16.0, "loop": true}, "idle": {"frames": 4, "fps": 5.0, "loop": true}})
	_tall = 19.0
	_pace = 228.0
	line("After it!", HER)

func _tick(delta: float) -> void:
	super._tick(delta)
	if not _busy and absf(_scout.position.x - player.global_position.x) < 46.0 and absf(_scout.position.y - player.global_position.y) < 60.0:
		_caught()

func _caught() -> void:
	_busy = true
	finished = true
	player.trigger_hitstop(0.08)
	AudioManager.play_sfx("bear_smash")
	ShockRing.spawn(self, _scout.position, Color(1.0, 0.85, 0.5), 60.0, 0.4, 4.0)
	go_to_stage("demo_world")
