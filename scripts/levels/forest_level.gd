class_name ForestLevel
extends Node2D

## First real level: "Forest"
## Standalone level scene that emits level_completed when the goal flag is reached.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

signal level_completed(time_taken: float, collectibles_found: int, total_collectibles: int)

@export_group("Level Rules")
@export var level_id: String = "forest"
@export var fall_death_y: float = 650.0

@export_group("Camera Bounds")
@export var camera_limit_left: int = -300
@export var camera_limit_top: int = -600
@export var camera_limit_right: int = 6600
@export var camera_limit_bottom: int = 700

var current_checkpoint_pos: Vector2 = Vector2.ZERO
var elapsed_time: float = 0.0
var is_completed: bool = false
var collectibles_found: int = 0
var total_collectibles: int = 0
var newly_collected_ids: Array = []

@onready var player: Node2D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var start_spawn: Marker2D = $StartSpawn
@onready var goal_flag: Area2D = get_node_or_null("GoalFlag")

func _ready() -> void:
	GameState.current_level_id = level_id
	GameState.level_deaths = 0
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_music_state"):
		am.set_music_state("exploration", "forest")
	if start_spawn:
		current_checkpoint_pos = start_spawn.global_position
	
	# Connect all checkpoints in the level
	for cp in get_tree().get_nodes_in_group("checkpoints"):
		if cp.has_signal("checkpoint_activated"):
			cp.checkpoint_activated.connect(_on_checkpoint_activated)
	
	# Also check direct Checkpoints container if any
	var cp_container = get_node_or_null("Checkpoints")
	if cp_container:
		for cp in cp_container.get_children():
			if cp.has_signal("checkpoint_activated") and not cp.checkpoint_activated.is_connected(_on_checkpoint_activated):
				cp.checkpoint_activated.connect(_on_checkpoint_activated)
	
	# Connect all collectibles and skip already-saved ones on replay
	var already_saved: Array = GameState.get_collected_for_level(level_id)
	var cols = get_tree().get_nodes_in_group("collectibles")
	total_collectibles = cols.size()
	for col in cols:
		var cid = col.collectible_id if ("collectible_id" in col and not col.collectible_id.is_empty()) else col.name
		if cid in already_saved:
			collectibles_found += 1
			col.queue_free()
		elif col.has_signal("collected"):
			col.collected.connect(_on_collectible_collected)
	
	if player:
		player.global_position = current_checkpoint_pos
		if player.has_method("set_camera_limits"):
			player.set_camera_limits(camera_limit_left, camera_limit_top, camera_limit_right, camera_limit_bottom)
		if player.has_signal("player_died"):
			player.player_died.connect(respawn_player)
	
	if hud and player and hud.has_method("setup_player"):
		hud.setup_player(player)
	if hud and hud.has_method("update_collectibles"):
		hud.update_collectibles(collectibles_found, total_collectibles)
	if hud and hud.has_method("update_tokens"):
		hud.update_tokens(GameState.tokens + newly_collected_ids.size())
	
	if goal_flag and goal_flag.has_signal("goal_reached"):
		goal_flag.goal_reached.connect(_on_goal_reached)
	
	SpriteLoaderClass.apply_parallax_backgrounds(get_node_or_null("ParallaxBackground"), "forest")
	SpriteLoaderClass.skin_terrain_platforms(get_node_or_null("Terrain"), "terrain_forest")
	var ts = SpriteLoaderClass.build_tileset("res://assets/sprites/tilesets/forest_tileset.png")
	if ts != null:
		var tml = TileMapLayer.new()
		tml.name = "ForestTileMapLayer"
		tml.tile_set = ts
		add_child(tml)
	
	Spark.populate.call_deferred(self)
	BerryBush.populate.call_deferred(self)
	(func(): Lighting.apply(self)).call_deferred()
	if not GameState.tutorial_seen:
		GameState.tutorial_seen = true
		get_tree().call_group.call_deferred("hud", "show_controls_tutorial")
	AmbientFX.add_to(self, "fireflies", 36)
	AmbientFX.add_to(self, "leaves", 16)
	GrassTufts.add_to(self)
	print("[ForestLevel] Loaded. Collectibles: ", total_collectibles)

func _physics_process(delta: float) -> void:
	if not is_completed:
		elapsed_time += delta
	
	if player and player.global_position.y > fall_death_y:
		respawn_player()

func respawn_player() -> void:
	GameState.level_deaths += 1
	GameState.stat_add("falls")
	get_tree().call_group("hud", "flash_death")
	get_tree().call_group("boss_arena", "reset_fight")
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

func _on_collectible_collected(item: Node2D) -> void:
	collectibles_found += 1
	var cid = item.collectible_id if ("collectible_id" in item and not item.collectible_id.is_empty()) else item.name
	if not (cid in newly_collected_ids):
		newly_collected_ids.append(cid)
	if hud and hud.has_method("update_collectibles"):
		hud.update_collectibles(collectibles_found, total_collectibles)
	if hud and hud.has_method("update_tokens"):
		hud.update_tokens(GameState.tokens + newly_collected_ids.size())

func _on_goal_reached() -> void:
	if is_completed:
		return
	is_completed = true
	GameState.record_level_completion(level_id, elapsed_time, newly_collected_ids)
	level_completed.emit(elapsed_time, collectibles_found, total_collectibles)
	if hud and hud.has_method("show_level_complete"):
		hud.show_level_complete(elapsed_time, collectibles_found, total_collectibles)
	elif hud and hud.has_method("show_goal_reached"):
		hud.show_goal_reached()
