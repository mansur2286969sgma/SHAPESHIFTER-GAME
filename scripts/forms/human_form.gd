class_name HumanForm
extends "res://scripts/forms/base_form.gd"

## Human Form (Slot 1):
## Balanced platforming, melee punch, and ability to pick up sticks and stones.

@export_group("Human Combat")
@export var use_female_variant: bool = false
@export var punch_damage_unarmed: int = 1
@export var punch_reach_unarmed: float = 26.0
@export var punch_cooldown: float = 0.25

func _init() -> void:
	form_id = "human"
	display_name = "Human"
	form_color = Color(0.25, 0.65, 0.95) # Cyan / Blue
	collider_size = Vector2(24, 48)
	frame_size = Vector2i(40, 44)
	animations = {
		"idle": {"frames": 4, "fps": 6.0, "loop": true},
		"run": {"frames": 8, "fps": 14.0, "loop": true},
		"jump": {"frames": 4, "fps": 8.0, "loop": false},
		"fall": {"frames": 4, "fps": 8.0, "loop": true},
		"land": {"frames": 4, "fps": 12.0, "loop": false},
		"attack": {"frames": 4, "fps": 18.0, "loop": false},
		"hurt": {"frames": 4, "fps": 10.0, "loop": false},
		"punch": {"frames": 4, "fps": 18.0, "loop": false},
		"pickup": {"frames": 4, "fps": 10.0, "loop": false},
		"throw": {"frames": 4, "fps": 12.0, "loop": false},
		"transform_intro": {"frames": 6, "fps": 8.0, "loop": false},
		"claw_r": {"frames": 5, "fps": 24.0, "loop": false},
		"claw_l": {"frames": 5, "fps": 24.0, "loop": false},
		"claw_heavy": {"frames": 6, "fps": 24.0, "loop": false},
		"glide": {"frames": 4, "fps": 7.0, "loop": true},
		"sw_1": {"frames": 4, "fps": 18.0, "loop": false}, "sw_2": {"frames": 4, "fps": 18.0, "loop": false}, "sw_3": {"frames": 4, "fps": 16.0, "loop": false},
		"gs_1": {"frames": 6, "fps": 12.0, "loop": false}, "gs_2": {"frames": 6, "fps": 12.0, "loop": false}, "gs_heavy": {"frames": 6, "fps": 9.0, "loop": false},
		"spin": {"frames": 7, "fps": 16.0, "loop": false},
		"kneel": {"frames": 4, "fps": 4.0, "loop": true},
		"block": {"frames": 2, "fps": 3.0, "loop": true},
		"bite": {"frames": 5, "fps": 15.0, "loop": false}, "bite_hold": {"frames": 2, "fps": 6.0, "loop": true},
		"swim": {"frames": 6, "fps": 8.0, "loop": true}, "tread": {"frames": 4, "fps": 5.0, "loop": true},
		"scramble": {"frames": 8, "fps": 15.0, "loop": true},
		"hang": {"frames": 4, "fps": 3.0, "loop": true}, "pull_up": {"frames": 3, "fps": 13.0, "loop": false},
		"shell": {"frames": 2, "fps": 3.0, "loop": true}, "shell_slam": {"frames": 2, "fps": 12.0, "loop": true},
	}
	move_speed = 240.0
	acceleration = 1400.0
	friction = 1600.0
	jump_velocity = -420.0
	push_force = 40.0
	can_pick_up = true
	stamina_cost = 15.0
	max_hp = 5
	power = 1

var _slope := SlopeRun.new()

func on_exit(player: CharacterBody2D) -> void:
	_slope.stop(player)

## The claws of the tiger carry him up a steep slope
func handle_movement(player: CharacterBody2D, delta: float) -> bool:
	var arms: BodyPart = player.body.part_in("arms") if player.body else null
	if arms == null or arms.id != "tiger_claws" or player.held_item != null or player.guard.active:
		_slope.stop(player)
		return false
	return _slope.move(player, delta, 235.0, move_speed, 3.0)

func attack(player: CharacterBody2D) -> void:
	if player.has_method("perform_human_punch"):
		player.perform_human_punch()

## Special: throws the held Stick/Stone (needs the "Throw Item" upgrade), otherwise a dodge dash
func special_action(player: CharacterBody2D) -> void:
	# A grapple ring in reach: hook it. Holding a stick/stone: throw it. Otherwise a dodge dash.
	if player.has_method("try_grapple") and player.try_grapple():
		return
	if player.held_item != null and player.has_method("perform_human_throw"):
		player.perform_human_throw()
	elif player.has_method("perform_generic_dash"):
		player.perform_generic_dash()
