class_name ShowPass
extends ChaseLevel

## Between the forest and the rocks: the pass. Pure parkour, one trick at a time and then all of
## them together. Falls cost nothing but time, the dark is slow here.

var _tips: Array = []               # [x, text, x where it is done]

func _tip(text: String, long := 520.0) -> void:
	_tips.append([cx - 230.0, text, cx + long])

func _setup() -> void:
	level_id = "show_pass"
	stage = "show_pass"
	biome = "peak"
	background = "mountains"
	time = "night"
	camera_top = -1700
	camera_bottom = 520
	world_bottom = 1100.0
	death_y = 1300.0
	solids.append([Vector2(-60, -1700), Vector2(0, 1100), false])
	spawns = [Vector2(220, 270)]
	ground(620)
	# 1. the pendulum
	cliffs(-40, 900, -330)
	hook(180)
	gap(400)
	ground(200)
	hook(170)
	hook(450)
	hook(730)
	gap(900)
	ground(420, 20)
	checkpoint(330)
	# 2. the chimney
	_tip("Between two walls: jump from one to the other.", 60.0)
	shaft(290)
	ground(360)
	# 3. crystals
	_tip("A crystal in the air gives back the jump and the dash.", 480.0)
	cliffs(-60, 700)
	crystal(280, -100)
	crystal(470, -100)
	gap(680)
	ground(380, 30)
	checkpoint(300)
	# 4. springs
	spring(50, 800)
	ground(300, -230)
	spring(40, 800)
	ground(260, -230)
	# 5. the avalanche
	_tip("An avalanche! Jump on the blocks of snow, they ride down.", 760.0)
	cliffs(-120, 900, -250)
	avalanche(800, 150)
	ground(420)
	checkpoint(340)
	# 6. everything at once
	cliffs(-60, 1560, -330)
	hook(175)
	crystal(420, -110)
	hook(610)
	crumbs([[870, -10], [985, -36]])
	hook(1140, -210)
	crystal(1350, -110)
	gap(1450)
	ground(420, 20)
	checkpoint(330)
	shaft(290)
	ground(260)
	ground(300, 90)
	gap(260)
	ground(700, 60)
	level_end = cx

func _decorate() -> void:
	super._decorate()
	AmbientFX.add_to(self, "snow", 50)

func _begin() -> void:
	super._begin()
	AudioManager.set_music_state("combat", "sky")
	dark.pace = 125.0
	dark.far = 560.0
	dark.on = true
	dark.place(player.global_position.x - 560.0)
	line("Up. It's slower up there.")

func _tick(delta: float) -> void:
	super._tick(delta)
	var x := player.global_position.x
	for t in _tips:
		if x > t[0] and x < t[2] and once(t[1]):
			var to: float = t[2]
			_hint(t[1], func(): return player.global_position.x > to)
	if x > spawns[3].x and once("v"):
		line("You could have been a bird.", VOICE)
	if x > level_end - 60.0 and not finished:
		finished = true
		go_to_stage("show_rocks")
