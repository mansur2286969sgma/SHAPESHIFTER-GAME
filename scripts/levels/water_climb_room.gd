class_name WaterClimbRoom
extends Node2D

## Test Room: "Water and Climb"
## Tests Fish (deep/shallow water, underwater tunnel & gate) and Tiger (claws, cuttables, climbing).

@export var fall_death_y: float = 750.0

@onready var player: Node2D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var goal_flag: Area2D = $GoalFlag

func _ready() -> void:
	GameState.current_level_id = "water_climb"
	if player and spawn_point:
		player.global_position = spawn_point.global_position
		if player.has_method("set_camera_limits"):
			player.set_camera_limits(-300, -400, 2600, 700)
		if player.has_signal("player_died"):
			player.player_died.connect(respawn_player)
	if hud and player and hud.has_method("setup_player"):
		hud.setup_player(player)
	if goal_flag and goal_flag.has_signal("goal_reached"):
		goal_flag.goal_reached.connect(func():
			if hud and hud.has_method("show_level_complete"):
				hud.show_level_complete(0.0, 0, 0)
		)

func _physics_process(_delta: float) -> void:
	if player and player.global_position.y > fall_death_y:
		respawn_player()

func respawn_player() -> void:
	if player and spawn_point:
		player.respawn_at(spawn_point.global_position)
