class_name LynxForm
extends TigerForm

## The lynx of the girl from the presentation. She moves like the Tiger (climbs, claws, pounces),
## only faster, and takes his place in the player: see ChaseLevel.

func _init() -> void:
	super._init()
	display_name = "Lynx"
	sprite_folder = "lynx"
	form_color = Color(0.86, 0.68, 0.48)
	collider_size = Vector2(38, 30)
	frame_size = Vector2i(64, 56)
	animations = {
		"idle": {"frames": 6, "fps": 6.0, "loop": true}, "run": {"frames": 8, "fps": 17.0, "loop": true},
		"jump": {"frames": 4, "fps": 10.0, "loop": false}, "fall": {"frames": 4, "fps": 8.0, "loop": true},
		"land": {"frames": 4, "fps": 16.0, "loop": false}, "attack": {"frames": 5, "fps": 20.0, "loop": false},
		"cut": {"frames": 5, "fps": 20.0, "loop": false}, "hurt": {"frames": 4, "fps": 10.0, "loop": false},
		"climb": {"frames": 8, "fps": 14.0, "loop": true}, "transform_intro": {"frames": 6, "fps": 8.0, "loop": false},
	}
	move_speed = 350.0
	acceleration = 2200.0
	jump_velocity = -470.0
	climb_speed = 265.0
	claw_reach = 38.0
	stamina_cost = 10.0
	max_hp = 5

var _run := SlopeRun.new()

func on_exit(player: CharacterBody2D) -> void:
	_run.stop(player)

func handle_movement(player: CharacterBody2D, delta: float) -> bool:
	return _run.move(player, delta, climb_speed, move_speed * 0.8, 5.0) or super.handle_movement(player, delta)
