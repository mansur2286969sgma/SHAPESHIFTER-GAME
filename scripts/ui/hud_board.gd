class_name HudBoard
extends Control

## Wooden board in the corner: hearts and stamina on a plank, weapon slots 1-3 and
## animals 4-6 hanging under it. Everything is drawn in one place on the pixel grid.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const PITCH := 25.0
const ROW_Y := 34.0

var player: Player
var hp := 5
var max_hp := 5
var stamina := 100.0
var max_stamina := 100.0
var _pop := PackedFloat32Array()   # a heart that was just lost shrinks away
var _halves := 10
var _flash := 0.0                  # stamina blinks when there is not enough
var _icons: Dictionary = {}
var _was_beast := false

func bind_player(p: Player) -> void:
	player = p
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = Vector2(5, 5)
	p.weapons.changed.connect(queue_redraw)
	GameState.weapons_changed.connect(queue_redraw)
	GameState.quick_slots_changed.connect(func(_s): queue_redraw())
	p.form_changed.connect(func(_f): queue_redraw())
	queue_redraw()

func set_hp(current: int, max_val: int) -> void:
	hp = current
	max_hp = max_val
	# Health is a fraction shared between forms: show it in half hearts.
	var h := current * 2
	if player:
		h = 0 if player.hp_frac <= 0.0 else maxi(1, int(floor(player.hp_frac * max_val * 2.0 + 0.001)))
	_pop.resize(max_val)
	for i in max_val:
		if (i + 1) * 2 <= _halves and h < (i + 1) * 2:
			_pop[i] = 1.0
	_halves = h
	queue_redraw()

func set_stamina(v: float, m: float) -> void:
	stamina = v
	max_stamina = m
	queue_redraw()

func blink() -> void:
	_flash = 1.0

func _process(delta: float) -> void:
	var busy := _flash > 0.0
	_flash = maxf(0.0, _flash - delta * 2.0)
	for i in _pop.size():
		if _pop[i] > 0.0:
			_pop[i] = maxf(0.0, _pop[i] - delta * 4.0)
			busy = true
	if player and player.beast and (player.beast.ruling() or player.beast.rage > 0.0 or player.beast.tired > 0.0 or _was_beast):
		_was_beast = player.beast.rage > 0.0 or player.beast.tired > 0.0
		busy = true
	if player and player.weapons.throw_progress() > 0.0:
		busy = true
	if busy:
		queue_redraw()

func _draw() -> void:
	# --- the plank
	var w := maxf(91.0, 22.0 + max_hp * 11.0)
	var plank := UIStyle.tex("plank")
	draw_texture_rect_region(plank, Rect2(0, 0, w - 1.0, 24), Rect2(0, 0, w - 1.0, 24))
	draw_rect(Rect2(0, 0, 1, 24), UIStyle.DARK)
	draw_rect(Rect2(w - 1.0, 0, 1, 24), UIStyle.DARK)
	_rage_plank(w)
	for x: float in [3.0, w - 7.0]:
		draw_rect(Rect2(x, 3, 3, 3), UIStyle.DARK)
		draw_rect(Rect2(x, 3, 2, 2), UIStyle.CREAM)
	for i in max_hp:
		var id := "heart" if _halves >= (i + 1) * 2 else ("heart_half" if _halves == i * 2 + 1 else "heart_empty")
		var at := Vector2(11.0 + i * 11.0, 4.0)
		if _pop[i] > 0.0 and i < _pop.size():
			at.y -= roundf(_pop[i] * 3.0)
		draw_texture(UIStyle.tex(id), at)
	var bw := w - 24.0
	var full := roundf(bw * clampf(stamina / maxf(1.0, max_stamina), 0.0, 1.0))
	draw_rect(Rect2(11, 15, bw + 2.0, 5), UIStyle.DARK if fmod(_flash, 0.3) < 0.15 else Color("d0453f"))
	draw_rect(Rect2(12, 16, bw, 3), Color("241a18"))
	if full > 0.0:
		draw_rect(Rect2(12, 16, full, 1), Color("d9e08a"))
		draw_rect(Rect2(12, 17, full, 1), Color("9fb352"))
		draw_rect(Rect2(12, 18, full, 1), Color("5f7a34"))
		draw_rect(Rect2(11.0 + full, 16, 1, 3), Color("f6f8c8"))
	# --- ropes, weapons, animals
	var human: bool = player != null and player.current_form != null and player.current_form.form_id == "human"
	var animals := _animals()
	for x: float in [12.0, 37.0, 62.0]:
		_rope(x)
	for i in 3:
		var wp: Dictionary = GameState.weapon_slots[i]
		var on: bool = human and player.weapons.active == i
		var c := Vector2(12.0 + i * PITCH, ROW_Y + 12.0)
		_slot(c, on, not wp.is_empty())
		if not wp.is_empty():
			var food := Food.is_food(wp)
			if on and player.weapons.throw_progress() > 0.0:
				draw_arc(c, 14.0, -PI * 0.5, -PI * 0.5 + TAU * player.weapons.throw_progress(), 24, Color("ff9a6a"), 2.0)
			var icon: Texture2D = WeaponRegistry.icon(wp["id"])
			if icon:
				draw_texture_rect(icon, Rect2(c - Vector2(10, 10), Vector2(20, 20)), false, Color.WHITE if on else Color(0.82, 0.8, 0.78))
			if food:
				_key(c, "weapon_%d" % (i + 1), true)
				continue
			var k := clampf(float(wp["left"]) / float(wp["max"]), 0.0, 1.0)
			draw_rect(Rect2(c + Vector2(-6, 13), Vector2(13, 3)), UIStyle.DARK)
			draw_rect(Rect2(c + Vector2(-5, 14), Vector2(maxf(1.0, roundf(11.0 * k)), 1)), Color("ffd873") if WeaponRegistry.get_data(wp["id"]).get("eternal", false) else Color("ff6a50") if k <= 0.26 else UIStyle.SAND)
		_key(c, "weapon_%d" % (i + 1), not wp.is_empty())
	for i in animals.size():
		var f: Resource = animals[i][1]
		var on: bool = player.current_form.form_id == f.form_id
		var c := Vector2(96.0 + i * PITCH, ROW_Y + 12.0)
		_slot(c, on, true)
		var icon: Texture2D = _icon(f)
		if icon:
			var s: Vector2 = icon.get_size()
			s *= minf(1.0, 18.0 / maxf(s.x, s.y))
			draw_texture_rect(icon, Rect2((c - s * 0.5).round(), s), false, Color.WHITE if on else Color(0.88, 0.86, 0.84))
		if f.form_id == "bear" and player.beast.tired > 0.0:
			# the Bear rests: the slot fills up again from below
			var part := player.beast.tired / player.beast.tired_max
			draw_rect(Rect2(c.x - 9.0, c.y - 9.0, 19, roundf(19.0 * part)), Color(0.05, 0.03, 0.03, 0.72))
			UIStyle.draw_text(self, c + Vector2(-13, 4), str(ceili(player.beast.tired)), 12, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 26.0)
		_key(c, "transform_%d" % animals[i][0], true)

