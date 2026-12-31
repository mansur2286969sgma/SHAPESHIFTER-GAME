class_name Backdrop
extends CanvasLayer

## Layered scenery behind a level. The strips are drawn at the world's pixel size and
## follow the camera at their own speed. Art: tools/art/backdrop_forest.py.
## Backdrop.apply(level, "forest", "evening", ground_y)

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const ZOOM := 0.75          # the player's camera zoom: one art pixel = one world pixel
const TILE := 960.0
const VIEW := Vector2(640, 360)
const HORIZON := 268.0      # where the foot of the scenery is while the hero stands on the ground

# strip, speed x, speed y, drift px/s, foot of the strip inside its picture
const STRIPS := [
	["clouds", 0.04, 0.03, 2.5, 258.0],
	["sea", 0.08, 0.1, -3.0, 60.0],
	["hills", 0.07, 0.06, 0.0, 226.0],
	["peaks", 0.08, 0.06, 0.0, 286.0],
	["far", 0.12, 0.08, 0.0, 158.0],
	["mid", 0.22, 0.14, 0.0, 210.0],
	["near", 0.36, 0.22, 0.0, 266.0],
	["trunks", 0.62, 0.5, 0.0, 640.0],
]

## Light over the world (hero, ground, props) at each time of day
const TINTS := {"day": Color(1.0, 1.0, 0.98), "evening": Color(1.0, 0.92, 0.9), "night": Color(0.8, 0.88, 1.0), "dream": Color(1.0, 0.92, 0.97)}
## Ground colours at each time of day (see TerrainArt.palette)
const TIMES := ["day", "evening", "night"]

var time := "day"
var ground_y := 300.0
var rise := 0.0             # the menu has no camera: look from this much higher
var _rows: Array = []       # [sprite, sx, sy, drift, foot]
var _fill: ColorRect
var _canopy: Sprite2D
var _t := 0.0

static func apply(level: Node, set_id: String, time_id: String, ground: float) -> Backdrop:
	var old := level.get_node_or_null("ParallaxBackground")
	if old:
		old.visible = false
	var b := Backdrop.new()
	b.name = "Backdrop"
	b.time = time_id
	b.ground_y = ground
	level.add_child(b)
	b.set_time(set_id, time_id)
	return b

func _init() -> void:
	layer = -100

func set_time(set_id: String, time_id: String) -> void:
	time = time_id
	for c in get_children():
		c.queue_free()
	_rows.clear()
	_woods.clear()
	_sea = null
	var dir := "res://assets/backgrounds/%s/%s/" % [set_id, time_id]
	_sprite(dir + "sky.png")
	for s in STRIPS:
		var sp := _sprite(dir + s[0] + ".png")
		if sp == null:
			continue
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, TILE * 2.0, sp.texture.get_height())
		_rows.append([sp, s[1], s[2], s[3], s[4]])
		if s[0] == "sea":
			_sea = sp
			sp.visible = false
		elif s[0] != "clouds":
			_woods.append(sp)
		if s[0] == "near":
			# solid colour under the last row of trees, for deep places
			_fill = ColorRect.new()
			_fill.color = (sp.texture.get_image() as Image).get_pixel(4, sp.texture.get_height() - 2)
			_fill.size = Vector2(480, 600)
			_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_fill)
	var r := _sprite(dir + "rays.png")
	if r:
		r.name = "Rays"
	_canopy = _sprite(dir + "canopy.png")
	if _canopy:
		_canopy.region_enabled = true
		_canopy.region_rect = Rect2(0, 0, TILE * 2.0, _canopy.texture.get_height())
	_place(0.0)

func _sprite(path: String) -> Sprite2D:
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
		return null            # not every set has every strip
	var tex := SpriteLoaderClass.load_texture_safe(path)
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.scale = Vector2(ZOOM, ZOOM)
	add_child(s)
	return s

## 0..1: one time of day fades over another (WorldSky)
var alpha := 1.0
## 0 forest .. 1 open sea instead of the trees (the shore at the end of the world)
var shore := 0.0
var _sea: Sprite2D
var _woods: Array = []

func set_shore(k: float) -> void:
	if is_equal_approx(k, shore):
		return
	shore = k
	set_alpha(alpha)

func set_alpha(a: float) -> void:
	alpha = a
	for c in get_children():
		if c is CanvasItem:
			c.modulate.a = a * (1.0 - shore) if c in _woods or c == _fill or c == _canopy else a
	if _sea:
		_sea.visible = shore > 0.0
		_sea.modulate.a = a * shore

func _process(delta: float) -> void:
	_place(delta)

func _place(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	var c := cam.get_screen_center_position() if cam else Vector2(0, ground_y - 80.0 - rise)
	# how far the ground is below / above its usual place on the screen, in world px
	var dy := ground_y + VIEW.y * 0.5 - c.y - HORIZON
	for r in _rows:
		var sp: Sprite2D = r[0]
		sp.position = Vector2(-fposmod(c.x * r[1] - _t * r[3], TILE), HORIZON - r[4] + dy * r[2]) * ZOOM
		if _fill and r[4] == 266.0:
			_fill.position = Vector2(0, sp.position.y + (sp.texture.get_height() - 2) * ZOOM)
	if _canopy:
		_canopy.position = Vector2(-fposmod(c.x * 0.62, TILE), minf(0.0, dy * 0.12 - 4.0)) * ZOOM
	var rays := get_node_or_null("Rays") as Sprite2D
	if rays:
		rays.modulate.a = (0.85 + 0.15 * sin(_t * 0.7)) * alpha
