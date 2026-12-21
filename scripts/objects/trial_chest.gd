class_name TrialChest
extends Area2D

## Reward at the end of a platforming trial. Touch it to open: gives tokens once
## (remembered in the save, reset in New Game+).

@export var trial_id: String = "trial"
@export var tokens: int = 2
@export var title: String = "Trial cleared!"

var _open := false
var _t := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(80, 150)
	cs.shape = r
	cs.position = Vector2(0, -75)
	add_child(cs)
	z_index = 3
	add_to_group("trial_chests")
	_open = GameState.is_trial_done(trial_id)
	body_entered.connect(_on_body)
	if Settings.lighting and not _open:
		Lighting.add_light(self, Color(1.0, 0.85, 0.4), 0.5, 0.9)

func _on_body(b: Node) -> void:
	if _open or not b.is_in_group("player"):
		return
	_open = true
	GameState.complete_trial(trial_id, tokens)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("collect")
	var pb = load("res://scripts/effects/particle_burst.gd")
	if get_parent():
		pb.spawn_at(get_parent(), global_position + Vector2(0, -10), 22, Color(1.0, 0.85, 0.35), Color.WHITE, 60.0, 180.0, 0.7, 3, 120.0)
	if b.has_method("_show_feedback"):
		b._show_feedback(tr(title) + "  " + tr("+%d tokens") % tokens, Color(1.0, 0.85, 0.35))

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var wood := Color(0.55, 0.36, 0.2)
	var dark := Color(0.32, 0.2, 0.12)
	var gold := Color(1.0, 0.8, 0.3)
	draw_rect(Rect2(-11, -12, 22, 12), wood)
	draw_rect(Rect2(-11, -12, 22, 2), dark)
	draw_rect(Rect2(-2, -9, 4, 4), gold)
	if _open:
		draw_rect(Rect2(-11, -20, 22, 4), wood.darkened(0.2))
	else:
		draw_rect(Rect2(-11, -17, 22, 6), wood.lightened(0.1))
		draw_rect(Rect2(-11, -17, 22, 1), dark)
		var a := 0.4 + 0.4 * sin(_t * 4.0)
		draw_rect(Rect2(-1, -24 - sin(_t * 3.0) * 2.0, 2, 3), Color(1, 0.9, 0.5, a))
