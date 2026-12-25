class_name MenuParade
extends Node2D

## Title-screen parade: the forms run (and the bird flies, the squirrel glides) along the
## bottom of the main menu, looping forever.

const FormRegistryClass = preload("res://scripts/forms/form_registry.gd")
const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

var _walkers: Array = []
var _ground_y := 262.0
var _width := 480.0

func _ready() -> void:
	var forms: Dictionary = FormRegistryClass.create_all_forms()
	var order: Array = FormRegistryClass.FORM_ORDER
	var x := -40.0
	for fid in order:
		var f = forms[fid]
		var anim := "run"
		if fid == "bird":
			anim = "fly"
		elif fid == "squirrel":
			anim = "glide"
		elif fid == "fish":
			anim = "flop"
		var sf := SpriteLoaderClass.build_sprite_frames("res://assets/sprites/%s" % fid, f.frame_size, {
			anim: {"frames": 8, "fps": 10.0, "loop": true}})
		if sf == null or not sf.has_animation(anim):
			continue
		var s := AnimatedSprite2D.new()
		s.sprite_frames = sf
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.play(anim)
		s.frame = randi() % maxi(1, sf.get_frame_count(anim))
		add_child(s)
		var y: float = _ground_y - f.frame_size.y * 0.5
		if fid == "bird":
			y -= 26.0
		elif fid == "squirrel":
			y -= 14.0
		s.position = Vector2(x, y)
		_walkers.append({"node": s, "base_y": y, "speed": 34.0 + randf() * 4.0, "fid": fid})
		x -= maxf(46.0, f.collider_size.x + 22.0)

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for w in _walkers:
		var s: AnimatedSprite2D = w["node"]
		s.position.x += float(w["speed"]) * delta
		if s.position.x > _width + 40.0:
			s.position.x -= _width + 46.0 * _walkers.size()
		if w["fid"] == "bird":
			s.position.y = float(w["base_y"]) + sin(t * 3.0 + s.position.x * 0.02) * 5.0
		elif w["fid"] == "squirrel":
			s.position.y = float(w["base_y"]) + sin(t * 1.5) * 3.0
