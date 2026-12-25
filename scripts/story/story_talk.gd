class_name StoryTalk
extends Interactable

## Someone who has something to say: [E] near them. "lines" are said in turn, one talk a time;
## the last one repeats. Instead of lines a scene can give its own "action".

var level: StoryLevel
var who: AnimatedSprite2D
var talks: Array = []
var action := Callable()
var enabled := true
## Another prompt than "talk"
var word := ""
var _n := 0
## Asked first: true = something special was said, no usual lines now
var special := Callable()

static func make(lv: StoryLevel, person: AnimatedSprite2D, what: Array, act := Callable()) -> StoryTalk:
	var t := StoryTalk.new()
	t.level = lv
	t.who = person
	t.talks = what
	t.action = act
	return t

func _ready() -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(46, 48)
	cs.shape = r
	add_child(cs)
	z_index = 8
	prompt_label = GamePopup.label("", 8, Color(1.0, 0.95, 0.6))
	prompt_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt_label.add_theme_constant_override("outline_size", 3)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.position = Vector2(-70, -42)
	prompt_label.size = Vector2(140, 12)
	add_child(prompt_label)
	super._ready()

func get_prompt_text() -> String:
	if word != "" and enabled:
		return Settings.format_keys(tr(word))
	return Settings.format_keys(tr("[E] train" if action.is_valid() and not level is WorldLevel else "[E] talk")) if enabled else ""

func _process(_delta: float) -> void:
	position = who.position + Vector2(0, 2)
	if not enabled:
		prompt_label.visible = false

func interact(by: Node2D) -> void:
	if not enabled or PlayerInput.locked:
		return
	by.velocity.x = 0.0
	if action.is_valid():
		action.call()
		return
	if special.is_valid() and await special.call():
		return
	var side := signf(by.global_position.x - who.global_position.x)
	var had := who.flip_h
	if who.animation != &"sit":
		who.flip_h = side < 0.0
	if by.facing_direction == side:
		by.facing_direction = -side
		by.update_facing_visuals()
	var was := who.animation
	if who.sprite_frames.has_animation("talk") and was != &"sit":
		who.play("talk")
	var lines: Array = talks[mini(_n, talks.size() - 1)]
	_n += 1
	await DialogueBox.say(level, lines)
	if is_instance_valid(who):
		who.play(was)
		who.flip_h = had
