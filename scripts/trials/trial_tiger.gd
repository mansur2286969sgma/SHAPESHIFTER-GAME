class_name TrialTiger
extends SpiritTrial

## Strength and height: slopes, roots to cut, a chimney, an avalanche.

func _setup() -> void:
	time = "day"
	biome = "peak"
	background = "mountains"
	camera_top = -2200
	camera_bottom = 560
	world_bottom = 1200.0
	death_y = 1500.0
	_frame("tiger")
	words = ["The mountain is mine. Prove that it is yours.", "Good claws.", "Then we are one stripe."]
	ground(480)
	station(-30, -30)
	_tip("The tiger runs up steep slopes. Just run at them.", 240.0)
	wall(210)
	ground(280)
	roots(120)
	_tip("[J]: claws. They cut roots.", 200.0)
	station(-10, -30)
	wall(260)
	ground(220)
	gap(260)
	ground(260, -20)
	station(-40, -30)
	roots(110)
	gap(300)
	ground(420, 30)
	shaft(290)
	ground(300)
	station(-60, -30)
	falling(-160)
	wall(170)
	ground(90)
	wall(170)
	ground(260)
	station(-30, -30)
	crumbs([[130, -6], [300, -36]])
	gap(430)
	ground(200, 10)
	roots(90)
	station(-10, -30)
	avalanche(820, 250)
	ground(260)
	station(-60, -30)
	wall(300)
	ground(200)
	gap(280)
	ground(700, -10)
	_end()
