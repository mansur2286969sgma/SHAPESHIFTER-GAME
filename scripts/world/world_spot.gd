class_name WorldSpot
extends Interactable

## A place with an [E] prompt that calls something. "when" says if it is awake now.

var text := ""
var act := Callable()
var when := Callable()

static func make(pos: Vector2, prompt: String, action: Callable, awake := Callable(), width := 50.0) -> WorldSpot:
	var s := WorldSpot.new()
	s.position = pos
	s.text = prompt
	s.act = action
	s.when = awake
	s.set_meta("w", width)
	return s

func _ready() -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(get_meta("w"), 60)
	cs.shape = r
	cs.position.y = -26
	add_child(cs)
	z_index = 8
	prompt_label = GamePopup.label("", 8, Color(1.0, 0.95, 0.6))
	prompt_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt_label.add_theme_constant_override("outline_size", 3)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.position = Vector2(-90, -66)
	prompt_label.size = Vector2(180, 12)
	add_child(prompt_label)
	super._ready()

func awake() -> bool:
	return not when.is_valid() or when.call()

func get_prompt_text() -> String:
	return Settings.format_keys(tr(text)) if awake() else ""

func _process(_delta: float) -> void:
	if prompt_label.visible:
		prompt_label.text = get_prompt_text()

func interact(_by: Node2D) -> void:
	if awake() and not PlayerInput.locked:
		act.call()
