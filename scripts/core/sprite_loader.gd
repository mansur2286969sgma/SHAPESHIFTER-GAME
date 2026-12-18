class_name SpriteLoader
extends RefCounted

## Loads spritesheets, single object sprites, TileSets, and parallax background layers.
## Supports both imported resources and direct disk PNG loading (so newly generated or
## replaced PNGs work immediately). Missing files fall back silently to placeholders,
## logging one warning per missing path once.

static var _warned_paths: Dictionary = {}
static var _texture_cache: Dictionary = {}

static func load_texture_safe(path: String) -> Texture2D:
	if _texture_cache.has(path):
		return _texture_cache[path]
	
	var tex: Texture2D = null
	var global_path: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path) or FileAccess.file_exists(global_path):
		var img = Image.new()
		var err = img.load(global_path)
		if err == OK and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	
	if tex == null and ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	
	if tex == null:
		if not _warned_paths.has(path):
			_warned_paths[path] = true
			print("[SpriteLoader] Missing asset (using placeholder fallback): ", path)
		return null
	
	_texture_cache[path] = tex
	return tex

static func build_sprite_frames(folder_path: String, frame_size: Vector2i, anim_defs: Dictionary) -> SpriteFrames:
	var sf = SpriteFrames.new()
	var loaded_any: bool = false
	
	if sf.has_animation("default"):
		sf.remove_animation("default")
	
	for anim_name in anim_defs:
		var def: Dictionary = anim_defs[anim_name]
		var path: String = "%s/%s.png" % [folder_path, anim_name]
		var tex: Texture2D = load_texture_safe(path)
		if tex == null:
			continue
		
		var f_count: int = int(def.get("frames", 4))
		var fps: float = float(def.get("fps", 8.0))
		var loop: bool = bool(def.get("loop", true))
		
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, fps)
		sf.set_animation_loop(anim_name, loop)
		
		var tex_w = tex.get_width()
		var max_frames = maxi(1, tex_w / maxi(1, frame_size.x))
		var actual_frames = mini(f_count, max_frames)
		
		for i in range(actual_frames):
			var atlas = AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(i * frame_size.x, 0, frame_size.x, frame_size.y)
			sf.add_frame(anim_name, atlas)
		
		loaded_any = true
	
	return sf if loaded_any else null

static func apply_object_sprite(parent: Node2D, object_name: String, fallback_nodes: Array = [], target_size: Vector2 = Vector2.ZERO, tile_repeat: bool = false) -> Sprite2D:
	var path = "res://assets/sprites/objects/%s.png" % object_name
	var tex = load_texture_safe(path)
	if tex == null:
		return null
	
	var spr = parent.get_node_or_null("AutoSprite2D") as Sprite2D
	if spr == null:
		spr = Sprite2D.new()
		spr.name = "AutoSprite2D"
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		parent.add_child(spr)
	
	spr.texture = tex
	if tile_repeat and target_size != Vector2.ZERO:
		spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		spr.region_enabled = true
		spr.region_rect = Rect2(Vector2.ZERO, target_size)
		spr.scale = Vector2.ONE
	elif target_size != Vector2.ZERO and tex.get_size() != Vector2.ZERO:
		spr.region_enabled = false
		spr.scale = Vector2(target_size.x / float(tex.get_width()), target_size.y / float(tex.get_height()))
	
	for fn in fallback_nodes:
		if fn != null and is_instance_valid(fn) and "visible" in fn:
			fn.visible = false
	
	return spr

## Vertical placement (in layer space) of the far / mid parallax strips, tuned for 2x scale
const PARALLAX_LAYER_Y: Array = [0.0, -135.0, -115.0, -95.0]

