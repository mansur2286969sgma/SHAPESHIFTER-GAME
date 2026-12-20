extends CanvasLayer

## Autoload singleton for changing scenes with a simple fade transition.

@export var fade_duration: float = 0.25

var is_transitioning: bool = false
var fade_rect: ColorRect
var title_label: Label
var sub_label: Label

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_rect)
	
	# Level title card shown while the screen is black
	title_label = Label.new()
	title_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 20)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	title_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title_label.add_theme_constant_override("outline_size", 4)
	title_label.modulate.a = 0.0
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_label)
	sub_label = Label.new()
	sub_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	sub_label.offset_top = 34
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_label.add_theme_font_size_override("font_size", 8)
	sub_label.add_theme_color_override("font_color", Color(0.75, 0.78, 0.88))
	sub_label.modulate.a = 0.0
	sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sub_label)

## Title card text for a scene path (levels only)
func _title_for(scene_path: String) -> Array:
	for lid in GameState.LEVEL_SCENES:
		if GameState.LEVEL_SCENES[lid] == scene_path:
			var stars: int = GameState.get_best_stars(lid)
			var sub := ""
			if stars > 0:
				sub = "★".repeat(stars) + "☆".repeat(3 - stars)
			if GameState.ng_plus > 0:
				sub = (GameState.ng_label() + "   " + sub).strip_edges()
			return [tr(GameState.LEVEL_NAMES.get(lid, "")), sub]
	return ["", ""]

func change_scene(scene_path: String) -> void:
	if is_transitioning:
		return
	if not ResourceLoader.exists(scene_path):
		printerr("[SceneLoader] Scene does not exist: ", scene_path)
		return
	
	is_transitioning = true
	get_tree().paused = false
	Engine.time_scale = 1.0
	PlayerInput.locked = false
	var card := _title_for(scene_path)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	
	var tween = create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, fade_duration)
	await tween.finished
	
	var err = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		printerr("[SceneLoader] Failed to load scene: ", scene_path)
	
	if card[0] != "":
		title_label.text = card[0]
		sub_label.text = card[1]
		var tw_t = create_tween().set_parallel(true)
		tw_t.tween_property(title_label, "modulate:a", 1.0, 0.2)
		tw_t.tween_property(sub_label, "modulate:a", 1.0, 0.2)
		await tw_t.finished
		await get_tree().create_timer(0.7, true, false, true).timeout
		var tw_o = create_tween().set_parallel(true)
		tw_o.tween_property(title_label, "modulate:a", 0.0, 0.25)
		tw_o.tween_property(sub_label, "modulate:a", 0.0, 0.25)
	
	var tween_in = create_tween()
	tween_in.tween_property(fade_rect, "color:a", 0.0, fade_duration)
	await tween_in.finished
	
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_transitioning = false
