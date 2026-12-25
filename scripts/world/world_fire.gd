class_name WorldFire
extends Interactable

## A camp fire: passing by lights it (the hero comes back here after a fall), [E] sleeps till morning.

signal reached(index: int)
signal rest(index: int)
var index := 0
var _near := false

static func make(i: int, pos: Vector2) -> WorldFire:
	var f := WorldFire.new()
	f.index = i
	f.position = pos
	return f

func _ready() -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(56, 52)
	cs.shape = r
	cs.position.y = -20
	add_child(cs)
	add_child(CampProps.picture("campfire", Vector2(0, -7), -2))
	var f := FireFX.make(18.0, 22.0, true)
	f.position = Vector2(0, -6)
	f.z_index = -1
	add_child(f)
	prompt_label = GamePopup.label("", 8, Color(1.0, 0.95, 0.6))
	prompt_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt_label.add_theme_constant_override("outline_size", 3)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.position = Vector2(-80, -62)
	prompt_label.size = Vector2(160, 12)
	add_child(prompt_label)
	super._ready()
	body_entered.connect(func(b): if b is Player: reached.emit(index))

func get_prompt_text() -> String:
	return Settings.format_keys(tr("[E] sleep till morning"))

func interact(_by: Node2D) -> void:
	if not PlayerInput.locked:
		rest.emit(index)