func _rage_shown() -> bool:
	return player != null and player.beast != null and (player.beast.ruling() or player.beast.rage > 0.5)

## The Bear's temper: a narrow plank under the first one, only while there is something to show
func _rage_plank(w: float) -> void:
	if not _rage_shown():
		return
	var hot := player.beast.rage > 72.0
	var shake := Vector2(randi_range(-1, 1), 0) if hot and not player.beast.wild else Vector2.ZERO
	draw_rect(Rect2(Vector2(5, 24) + shake, Vector2(w - 10.0, 9)), UIStyle.DARK)
	draw_rect(Rect2(Vector2(6, 24) + shake, Vector2(w - 12.0, 8)), Color("5d3d27"))
	draw_rect(Rect2(Vector2(11, 26) + shake, Vector2(w - 22.0, 5)), UIStyle.DARK)
	var bw := w - 24.0
	var k := roundf(bw * clampf(player.beast.rage / 100.0, 0.0, 1.0))
	draw_rect(Rect2(Vector2(12, 27) + shake, Vector2(k, 3)), Color("ff5a3c") if hot and fmod(Time.get_ticks_msec() * 0.001, 0.3) < 0.15 else Color("c8432f"))
	draw_rect(Rect2(Vector2(12, 27) + shake, Vector2(k, 1)), Color("ff9a6a"))

func _rope(x: float) -> void:
	var top := 33.0 if _rage_shown() else 24.0
	draw_rect(Rect2(x, top, 1, ROW_Y + 1.0 - top), Color("835a36"))
	draw_rect(Rect2(x + 1.0, top, 1, ROW_Y + 1.0 - top), Color("3a251b"))

func _slot(c: Vector2, on: bool, filled: bool) -> void:
	draw_texture(UIStyle.tex("slot_on" if on else "slot"), c - Vector2(13, 13), Color(1, 1, 1, 1.0 if filled else 0.55))

func _key(c: Vector2, action: String, filled: bool) -> void:
	UIStyle.draw_text(self, c + Vector2(-13, -6), Settings.binding_text(action), 8, UIStyle.CREAM if filled else UIStyle.SAND)

## Unlocked animals in quick slots 2-4: [slot number, form]
func _animals() -> Array:
	var out: Array = []
	if player == null:
		return out
	for s in range(2, 5):
		var f: Resource = player.available_forms.get(GameState.get_slot_form_id(s))
		if f and f.unlocked:
			out.append([s, f])
	return out

## The animal's idle frame, cut to its visible part
func _icon(f: Resource) -> Texture2D:
	if not _icons.has(f.form_id):
		var t := SpriteLoaderClass.load_texture_safe("res://assets/sprites/%s/idle.png" % (f.sprite_folder if f.sprite_folder != "" else f.form_id))
		if t == null:
			return null
		var at := AtlasTexture.new()
		at.atlas = t
		var img := t.get_image().get_region(Rect2i(Vector2i.ZERO, Vector2i(f.frame_size)))
		at.region = Rect2(img.get_used_rect())
		_icons[f.form_id] = at
	return _icons[f.form_id]
