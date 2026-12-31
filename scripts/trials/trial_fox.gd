class_name TrialFox
extends SpiritTrial

## Speed: burrows, long jumps with the dash, crystals that give the dash back.

func _setup() -> void:
	time = "evening"
	camera_top = -900
	camera_bottom = 470
	world_bottom = 900.0
	death_y = 1100.0
	_frame("fox")
	words = ["Too slow, two-legs. Catch me.", "Oh! You do have a tail after all.", "Quick enough. Run with me."]
	ground(460)
	station(-60, -24)
	low(150)
	ground(170)
	_tip("[K]: a dash. In the air it carries you over wide gaps.", 420.0)
	station(-20, -24)
	gap(290)
	ground(260, 10)
	block(130, 46, 40)
	station(-30, -24)
	gap(200)
	low(200)
	ground(80)
	station(-10, -24)
	gap(300)
	ground(120, -20)
	crystal(300, -70)
	_tip("The crystals give the dash back.", 600.0)
	gap(580)
	ground(300, 20)
	station(-120, -24)
	low(120)
	ground(60)
	gap(290)
	low(220)
	ground(70)
	station(-10, -24)
	crystal(290, -60)
	crystal(620, -90)
	gap(900)
	ground(340, 10)
	station(-160, -24)
	block(150, 50, 44)
	gap(290)
	ground(90)
	gap(290)
	ground(90, -30)
	station(-10, -24)
	gap(300)
	low(260)
	ground(700)
	_end()
