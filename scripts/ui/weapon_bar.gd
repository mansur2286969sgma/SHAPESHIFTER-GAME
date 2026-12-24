class_name WeaponBar
extends Control

## Weapon slots 1-3 under the animals: icon, key and how much the weapon will still last.

const CELL := 21.0
var player: Player

func bind_player(p: Player) -> void:
	player = p
	p.weapons.changed.connect(queue_redraw)
	GameState.weapons_changed.connect(queue_redraw)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in 3:
		var w: Dictionary = GameState.weapon_slots[i]
		var r := Rect2(i * (CELL + 3.0), 0, CELL, CELL)
		var on := player != null and player.weapons.active == i
		draw_rect(r, Color(0.07, 0.08, 0.13, 0.82 if not w.is_empty() else 0.45))
		draw_rect(r, Color(1.0, 0.84, 0.35) if on else Color(0.35, 0.38, 0.46, 1.0 if not w.is_empty() else 0.5), false, 1.0)
		if not w.is_empty():
			var tex := WeaponRegistry.icon(w["id"])
			if tex:
				draw_texture_rect(tex, r.grow(-1.0), false, Color.WHITE if on else Color(0.85, 0.85, 0.9))
			var k := clampf(float(w["left"]) / float(w["max"]), 0.0, 1.0)
			draw_rect(Rect2(r.position + Vector2(2, CELL - 4), Vector2(CELL - 4, 2)), Color(0, 0, 0, 0.7))
			draw_rect(Rect2(r.position + Vector2(2, CELL - 4), Vector2(maxf(1.0, (CELL - 4) * k), 2)), Color(1.0, 0.35, 0.25) if k <= 0.26 else Color(0.5, 0.9, 0.5))
		var key := Settings.binding_text("weapon_%d" % (i + 1))
		draw_string_outline(font, r.position + Vector2(2, 7), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, 2, Color.BLACK)
		draw_string(font, r.position + Vector2(2, 7), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(0.9, 0.9, 0.95))
