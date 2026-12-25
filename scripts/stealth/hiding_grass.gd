class_name HidingGrass
extends Node2D

## Tall grass in front of the hero. Inside it guards do not see him, unless he strikes,
## dashes or is a bear.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
var width := 64.0
var _sway: Array = []

## x: middle, ground: height of the ground, n: tufts side by side
static func make(x: float, ground: float, n: int, time: String) -> HidingGrass:
	var g := HidingGrass.new()
	g.position = Vector2(x, ground)
	g.width = 46.0 * n + 18.0
	for i in n:
		var s := Sprite2D.new()
		s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/tall_grass_%s_%d.png" % [time, i % 2])
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = Vector2((i - (n - 1) * 0.5) * 46.0, -15.0)
		s.flip_h = i % 3 == 1
		g.add_child(s)
		g._sway.append(s)
	g.z_index = 5
	g.add_to_group("hiding_grass")
	return g

static func in_grass(p: Player) -> bool:
	if p == null or not p.is_inside_tree():
		return false
	for g in p.get_tree().get_nodes_in_group("hiding_grass"):
		if absf(p.global_position.x - g.global_position.x) < g.width * 0.5 - 6.0 and p.global_position.y > g.global_position.y - 42.0 and p.global_position.y < g.global_position.y + 6.0:
			return true
	return false

static func hides(p: Player) -> bool:
	return in_grass(p) and p.current_form != null and p.current_form.form_id != "bear" and p._anim_attack_timer <= 0.0 and not p.is_dashing

func _process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	var t := Time.get_ticks_msec() * 0.001
	for s in _sway:
		var push := 0.0
		if p and absf(p.global_position.x - s.global_position.x) < 26.0 and absf(p.velocity.x) > 20.0:
			push = signf(p.velocity.x) * 0.12
		s.skew = lerpf(s.skew, 0.05 * sin(t * 1.6 + s.global_position.x * 0.05) + push, 0.12)
