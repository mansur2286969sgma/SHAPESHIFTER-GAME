class_name TestLevel
extends Node2D

## Main Test Level for the Shapeshifter prototype.
## Manages checkpoint respawning, goal completion, and HUD wiring.

@export var fall_death_y: float = 600.0

var current_checkpoint_pos: Vector2 = Vector2.ZERO

@onready var player: Node2D = $Player
@onready var respawn_point: Marker2D = $RespawnPoint
@onready var hud: CanvasLayer = $HUD
@onready var start_checkpoint: Area2D = $StartCheckpoint
@onready var goal_flag: Area2D = $GoalFlag

func _ready() -> void:
	if respawn_point:
		current_checkpoint_pos = respawn_point.global_position
	if start_checkpoint:
		current_checkpoint_pos = start_checkpoint.global_position
		if start_checkpoint.has_method("activate"):
			start_checkpoint.activate()
		if start_checkpoint.has_signal("checkpoint_activated"):
			start_checkpoint.checkpoint_activated.connect(_on_checkpoint_activated)
	
	if player:
		player.global_position = current_checkpoint_pos
		if player.has_signal("player_died"):
			player.player_died.connect(respawn_player)
	
	if hud and player and hud.has_method("setup_player"):
		hud.setup_player(player)
	
	if goal_flag and goal_flag.has_signal("goal_reached"):
		goal_flag.goal_reached.connect(_on_goal_reached)
	
	print("[TestLevel] Main level loaded successfully. Ready to test.")

func _physics_process(_delta: float) -> void:
	if player and player.global_position.y > fall_death_y:
		respawn_player()

func respawn_player() -> void:
	GameState.level_deaths += 1
	get_tree().call_group("hud", "flash_death")
	if player:
		if player.has_method("respawn_at"):
			player.respawn_at(current_checkpoint_pos)
		else:
			player.velocity = Vector2.ZERO
			player.global_position = current_checkpoint_pos

func _on_checkpoint_activated(pos: Vector2) -> void:
	current_checkpoint_pos = pos
	if player and player.has_method("heal_full"):
		player.heal_full()

func _on_goal_reached() -> void:
	if hud and hud.has_method("show_goal_reached"):
		hud.show_goal_reached()
