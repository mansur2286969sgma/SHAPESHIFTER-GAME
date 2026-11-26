class_name PlaceholderLevel
extends Node2D

## Minimal flat placeholder level for Level 2 and Level 3 end-to-end flow testing.

signal level_completed(time_taken: float, collectibles_found: int, total_collectibles: int)

@export var level_id: String = "level_2"
@export var level_title: String = "LEVEL 2: CAVERN (Placeholder)"
@export var fall_death_y: float = 600.0

var elapsed_time: float = 0.0
var is_completed: bool = false

@onready var player: Node2D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var goal_flag: Area2D = $GoalFlag
@onready var title_label: Label = $Environment/TitleLabel

func _ready() -> void:
	if title_label:
		title_label.text = level_title
	if player and spawn_point:
		player.global_position = spawn_point.global_position
		if player.has_method("set_camera_limits"):
			player.set_camera_limits(-300, -400, 900, 550)
	if hud and player and hud.has_method("setup_player"):
		hud.setup_player(player)
	if goal_flag and goal_flag.has_signal("goal_reached"):
		goal_flag.goal_reached.connect(_on_goal_reached)

func _physics_process(delta: float) -> void:
	if not is_completed:
		elapsed_time += delta
	if player and player.global_position.y > fall_death_y and spawn_point:
		player.respawn_at(spawn_point.global_position)

func _on_goal_reached() -> void:
	if is_completed:
		return
	is_completed = true
	GameState.record_level_completion(level_id, elapsed_time, [])
	level_completed.emit(elapsed_time, 0, 0)
	if hud and hud.has_method("show_level_complete"):
		hud.show_level_complete(elapsed_time, 0, 0)
