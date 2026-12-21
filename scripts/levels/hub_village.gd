class_name HubVillage
extends Node2D

## Hub (Village) scene: player walks freely, talks to NPCs, checks the progress board,
## and enters unlocked level doors.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export var fall_death_y: float = 600.0
@export var camera_limit_left: int = -350
@export var camera_limit_top: int = -400
@export var camera_limit_right: int = 1470
@export var camera_limit_bottom: int = 550

@onready var player: Node2D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var dialogue_panel: PanelContainer = $DialogueCanvas/DialoguePanel
@onready var dialogue_title: Label = $DialogueCanvas/DialoguePanel/Margin/VBox/Title
@onready var dialogue_body: Label = $DialogueCanvas/DialoguePanel/Margin/VBox/Body
@onready var close_btn: Button = $DialogueCanvas/DialoguePanel/Margin/VBox/CloseButton
@onready var upgrade_panel: CanvasLayer = get_node_or_null("UpgradePanel")

func _ready() -> void:
	GameState.current_level_id = ""
	if GameState.pending_ending:
		GameState.pending_ending = false
		_play_ending()
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_music_state"):
		am.set_music_state("village")
	
	if player and spawn_point:
		player.global_position = spawn_point.global_position
		if player.has_method("set_camera_limits"):
			player.set_camera_limits(camera_limit_left, camera_limit_top, camera_limit_right, camera_limit_bottom)
	
	if hud and player and hud.has_method("setup_player"):
		hud.setup_player(player)
	# The village is safe: fainting (e.g. from Bird dives) just puts you back at the spawn
	if player and player.has_signal("player_died"):
		player.player_died.connect(func():
			get_tree().call_group("hud", "flash_death")
			if spawn_point:
				player.respawn_at(spawn_point.global_position))
	
	if dialogue_panel:
		dialogue_panel.visible = false
	if close_btn:
		close_btn.pressed.connect(func(): dialogue_panel.visible = false)
	
	_update_story_dialogue()
	
	# Connect NPCs (including Upgrade Keeper)
	var npcs = get_node_or_null("NPCs")
	if npcs:
		for npc in npcs.get_children():
			if npc.has_signal("dialogue_requested"):
				npc.dialogue_requested.connect(_on_dialogue_requested)
			if npc.has_signal("upgrades_requested"):
				npc.upgrades_requested.connect(_on_upgrades_requested)
	
	# Connect Board
	var board = get_node_or_null("CollectiblesBoard")
	if board and board.has_signal("board_opened"):
		board.board_opened.connect(_on_board_opened)
	
	refresh_doors()
	AmbientFX.add_to(self, "fireflies", 24)
	AmbientFX.add_to(self, "leaves", 10)
	GrassTufts.add_to(self)
	SpriteLoaderClass.skin_terrain_platforms(get_node_or_null("Terrain"), "terrain_forest")
	var env = get_node_or_null("Environment")
	if env:
		var hs = SpriteLoaderClass.apply_object_sprite(env, "hub_house", [env.get_node_or_null("House1"), env.get_node_or_null("Roof1")], Vector2(140, 180))
		if hs:
			hs.position = Vector2(-150, 250)
			hs.z_index = -10
			# Second house: same sprite, mirrored, replaces the grey placeholder block
			var hs2 := hs.duplicate() as Sprite2D
			hs2.name = "AutoSprite2D_House2"
			hs2.position = Vector2(255, 250)
			hs2.flip_h = true
			env.add_child(hs2)
			for n in ["House2", "Roof2", "Sky"]:
				var r = env.get_node_or_null(n)
				if r:
					r.visible = false
	_add_background()
	_build_playground()
	_add_form_totem()
	(func(): Lighting.apply(self)).call_deferred()

func _physics_process(_delta: float) -> void:
	if player and player.global_position.y > fall_death_y and spawn_point:
		player.respawn_at(spawn_point.global_position)

func refresh_doors() -> void:
	var doors = get_node_or_null("Doors")
	if doors:
		for door in doors.get_children():
			if door.has_method("refresh_state"):
				door.refresh_state()

func _on_dialogue_requested(npc_name: String, line: String) -> void:
	if dialogue_panel and dialogue_title and dialogue_body:
		dialogue_title.text = npc_name
		dialogue_body.text = line
		dialogue_panel.visible = true

func _on_board_opened(summary_text: String) -> void:
	if dialogue_panel and dialogue_title and dialogue_body:
		dialogue_title.text = "Progress Board"
		dialogue_body.text = summary_text
		dialogue_panel.visible = true

func _on_upgrades_requested() -> void:
	if dialogue_panel:
		dialogue_panel.visible = false
	if upgrade_panel and upgrade_panel.has_method("open_panel"):
		upgrade_panel.open_panel()

## Totem next to the spawn: choose the three main animals (quick slots 2-4).
func _add_form_totem() -> void:
	if get_node_or_null("FormTotem"):
		return
	var totem := FormTotem.new()
	totem.name = "FormTotem"
	totem.position = Vector2(-60, 316)
	add_child(totem)
	var panel := LoadoutPanel.new()
	panel.name = "LoadoutPanel"
	add_child(panel)
	totem.loadout_requested.connect(func():
		if dialogue_panel:
			dialogue_panel.visible = false
		panel.open_panel())

