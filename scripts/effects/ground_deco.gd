class_name GroundDeco
extends Node2D

## Ferns, flowers and mushrooms growing along the open ground of a level. Always the same
## for the same place. TerrainArt calls it with the tops it has just drawn.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const CELL := 24            # pictures in plants.png are 24x20, feet at the bottom
const KINDS := 8            # 0-2 ferns, 3-5 flowers, 6 mushrooms, 7 tuft

static func grow(level: Node, solids: Array, time: String) -> void:
	var tex := SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/plants_%s.png" % time)
	if tex == null:
		return
	var root := GroundDeco.new()
	root.name = "GroundDeco"
	root.z_index = -4
	level.add_child(root)
	for s in solids:
		var r: Rect2 = s
		if r.size.x < 50.0:
			continue
		var x := r.position.x + 14.0
		while x < r.end.x - 14.0:
			var h := absf(fmod(sin(x * 12.9898 + r.position.y * 78.233) * 43758.5453, 1.0))
			if h < 0.62 and _open(Vector2(x, r.position.y), solids):
				var kind := int(h / 0.62 * 24.0)
				kind = kind % 3 if kind < 11 else (3 + kind % 3 if kind < 19 else (7 if kind < 22 else 6))
				var sp := Sprite2D.new()
				sp.texture = tex
				sp.region_enabled = true
				sp.region_rect = Rect2(kind * CELL, 0, CELL, 20)
				sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				sp.position = Vector2(roundf(x), roundf(r.position.y) - 8.0)
				sp.flip_h = int(x) % 2 == 0
				root.add_child(sp)
			x += 17.0 + h * 34.0

static func _open(p: Vector2, solids: Array) -> bool:
	for s in solids:
		if (s as Rect2).grow_individual(10, 0, 10, 0).has_point(p - Vector2(0, 8)):
			return false
	return true
