class_name FormTotem
extends "res://scripts/objects/interactable.gd"

## Village totem: press [E] to choose the three main animals for quick slots 2-4.

signal loadout_requested()

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

func _init() -> void:
	prompt_text = "[E] Main animals"
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(48, 60)
	cs.shape = r
	add_child(cs)

	var pl := Label.new()
	pl.name = "PromptLabel"
	pl.visible = false
	pl.offset_left = -70.0
	pl.offset_right = 70.0
	pl.offset_top = -50.0
	pl.offset_bottom = -32.0
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.add_theme_color_override("font_color", Color(1, 0.95, 0.5))
	pl.add_theme_font_size_override("font_size", 8)
	add_child(pl)

func _ready() -> void:
	super._ready()
	var tex := SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/form_totem.png")
	if tex:
		var sf := SpriteFrames.new()
		sf.add_animation("glow")
		sf.set_animation_loop("glow", true)
		sf.set_animation_speed("glow", 4.0)
		for i in range(4):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * 24, 0, 24, 44)
			sf.add_frame("glow", at)
		if sf.has_animation("default"):
			sf.remove_animation("default")
		var spr := AnimatedSprite2D.new()
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.sprite_frames = sf
		spr.position = Vector2(0, 2)
		spr.z_index = -2
		add_child(spr)
		spr.play("glow")
	else:
		var rect := ColorRect.new()
		rect.color = Color(0.48, 0.3, 0.19)
		rect.offset_left = -6
		rect.offset_right = 6
		rect.offset_top = -28
		rect.offset_bottom = 16
		add_child(rect)

func interact(player: Node2D) -> void:
	super.interact(player)
	loadout_requested.emit()