## The village has no ParallaxBackground in its scene: build one with the forest layers.
func _add_background() -> void:
	if get_node_or_null("ParallaxBackground"):
		return
	var pb := ParallaxBackground.new()
	pb.name = "ParallaxBackground"
	for spec in [["SkyLayer", Vector2(0, 0)], ["FarLayer", Vector2(0.25, 0.15)], ["MidLayer", Vector2(0.45, 0.25)]]:
		var l := ParallaxLayer.new()
		l.name = spec[0]
		l.motion_scale = spec[1]
		pb.add_child(l)
	add_child(pb)
	move_child(pb, 0)
	SpriteLoaderClass.apply_parallax_backgrounds(pb, "forest")

## Small optional playground above the village: bounce mushroom -> floating ledge ->
## moving platform over the level doors -> far ledge, with sparks along the way.
func _build_playground() -> void:
	if get_node_or_null("Playground"):
		return
	var pg := Node2D.new()
	pg.name = "Playground"
	add_child(pg)
	var mush := BounceMushroom.new()
	mush.position = Vector2(450, 340)
	pg.add_child(mush)
	var ledges := Node2D.new()
	ledges.name = "Ledges"
	pg.add_child(ledges)
	for spec in [["LedgeA", Vector2(460, 210), Vector2(120, 20)], ["LedgeB", Vector2(1045, 210), Vector2(170, 20)]]:
		var b := StaticBody2D.new()
		b.name = spec[0]
		b.position = spec[1]
		b.collision_layer = 2
		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var r := RectangleShape2D.new()
		r.size = spec[2]
		cs.shape = r
		cs.one_way_collision = true
		b.add_child(cs)
		ledges.add_child(b)
	SpriteLoaderClass.skin_terrain_platforms(ledges, "terrain_forest")
	var mp := MovingPlatform.new()
	mp.position = Vector2(600, 206)
	mp.size = Vector2(64, 12)
	mp.travel = Vector2(300, 0)
	mp.period = 5.0
	pg.add_child(mp)
	var spark_spots: Array = []
	for k in 4:
		spark_spots.append(Vector2(430 + k * 20, 180 - (k % 2) * 6))
	for k in 6:
		spark_spots.append(Vector2(620 + k * 50, 170 - sin(k * 0.9) * 10))
	for k in 5:
		spark_spots.append(Vector2(990 + k * 25, 180 - (k % 2) * 6))
	for p in spark_spots:
		var s := Spark.new()
		s.position = p
		pg.add_child(s)
	# Platforming toys (rings for the Human's grapple, a pogo lantern, a dash crystal)
	# leading to extra sparks high above the village
	for spec in [[GrappleRing, Vector2(560, 110)], [GrappleRing, Vector2(700, 90)], [PogoLantern, Vector2(860, 150)], [DashCrystal, Vector2(1000, 110)]]:
		var o: Node2D = spec[0].new()
		o.position = spec[1]
		pg.add_child(o)
	for k in 6:
		var s2 := Spark.new()
		s2.position = Vector2(620 + k * 70, 60 - (k % 2) * 8)
		pg.add_child(s2)

## Elder and Scout lines follow the story progress.
const ELDER_LINES := {
	"": "The Forest is open! Use [1-4] to shift forms and reach the goal.",
	"forest": "Well done! The Coast waits beyond the dunes. The Fish and the Tiger will help you there.",
	"level_2": "The Peak is cold and windy. They say something huge lives at the summit...",
	"level_3": "You beat the Yeti?! The Caves below are dark, but the Mole knows the way.",
	"level_4": "The path to the Sky Ruins is open. The Shadow is waiting for you. Be brave, shifter.",
	"level_5": "You brought the light back. The spirits are free. Thank you, shifter!",
}
const SCOUT_LINES := {
	"": "I spotted 5 shiny crystals hidden across the Forest branches!",
	"forest": "On the Coast, one crystal hides in an underwater cave. Swim deep!",
	"level_2": "On the Peak, thin ice hides a secret. A Bird dive could crack it.",
	"level_3": "In the Caves, dig UP in the dirt maze. And beware the worm: it hates stone slabs!",
	"level_4": "The Sky Ruins float on the wind. Every form will be needed there.",
	"level_5": "Have you found every crystal? The totem says there are 31 of them!",
}

func _update_story_dialogue() -> void:
	var last := ""
	for lid in GameState.LEVEL_ORDER:
		if GameState.is_level_completed(lid):
			last = lid
	var elder = get_node_or_null("NPCs/NPC_Elder")
	if elder and "dialogue_line" in elder:
		elder.dialogue_line = ELDER_LINES.get(last, ELDER_LINES[""])
		if GameState.ng_plus > 0 and last == "":
			elder.dialogue_line = tr("Back again, shifter? The darkness returned, stronger than before. Every beast is tougher now. Show them all your forms!")
	var scout = get_node_or_null("NPCs/NPC_Scout")
	if scout and "dialogue_line" in scout:
		scout.dialogue_line = SCOUT_LINES.get(last, SCOUT_LINES[""])

func _play_ending() -> void:
	while SceneLoader.is_transitioning:
		await get_tree().process_frame
	SceneLoader.change_scene("res://scenes/ui/story_ending.tscn")
