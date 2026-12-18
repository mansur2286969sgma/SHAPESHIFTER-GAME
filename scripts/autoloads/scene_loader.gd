extends CanvasLayer

## Autoload singleton for changing scenes with a simple fade transition.

@export var fade_duration: float = 0.22

var is_transitioning: bool = false
var fade_rect: ColorRect

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_rect)

func change_scene(scene_path: String) -> void:
	if is_transitioning:
		return
	if not ResourceLoader.exists(scene_path):
		printerr("[SceneLoader] Scene does not exist: ", scene_path)
		return
	
	is_transitioning = true
	get_tree().paused = false
	Engine.time_scale = 1.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	
	var tween = create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, fade_duration)
	await tween.finished
	
	var err = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		printerr("[SceneLoader] Failed to load scene: ", scene_path)
	
	var tween_in = create_tween()
	tween_in.tween_property(fade_rect, "color:a", 0.0, fade_duration)
	await tween_in.finished
	
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_transitioning = false
