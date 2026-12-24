class_name RageBearForm
extends BearForm

## The hero out of control (chapter two): bigger, faster and stronger than the normal Bear.

func _init() -> void:
	super._init()
	sprite_folder = "rage_bear"
	collider_size = Vector2(50, 46)
	frame_size = Vector2i(84, 78)
	animations = {
		"idle": {"frames": 4, "fps": 6.0, "loop": true}, "run": {"frames": 8, "fps": 14.0, "loop": true},
		"jump": {"frames": 4, "fps": 8.0, "loop": false}, "fall": {"frames": 4, "fps": 8.0, "loop": true},
		"land": {"frames": 4, "fps": 12.0, "loop": false}, "attack": {"frames": 5, "fps": 20.0, "loop": false},
		"smash": {"frames": 5, "fps": 20.0, "loop": false}, "push": {"frames": 8, "fps": 9.0, "loop": true},
		"hurt": {"frames": 2, "fps": 6.0, "loop": true}, "roar": {"frames": 4, "fps": 10.0, "loop": true},
		"transform_intro": {"frames": 6, "fps": 10.0, "loop": false},
	}
	move_speed = 215.0
	acceleration = 1300.0
	jump_velocity = -400.0
	smash_damage = 4
	smash_reach = 48.0
	smash_cooldown = 0.28
	max_hp = 8
