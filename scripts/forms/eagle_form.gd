class_name EagleForm
extends BirdForm

## The full eagle of the story: bigger and stronger than the little bird of the old levels.
## Attack strikes with the talons, the heavy attack dives.

func _init() -> void:
	super._init()
	display_name = "Eagle"
	sprite_folder = "eagle"
	form_color = Color(0.69, 0.48, 0.28)
	collider_size = Vector2(30, 28)
	frame_size = Vector2i(92, 72)
	flight_speed = 275.0
	max_flight_time = 3.6
	peck_damage = 1
	peck_reach = 34.0
	peck_cooldown = 0.28
	dive_damage = 5
	max_hp = 4
	stamina_cost = 22.0
