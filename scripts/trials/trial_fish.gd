class_name TrialFish
extends SpiritTrial

## Water: between the reefs with a burst, and out of the water in an arc over the dams.

func _setup() -> void:
	time = "day"
	camera_top = -500
	camera_bottom = 720
	world_bottom = 1100.0
	death_y = 1300.0
	_frame("fish")
	words = ["Dry one. The river doesn't wait.", "Yes. Don't fight it. Lead it.", "Swim well, little pike."]
	ground(200)
	pool(700, 250)
	station(-420, 120)
	_tip("[K]: a burst through the water. It also hits enemies.", 500.0)
	reef(420, 60, 90, 250)
	window(180, 60, 160, 226, 250)
	station(-60, 200)
	ground(60, -20)
	_tip("Swim up fast: you leap out in an arc.", 200.0)
	station(-30, -50)
	pool(520, 230)
	reef(300, 50, 110, 230)
	window(150, 50, 130, 200, 230)
	station(-70, 170)
	ground(70, -30)
	station(-30, -70)
	pool(260, 200)
	ground(70, -30)
	station(-30, -70)
	pool(980, 380)
	station(-860, 280)
	reef(800, 70, 130, 380)
	window(560, 70, 270, 345, 380)
	station(-590, 320)
	reef(340, 70, 110, 380)
	station(-300, 60)
	window(130, 60, 290, 360, 380)
	station(-90, 330)
	ground(80, -10)
	station(-40, -80)
	pool(240, 180)
	ground(80, -40)
	station(-40, -70)
	pool(900, 260)
	station(-440, 130)
	_end()
