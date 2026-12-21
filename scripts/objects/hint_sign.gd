class_name HintSign
extends Area2D

## Sign that shows a small hint bubble when the player walks up to it.
## "always_visible" signs (tutorial hints) show a small "!" marker until read, so they are easy to spot
## without filling the screen with text.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export_multiline var hint_text: String = "Hint text here"
@export var always_visible: bool = false

@onready var label: Label = $Label

var _marker: Label = null
var _tween: Tween = null

func _ready() -> void:
	if label:
		# show the keys the player actually has bound ([J] -> [LMB] etc.)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.text = Settings.format_keys(tr(hint_text))
		label.visible = false
		label.modulate.a = 0.0
		_style_label(label)
	SpriteLoaderClass.apply_object_sprite(self, "hint_sign", [get_node_or_null("Post"), get_node_or_null("Board")], Vector2(32, 36))
	if always_visible:
		_marker = Label.new()
		_marker.text = "!"
		_marker.z_index = 10
		_marker.add_theme_font_size_override("font_size", 10)
		_marker.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		_marker.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.08))
		_marker.add_theme_constant_override("outline_size", 3)
		_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_marker.position = Vector2(-10, -50)
		_marker.size = Vector2(20, 14)
		add_child(_marker)
		var bob = create_tween().set_loops()
		bob.tween_property(_marker, "position:y", -54.0, 0.5).set_trans(Tween.TRANS_SINE)
		bob.tween_property(_marker, "position:y", -50.0, 0.5).set_trans(Tween.TRANS_SINE)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

static func _style_label(l: Label) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.1, 0.82)
	sb.border_color = Color(0.95, 0.85, 0.55, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	l.add_theme_stylebox_override("normal", sb)
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	l.add_theme_constant_override("outline_size", 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Grow upward from just above the sign
	l.size = Vector2(150, 0)
	l.position = Vector2(-75, -48)
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN

func _show(v: bool) -> void:
	if not label:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	if v:
		label.visible = true
		label.reset_size()
		label.size.x = 150
		label.position.y = -40.0 - label.size.y
		_tween.tween_property(label, "modulate:a", 1.0, 0.15)
		if _marker:
			_marker.visible = false
	else:
		_tween.tween_property(label, "modulate:a", 0.0, 0.2)
		_tween.tween_callback(func(): label.visible = false)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_show(true)

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_show(false)
