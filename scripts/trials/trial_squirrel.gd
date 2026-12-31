class_name TrialSquirrel
extends SpiritTrial

## Air: from crown to crown, warm air lifts whoever spreads the skin between the paws.

func _setup() -> void:
	time = "day"
	camera_top = -1500
	camera_bottom = 470
	world_bottom = 900.0
	death_y = 1100.0
	_frame("squirrel")
	words = ["Heavy one! Let the air hold you.", "Look, you've stopped looking down!", "Now you are light. Stay so."]
	ground(420)
	station(-20, -20)
	wall_up(110)
	ground(200)
	_tip("In the air hold [Space]: glide.", 460.0)
	station(-10, -20)
	gap(390)
	ground(150, 60)
	station(-10, -20)
	_tip("Warm air lifts you while you glide.", 420.0)
	updraft(250, 150, 420)
	bough(430, -190, 100)
	station(480, -210)
	bough(760, -150, 90, -1)
	station(800, -170)
	gap(1000)
	ground(160, 20)
	station(-20, -20)
	updraft(230, 130, 520)
	updraft(620, 130, 560)
	bough(860, -280, 100)
	station(910, -300)
	gap(1240)
	ground(130, -40)
	station(-10, -20)
	spring(40, 780)
	bough(210, -230, 80)
	bough(460, -330, 80, -1)
	station(500, -350)
	updraft(860, 130, 720)
	bough(1150, -420, 100)
	station(1200, -440)
	gap(1900)
	ground(800, 60)
	_end()

## A step up to jump on
func wall_up(h: float) -> void:
	ground(70, -h * 0.5)
	cy -= h * 0.5
