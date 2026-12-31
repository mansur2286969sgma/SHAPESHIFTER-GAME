class_name DlcCrag
extends DlcLevel

## The seal on the crag: the tiger runs up, stones and fists come down.

func _setup() -> void:
	time = "night"
	biome = "peak"
	background = "mountains"
	camera_top = -2600
	camera_bottom = 560
	world_bottom = 1200.0
	death_y = 1500.0
	next = "dlc_giant"
	lend = ["tiger"]
	_part("dlc_crag")
	ground(460)
	gate(-70, -44, "tiger")
	_tip("[Animal1] the tiger: slopes, claws, long leaps.", 420.0)
	wall(210)
	ground(280)
	roots(110)
	wall(240)
	ground(380)
	checkpoint(330)
	band(130, ["archer", "rogue"])
	cliffs(-60, 700, -330)
	hook(160)
	hook(415)
	gap(565)
	ground(500, 24)
	shaft(290)
	ground(420)
	slam(260)
	slam(90)
	wall(230)
	ground(300)
	checkpoint(260)
	crumbs([[130, -6], [290, -36]])
	gap(420)
	ground(340, 10)
	falling(-240)
	falling(-140)
	roots(60)
	gap(280)
	ground(260, -10)
	wall(280)
	ground(360)
	checkpoint(320)
	slam(180)
	avalanche(860, 260)
	ground(280)
	wall(320)
	ground(1000)
	checkpoint(920)
	seal_here(420)
	_close_end()

func _decorate() -> void:
	super._decorate()
	AmbientFX.add_to(self, "snow", 50)
	_far_giant = FarGiant.new()
	_far_giant.level = self
	_far_giant.x = -190.0
	add_child(_far_giant)

func _story() -> void:
	AudioManager.set_music_state("exploration", "sky")
	if spawn_index == 0:
		line("It has noticed. Good. Up, then.", HER, 3.0)

func _seal_broken() -> void:
	line("...I... feel...", DEEP, 1.8)
	super._seal_broken()
