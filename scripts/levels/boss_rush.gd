class_name BossRush
extends Node2D

## Boss Rush (unlocked after the Sky Ruins): Thornback, the Yeti, the Great Burrower, then the Shadow, back to back on one
## arena, against the clock. Fainting restarts the whole rush. Best time is saved.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const PlayerScene = preload("res://scenes/player/player.tscn")
const HudScene = preload("res://scenes/ui/hud.tscn")
const YetiScene = preload("res://scenes/objects/yeti_boss.tscn")
const ShadowScene = preload("res://scenes/objects/shadow_boss.tscn")
const BurrowerScene = preload("res://scenes/objects/burrower_boss.tscn")
const BoarScene = preload("res://scenes/objects/boar_boss.tscn")

## [scene, title, subtitle]
const STAGES := [
	[BoarScene, "THORNBACK", "Old Boar of the Woods"],
	[YetiScene, "YETI", "Guardian of the Summit"],
	[BurrowerScene, "GREAT BURROWER", "Terror of the Deep"],
	[ShadowScene, "SHADOW", "The Stolen Light"],
]

@export var level_id: String = "boss_rush"

const ARENA_L := 0.0
const ARENA_R := 900.0
const FLOOR_Y := 300.0

var elapsed_time: float = 0.0
var is_completed: bool = false
var player: CharacterBody2D
var hud: CanvasLayer
var _boss: Node = null
var _stage: int = 0
var _running: bool = false
var _start := Vector2(120, FLOOR_Y - 24)

func _ready() -> void:
	GameState.current_level_id = level_id
	GameState.level_deaths = 0
	_build_world()
	player = PlayerScene.instantiate()
	player.position = _start
	add_child(player)
	hud = HudScene.instantiate()
	add_child(hud)
	if player.has_method("set_camera_limits"):
		player.set_camera_limits(int(ARENA_L) - 60, -200, int(ARENA_R) + 60, int(FLOOR_Y) + 60)
	if hud.has_method("setup_player"):
		hud.setup_player(player)
	player.player_died.connect(_restart)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_music_state"):
		am.set_music_state("exploration", "sky")
	Lighting.apply(self)
	_banner(tr("BOSS RUSH"), tr("Four bosses in a row. Fainting starts over."))
	get_tree().create_timer(2.0).timeout.connect(_begin)

func _build_world() -> void:
	# Background (same art as the Sky Ruins)
	var pb := ParallaxBackground.new()
	pb.name = "ParallaxBackground"
	add_child(pb)
	for i in 3:
		var pl := ParallaxLayer.new()
		pl.motion_scale = [Vector2.ZERO, Vector2(0.2, 0.12), Vector2(0.4, 0.22)][i]
		pb.add_child(pl)
	SpriteLoaderClass.apply_parallax_backgrounds(pb, "sky")
	var terrain := Node2D.new()
	terrain.name = "Terrain"
	add_child(terrain)
	for spec in [["Floor", Vector2(ARENA_L - 60, FLOOR_Y), Vector2(ARENA_R + 60, FLOOR_Y + 80)],
			["WallL", Vector2(ARENA_L - 60, -400), Vector2(ARENA_L, FLOOR_Y)],
			["WallR", Vector2(ARENA_R, -400), Vector2(ARENA_R + 60, FLOOR_Y)],
			["Ceiling", Vector2(ARENA_L - 60, -440), Vector2(ARENA_R + 60, -400)],
			["LedgeL", Vector2(140, 200), Vector2(240, 214)],
			["LedgeR", Vector2(660, 200), Vector2(760, 214)]]:
		var a: Vector2 = spec[1]
		var b: Vector2 = spec[2]
		var body := StaticBody2D.new()
		body.name = spec[0]
		body.collision_layer = 2
		body.collision_mask = 5
		body.position = (a + b) * 0.5
		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var r := RectangleShape2D.new()
		r.size = b - a
		cs.shape = r
		if str(spec[0]).begins_with("Ledge"):
			cs.one_way_collision = true
		body.add_child(cs)
		var vis := ColorRect.new()
		vis.color = Color(0.47, 0.44, 0.59)
		vis.position = -(b - a) * 0.5
		vis.size = b - a
		body.add_child(vis)
		terrain.add_child(body)
	TerrainArt.build(self, "sky", 2000.0, false)
	TerrainArt.skin_ledges(self, terrain, "sky")
	# a couple of stones for Human throws, and fireflies
	var item_scene := load("res://scenes/objects/pickup_item.tscn") as PackedScene
	if item_scene:
		for x in [300.0, 600.0]:
			var it = item_scene.instantiate()
			it.item_type = "stone"
			it.item_name = "Stone"
			it.item_color = Color(0.55, 0.55, 0.62)
			it.item_size = Vector2(10, 8)
			it.position = Vector2(x, FLOOR_Y - 8)
			add_child(it)
	AmbientFX.add_to(self, "fireflies", 30)

