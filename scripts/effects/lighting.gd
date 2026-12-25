class_name Lighting
extends RefCounted

## Lighting: colours the world with a CanvasModulate and adds soft 2D lights to the hero,
## checkpoint lanterns, crystals, berries and mushrooms. The sky / parallax and the HUD live on
## their own canvas layers, so they keep their colours. Can be turned off in Settings.

const TINTS := {
	"": Color(0.86, 0.86, 0.96),          # village
	"forest": Color(0.74, 0.76, 0.9),
	"level_2": Color(0.8, 0.82, 0.95),
	"level_3": Color(0.76, 0.79, 0.95),
	"level_4": Color(0.5, 0.48, 0.62),
	"level_5": Color(0.78, 0.72, 0.92),
	"prologue": Color(0.82, 0.74, 0.8),
	"boss_rush": Color(0.74, 0.68, 0.9),
}

static var _tex: Texture2D = null

static func light_texture() -> Texture2D:
	if _tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.55))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_tex = t
	return _tex

static func add_light(parent: Node, color: Color, energy: float, scale: float, offset := Vector2.ZERO) -> PointLight2D:
	var l := PointLight2D.new()
	l.name = "GlowLight"
	l.texture = light_texture()
	l.color = color
	l.energy = energy
	l.texture_scale = scale
	l.position = offset
	l.blend_mode = Light2D.BLEND_MODE_ADD
	parent.add_child(l)
	return l

static func apply(level: Node) -> void:
	if not Settings.lighting:
		return
	var lid: String = str(level.level_id) if "level_id" in level else ""
	if level.get_node_or_null("NightTint") == null:
		var cm := CanvasModulate.new()
		cm.name = "NightTint"
		var bd := level.get_node_or_null("Backdrop") as Backdrop
		cm.color = Backdrop.TINTS[bd.time] if bd else TINTS.get(lid, TINTS[""])
		level.add_child(cm)
	var caves := lid == "level_4"
	var p := level.get_node_or_null("Player")
	if p and p.get_node_or_null("GlowLight") == null:
		var by_day := level.get_node_or_null("Backdrop") != null and (level.get_node("Backdrop") as Backdrop).time != "night"
		if not by_day:
			add_light(p, Color(1.0, 0.92, 0.78), 0.75 if caves else 0.14, 1.8 if caves else 1.3)
	for n in level.find_children("*", "", true, false):
		if not (n is Node2D) or n.get_node_or_null("GlowLight"):
			continue
		var sp := str(n.get_script().resource_path) if n.get_script() else ""
		if sp.ends_with("checkpoint.gd"):
			add_light(n, Color(1.0, 0.8, 0.45), 0.25 if level.get_node_or_null("Backdrop") else 1.0, 0.9, Vector2(0, -16))
		elif sp.ends_with("collectible.gd"):
			add_light(n, Color(0.4, 1.0, 0.9), 0.8, 0.4)
		elif sp.ends_with("berry_bush.gd"):
			add_light(n, Color(1.0, 0.45, 0.55), 0.35, 0.3, Vector2(0, -6))
		elif sp.ends_with("bounce_mushroom.gd"):
			add_light(n, Color(0.4, 0.9, 1.0), 0.45, 0.4, Vector2(0, -8))
		elif sp.ends_with("level_door.gd"):
			add_light(n, Color(0.45, 1.0, 0.7), 0.5, 0.6)
		elif sp.ends_with("goal_flag.gd"):
			add_light(n, Color(1.0, 0.95, 0.6), 0.7, 0.8)
		elif sp.ends_with("form_totem.gd"):
			add_light(n, Color(1.0, 0.85, 0.4), 0.5, 0.5, Vector2(0, -10))
