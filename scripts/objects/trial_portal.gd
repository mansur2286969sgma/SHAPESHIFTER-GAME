class_name TrialPortal
extends Area2D

## Shimmering archway into (or out of) a platforming trial room. Stand in it and press
## interact (E) to travel to the linked portal.

@export var target_path: NodePath
@export var label_text: String = "Trial"
@export var is_exit: bool = false
## trial id (for the "cleared" tick on the entrance)
@export var trial_id: String = ""

var _t := 0.0
var _inside := false
var _cooldown := 0.0
var _label: Label

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(24, 44)
	cs.shape = r
	cs.position = Vector2(0, -22)
	add_child(cs)
	z_index = 1
	body_entered.connect(func(b): if b.is_in_group("player"): _inside = true)
	body_exited.connect(func(b): if b.is_in_group("player"): _inside = false)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 7)
	_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	_label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	_label.add_theme_constant_override("outline_size", 3)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.size = Vector2(160, 24)
	_label.position = Vector2(-80, -72)
	_label.visible = false
	_label.z_index = 20
	add_child(_label)
	if Settings.lighting:
		Lighting.add_light(self, Color(0.7, 0.6, 1.0), 0.6, 1.0, Vector2(0, -22))

func _process(delta: float) -> void:
	_t += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	var done := trial_id != "" and GameState.is_trial_done(trial_id)
	_label.visible = _inside
	if _inside:
		var key := Settings.binding_text("interact", 0)
		var txt := tr(label_text)
		if done and not is_exit:
			txt += "  ✓"
		_label.text = "[%s] %s" % [key, txt]
	queue_redraw()

func _physics_process(_delta: float) -> void:
	if _inside and _cooldown <= 0.0 and Input.is_action_just_pressed("interact"):
		_travel()

func _travel() -> void:
	var target := get_node_or_null(target_path) as Node2D
	var ps = get_tree().get_nodes_in_group("player")
	if target == null or ps.is_empty():
		return
	var p = ps[0]
	if target is TrialPortal:
		target._cooldown = 0.6
	_cooldown = 0.6
	var pb = load("res://scripts/effects/particle_burst.gd")
	if get_parent():
		pb.spawn_at(get_parent(), p.global_position, 14, Color(0.7, 0.6, 1.0), Color.WHITE, 40.0, 140.0, 0.5, 2, 0.0)
	p.velocity = Vector2.ZERO
	if p.has_method("refill_air_actions"):
		p.refill_air_actions()
	var foot: float = p.current_form.collider_size.y * 0.5 if p.current_form else 24.0
	p.global_position = target.global_position + Vector2(0, -foot - 1.0)
	if "last_safe_ground_pos" in p:
		p.last_safe_ground_pos = p.global_position
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_pitch"):
		am.play_sfx_pitch("transform_short", 0.8, 0.0)

func _draw() -> void:
	var glow := Color(0.65, 0.55, 1.0, 0.35 + 0.15 * sin(_t * 3.0))
	var stone := Color(0.35, 0.33, 0.42)
	# arch
	draw_rect(Rect2(-14, -46, 4, 46), stone)
	draw_rect(Rect2(10, -46, 4, 46), stone)
	draw_rect(Rect2(-14, -50, 28, 5), stone.lightened(0.15))
	draw_rect(Rect2(-10, -45, 20, 45), glow)
	for i in 4:
		var y := -fposmod(_t * 18.0 + i * 11.0, 44.0)
		draw_rect(Rect2(-6 + (i % 2) * 8, y, 2, 2), Color(1, 1, 1, 0.6))
	if trial_id != "" and GameState.is_trial_done(trial_id) and not is_exit:
		draw_rect(Rect2(-3, -58, 6, 6), Color(1.0, 0.85, 0.35))