func _begin() -> void:
	if is_completed:
		return
	_running = true
	_stage = 0
	_spawn_stage()
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_boss_music"):
		am.set_boss_music(true)

func _spawn_stage() -> void:
	if _boss and is_instance_valid(_boss):
		_boss.queue_free()
	var spec: Array = STAGES[_stage]
	_boss = (spec[0] as PackedScene).instantiate()
	_boss.arena_left = ARENA_L
	_boss.arena_right = ARENA_R
	_boss.position = Vector2(ARENA_R - 160, FLOOR_Y - 40)
	if _boss is BoarBoss:
		_boss.position.y = FLOOR_Y - 20
	if _boss is BurrowerBoss:
		_boss.floor_y = FLOOR_Y
		_boss.ceiling_y = FLOOR_Y - 280.0
		_boss.slabs = PackedFloat32Array([280.0, 620.0])
	add_child(_boss)
	_boss.defeated_boss.connect(_on_boss_defeated)
	_boss.health_changed.connect(func(hp, mx): get_tree().call_group("hud", "update_boss_bar", hp, mx))
	get_tree().call_group("hud", "show_boss_bar", tr(spec[1]), _boss.max_health)
	BossArena.play_intro.call_deferred(self, player, _boss, spec[1], spec[2])

func _on_boss_defeated() -> void:
	get_tree().call_group("hud", "hide_boss_bar")
	_stage += 1
	if _stage >= STAGES.size():
		_finish()
		return
	_banner(tr("Round %d") % (_stage + 1), tr(["", "The Yeti", "The Great Burrower", "The Shadow"][_stage]))
	if player.has_method("heal_fraction"):
		player.heal_fraction(0.5)
	get_tree().create_timer(2.5).timeout.connect(func():
		if not is_completed and _running and _stage < STAGES.size():
			_spawn_stage())

func _finish() -> void:
	_running = false
	is_completed = true
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_boss_music"):
		am.set_boss_music(false)
	var best := float(GameState.best_times.get(level_id, 0.0))
	if best <= 0.0 or elapsed_time < best:
		GameState.best_times[level_id] = elapsed_time
	GameState.unlock_achievement("boss_rush")
	GameState.save_progress()
	if hud and hud.has_method("show_level_complete"):
		hud.show_level_complete(elapsed_time, 0, 0)

func _restart() -> void:
	GameState.level_deaths += 1
	GameState.stat_add("falls")
	get_tree().call_group("hud", "flash_death")
	get_tree().call_group("hud", "hide_boss_bar")
	for g in ["yeti_projectiles", "boss_projectiles"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	if _boss and is_instance_valid(_boss):
		_boss.queue_free()
	_boss = null
	_running = false
	elapsed_time = 0.0
	player.respawn_at(_start)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_boss_music"):
		am.set_boss_music(false)
	_banner(tr("Try again!"), "")
	get_tree().create_timer(2.0).timeout.connect(_begin)

func _physics_process(delta: float) -> void:
	if _running and not is_completed:
		elapsed_time += delta
	if player and player.global_position.y > FLOOR_Y + 300:
		player.respawn_at(_start)

func _banner(title: String, sub: String) -> void:
	var cl := CanvasLayer.new()
	cl.layer = 15
	add_child(cl)
	var l := Label.new()
	l.text = title + ("\n" + sub if sub != "" else "")
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	l.offset_top = 40
	l.offset_left = -200
	l.offset_right = 200
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	cl.add_child(l)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(cl.queue_free)
