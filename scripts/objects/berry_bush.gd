class_name BerryBush
extends Area2D

## Healing pickup: restores part of the shared health (works the same for every form).
## Bushes grow halfway between checkpoints (see populate()).

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export var heal_fraction: float = 0.35

var _picked := false
var _anim: AnimatedSprite2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(18, 16)
	cs.shape = r
	cs.position = Vector2(0, -7)
	add_child(cs)
	_anim = AnimatedSprite2D.new()
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.position = Vector2(0, -7)
	var tex := SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/berry_bush.png")
	if tex:
		var sf := SpriteFrames.new()
		sf.add_animation("idle")
		sf.set_animation_speed("idle", 2.0)
		sf.add_animation("picked")
		for i in range(3):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * 18, 0, 18, 14)
			sf.add_frame("picked" if i == 2 else "idle", at)
		if sf.has_animation("default"):
			sf.remove_animation("default")
		_anim.sprite_frames = sf
		_anim.play("idle")
	add_child(_anim)
	z_index = -1
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if _picked or not body.is_in_group("player") or not body.has_method("heal_fraction"):
		return
	if "hp_frac" in body and body.hp_frac >= 0.999:
		return # full health: leave it for later
	_picked = true
	GameState.stat_add("berries")
	body.heal_fraction(heal_fraction)
	if _anim.sprite_frames:
		_anim.play("picked")
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_pitch"):
		am.play_sfx_pitch("berry", 1.0)
	_float_text("+♥")
	for i in range(6):
		var dot := ColorRect.new()
		dot.color = Color(1.0, 0.35, 0.45)
		dot.size = Vector2(2, 2)
		dot.position = Vector2(randf_range(-6, 6), -8)
		add_child(dot)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(dot, "position", dot.position + Vector2(randf_range(-14, 14), randf_range(-22, -10)), 0.5)
		tw.tween_property(dot, "modulate:a", 0.0, 0.5)
		tw.chain().tween_callback(dot.queue_free)

func _float_text(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", Color(1.0, 0.45, 0.5))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	l.position = Vector2(-8, -30)
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", -46.0, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(l.queue_free)

## Grow a bush halfway between consecutive checkpoints (checkpoints already heal fully,
## so the bush helps in the middle of a hard stretch).
static func populate(level: Node2D) -> int:
	if GameState.hard_mode:
		return 0
	var cps: Array = []
	for n in level.find_children("*", "Area2D", true, false):
		if n.get_script() and str(n.get_script().resource_path).ends_with("checkpoint.gd"):
			cps.append(n)
	cps.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var space := level.get_world_2d().direct_space_state
	var placed := 0
	for i in range(1, cps.size()):
		var a: Node2D = cps[i - 1]
		var b: Node2D = cps[i]
		var mid_x := (a.global_position.x + b.global_position.x) * 0.5
		var top_y := minf(a.global_position.y, b.global_position.y) - 80.0
		for dx in [0.0, 40.0, -40.0, 80.0, -80.0, 120.0, -120.0, 160.0, -160.0]:
			var from := Vector2(mid_x + dx, top_y)
			var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 260), 2 | 16)
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				continue
			# needs open space above (not inside a tunnel wall) and ground, not water/ice
			var probe := PhysicsPointQueryParameters2D.new()
			probe.position = hit.position + Vector2(0, -12)
			probe.collision_mask = 2 | 16
			if not space.intersect_point(probe).is_empty():
				continue
			# not under water
			var wet := false
			for w in level.find_children("*", "Area2D", true, false):
				if w.get_script() and str(w.get_script().resource_path).ends_with("water_zone.gd") and "zone_size" in w:
					var r := Rect2(w.global_position - w.zone_size * 0.5, w.zone_size)
					if r.has_point(hit.position + Vector2(0, -6)):
						wet = true
						break
			if wet:
				continue
			var bush := BerryBush.new()
			bush.name = "Berry_%d" % i
			level.add_child(bush)
			bush.global_position = hit.position
			placed += 1
			break
	return placed
