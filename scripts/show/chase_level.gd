class_name ChaseLevel
extends PathLevel

## A scene of the presentation: a girl with the legs of a hare runs from the dark. Nothing here
## touches the main story or its save (GameState.show_mode).

const RUN_SPEED := 340.0
const JUMP := -480.0

var dark: ChaseDark

func _begin() -> void:
	# the girl: her own look, the legs of a hare, the lynx in the place of the tiger
	var girl: Resource = player.available_forms["human"]
	girl.sprite_folder = "runner"
	girl.move_speed = RUN_SPEED
	girl.jump_velocity = JUMP
	girl.acceleration *= 1.25
	var lynx := LynxForm.new()
	lynx.unlocked = true
	player.available_forms["tiger"] = lynx
	player.apply_form(girl, false)
	GameState.quick_slots_changed.emit(GameState.quick_slots)
	_build_subtitles()
	dark = ChaseDark.new()
	dark.player = player
	add_child(dark)
	dark.place(player.global_position.x - 560.0)
	dark.caught.connect(_caught)

func _caught() -> void:
	AudioManager.play_sfx("shadow_shift")
	player.trigger_screen_shake(8.0, 0.3)
	_fall_back()

func _after_fall() -> void:
	dark.place(player.global_position.x - 520.0)

func _slipped(to: Vector2) -> void:
	dark.place(minf(dark.edge, to.x - 420.0))