static func apply_parallax_backgrounds(parallax_bg: ParallaxBackground, level_folder: String) -> void:
	if parallax_bg == null:
		return
	var layers = []
	for child in parallax_bg.get_children():
		if child is ParallaxLayer:
			layers.append(child)
	
	for i in range(layers.size()):
		var layer: ParallaxLayer = layers[i]
		var path = "res://assets/backgrounds/%s/layer%d.png" % [level_folder, i + 1]
		var tex = load_texture_safe(path)
		if tex == null:
			continue
		
		for c in layer.get_children():
			if c is ColorRect:
				c.visible = false
		
		# Disable scene mirroring when using wide tiled background strip so positioning aligns naturally
		layer.motion_mirroring = Vector2.ZERO
		
		var spr = layer.get_node_or_null("BgSprite2D") as Sprite2D
		if spr == null:
			spr = Sprite2D.new()
			spr.name = "BgSprite2D"
			spr.centered = false
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			layer.add_child(spr)
		spr.texture = tex
		
		if i == 0:
			# Sky: drawn on its own screen-space CanvasLayer behind everything, always filling the viewport
			# (a static ParallaxLayer still gets shifted by the camera limits/offsets).
			spr.visible = false
			var host: Node = parallax_bg.get_parent()
			var sky_layer = host.get_node_or_null("SkyCanvas") as CanvasLayer
			if sky_layer == null:
				sky_layer = CanvasLayer.new()
				sky_layer.name = "SkyCanvas"
				sky_layer.layer = -101
				host.add_child.call_deferred(sky_layer)
				var tr := TextureRect.new()
				tr.name = "Sky"
				tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				tr.set_anchors_preset(Control.PRESET_FULL_RECT)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_SCALE
				tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				sky_layer.add_child(tr)
			(sky_layer.get_node("Sky") as TextureRect).texture = tex
		else:
			# Far / mid scenery: wide horizontal strip at 2x, solid fill below it
			var y0: float = PARALLAX_LAYER_Y[mini(i, PARALLAX_LAYER_Y.size() - 1)]
			spr.region_enabled = true
			spr.region_rect = Rect2(0, 0, 6400, tex.get_height())
			spr.scale = Vector2(2.0, 2.0)
			spr.position = Vector2(-1200, y0)
			spr.modulate = Color.WHITE
			var fill = layer.get_node_or_null("BgFill") as ColorRect
			if fill == null:
				fill = ColorRect.new()
				fill.name = "BgFill"
				fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
				layer.add_child(fill)
			var img: Image = tex.get_image()
			var bottom_col := Color(0, 0, 0, 0)
			if img:
				bottom_col = img.get_pixel(0, img.get_height() - 1)
			fill.color = bottom_col
			fill.position = Vector2(-1200, y0 + tex.get_height() * 2.0 - 1.0)
			fill.size = Vector2(12800, 3000)

static func build_tileset(png_path: String, tile_size: Vector2i = Vector2i(16, 16)) -> TileSet:
	var tex = load_texture_safe(png_path)
	if tex == null:
		return null
	var ts = TileSet.new()
	ts.tile_size = tile_size
	var source = TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = tile_size
	var cols = maxi(1, tex.get_width() / tile_size.x)
	var rows = maxi(1, tex.get_height() / tile_size.y)
	for y in range(rows):
		for x in range(cols):
			source.create_tile(Vector2i(x, y))
	ts.add_source(source, 0)
	return ts

static func skin_terrain_platforms(terrain_node: Node2D, tile_object_name: String) -> void:
	if terrain_node == null:
		return
	for body in terrain_node.get_children():
		if not (body is StaticBody2D):
			continue
		var cshape = body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cshape == null or not (cshape.shape is RectangleShape2D):
			continue
		var rect_size: Vector2 = (cshape.shape as RectangleShape2D).size
		var fallbacks: Array = []
		for ch in body.get_children():
			if ch is ColorRect:
				fallbacks.append(ch)
		_apply_terrain_skin(body, tile_object_name, fallbacks, rect_size)

## Grass/sand cap on top only, plain fill below. (Tiling the whole 32x32 tile made tall
## walls look striped because the grass row repeated every 32 px.)
const TERRAIN_CAP_ROWS: int = 7

static func _apply_terrain_skin(body: Node2D, tile_object_name: String, fallbacks: Array, rect_size: Vector2) -> void:
	var path = "res://assets/sprites/objects/%s.png" % tile_object_name
	var cap_key = path + "#cap"
	var fill_key = path + "#fill"
	if not _texture_cache.has(cap_key):
		var tex = load_texture_safe(path)
		if tex == null:
			return
		var img: Image = tex.get_image()
		if img == null or img.get_height() <= TERRAIN_CAP_ROWS:
			apply_object_sprite(body, tile_object_name, fallbacks, rect_size, true)
			return
		var w = img.get_width()
		var h = img.get_height()
		_texture_cache[cap_key] = ImageTexture.create_from_image(img.get_region(Rect2i(0, 0, w, TERRAIN_CAP_ROWS)))
		_texture_cache[fill_key] = ImageTexture.create_from_image(img.get_region(Rect2i(0, TERRAIN_CAP_ROWS, w, h - TERRAIN_CAP_ROWS)))
	var cap_tex: Texture2D = _texture_cache[cap_key]
	var fill_tex: Texture2D = _texture_cache[fill_key]
	var cap_h: float = minf(float(TERRAIN_CAP_ROWS), rect_size.y)
	
	var fill = Sprite2D.new()
	fill.name = "AutoSprite2D"
	fill.texture = fill_tex
	fill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fill.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fill.centered = false
	fill.region_enabled = true
	fill.position = Vector2(-rect_size.x / 2.0, -rect_size.y / 2.0 + cap_h)
	fill.region_rect = Rect2(Vector2.ZERO, Vector2(rect_size.x, maxf(0.0, rect_size.y - cap_h)))
	body.add_child(fill)
	
	var cap = Sprite2D.new()
	cap.name = "AutoCapSprite2D"
	cap.texture = cap_tex
	cap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cap.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	cap.centered = false
	cap.region_enabled = true
	cap.position = Vector2(-rect_size.x / 2.0, -rect_size.y / 2.0)
	cap.region_rect = Rect2(Vector2.ZERO, Vector2(rect_size.x, cap_h))
	body.add_child(cap)
	
	for fn in fallbacks:
		if fn != null and is_instance_valid(fn) and "visible" in fn:
			fn.visible = false
