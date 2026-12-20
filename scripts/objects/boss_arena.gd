class_name BossArena
extends Area2D

## Walk in -> an ice wall seals the way back, boss music starts and the Yeti wakes up.
## The goal flag stays hidden until the Yeti is defeated. If the player faints, the fight resets.

@export var boss_path: NodePath
@export var goal_path: NodePath
@export var trigger_size: Vector2 = Vector2(40, 200)
@export var gate_x: float = 4920.0
@export var gate_top: float = -260.0
@export var gate_bottom: float = -80.0
@export var boss_title: String = "YETI"
@export var gate_color: Color = Color(0.7, 0.88, 1.0, 0.75)
@export var boss_subtitle: String = "Guardian of the Summit"

var _boss: Node = null
var _goal: Node = null
var _gate: StaticBody2D = null
var _active := false
var _won := false

func _ready() -> void:
	add_to_group("boss_arena")
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = trigger_size
	cs.shape = r
	add_child(cs)
	_boss = get_node_or_null(boss_path)
	_goal = get_node_or_null(goal_path)
	if _goal:
		_goal.visible = false
		_goal.set_deferred("monitoring", false)
	if _boss and _boss.has_signal("defeated_boss"):
		_boss.defeated_boss.connect(_on_boss_defeated)
	if _boss and _boss.has_signal("health_changed"):
		_boss.health_changed.connect(func(hp, mx): get_tree().call_group("hud", "update_boss_bar", hp, mx))
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if _active or _won or not body.is_in_group("player"):
		return
	_active = true
	_close_gate()
	get_tree().call_group("hud", "show_boss_bar", tr(boss_title), _boss.max_health if _boss else 12)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_boss_music"):
		am.set_boss_music(true)
	BossArena.play_intro(self, body, _boss, boss_title, boss_subtitle)

## Cinematic: freeze the hero, pan the camera to the boss, show its title, then fight.
static func play_intro(host: Node, player: Node, boss: Node, title: String, subtitle: String) -> void:
	host.get_tree().call_group("hud", "show_boss_intro", host.tr(title), host.tr(subtitle))
	if player and player.has_method("focus_camera_on") and boss is Node2D:
		player.focus_camera_on((boss as Node2D).global_position + Vector2(0, -20), 1.6)
	PlayerInput.locked = true
	Settings.rumble(0.3, 0.5, 0.4)
	host.get_tree().create_timer(1.7, true, false, true).timeout.connect(func():
		PlayerInput.locked = false
		if is_instance_valid(boss) and boss.has_method("activate"):
			boss.activate())

func _close_gate() -> void:
	if _gate:
		return
	_gate = StaticBody2D.new()
	_gate.collision_layer = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(20, gate_bottom - gate_top)
	cs.shape = r
	_gate.add_child(cs)
	var vis := ColorRect.new()
	vis.color = gate_color
	vis.size = r.size
	vis.position = -r.size / 2.0
	_gate.add_child(vis)
	get_parent().add_child.call_deferred(_gate)
	_gate.global_position = Vector2(gate_x, (gate_top + gate_bottom) * 0.5)
	vis.scale = Vector2(1, 0.0)
	vis.pivot_offset = Vector2(0, r.size.y)
	vis.create_tween().tween_property(vis, "scale:y", 1.0, 0.35)

func _open_gate() -> void:
	if _gate:
		_gate.queue_free()
		_gate = null

## Called by the level when the player respawns at a checkpoint
func reset_fight() -> void:
	if _won or not _active:
		return
	_active = false
	_open_gate()
	get_tree().call_group("hud", "hide_boss_bar")
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_boss_music"):
		am.set_boss_music(false)
	if _boss and is_instance_valid(_boss) and _boss.has_method("reset_fight"):
		_boss.reset_fight()

func _on_boss_defeated() -> void:
	_won = true
	_active = false
	_open_gate()
	get_tree().call_group("hud", "hide_boss_bar")
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_boss_music"):
		am.set_boss_music(false)
	if _goal:
		_goal.visible = true
		_goal.set_deferred("monitoring", true)
		_goal.modulate.a = 0.0
		_goal.create_tween().tween_property(_goal, "modulate:a", 1.0, 0.8)
