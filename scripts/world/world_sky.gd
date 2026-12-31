class_name WorldSky
extends Node

## Time in the open world. day -> evening -> night -> dawn (the evening picture again) -> day.
## Crossfades the backdrop, the colours of the ground, the light and the pictures of the props.
## The clock (0..1) and the day live in GameState.world.

signal changed(phase: String)
signal new_day(day: int)

const DAY_LENGTH := 540.0                 # seconds
## [from, picture]
const PHASES := [[0.0, "day"], [0.52, "evening"], [0.64, "night"], [0.94, "evening"]]
const FADE := 6.0
const BIOMES := {"day": "forest", "evening": "forest_evening", "night": "forest_night"}

var level: Node2D
var phase := "day"
var ground_y := 300.0
var running := true
var _bd: Backdrop
var _old: Backdrop
var _k := 1.0
var _from := {}
var _to := {}
var _tint_from := Color.WHITE
var _step := -1
var _props: Array = []                    # [Sprite2D, "big_tree_%s"]
var _hero_light: PointLight2D

static func phase_at(t: float) -> String:
	var p := "day"
	for s in PHASES:
		if t >= s[0]:
			p = s[1]
	return p

func setup(lv: Node2D, bd: Backdrop) -> void:
	level = lv
	_bd = bd
	phase = bd.time

## A picture that exists for every time of day
func track(s: Sprite2D, pattern: String) -> void:
	_props.append([s, pattern])

func _ready() -> void:
	if Settings.lighting and "player" in level and level.player:
		_hero_light = level.player.get_node_or_null("GlowLight")
		if _hero_light == null:
			_hero_light = Lighting.add_light(level.player, Color(1.0, 0.92, 0.78), 0.0, 1.3)

func shore(k: float) -> void:
	for b in [_bd, _old]:
		if b and is_instance_valid(b):
			b.set_shore(k)

## Light on things that have only one picture
const SHADES := {"day": Color.WHITE, "evening": Color(0.98, 0.78, 0.82), "night": Color(0.62, 0.72, 0.95)}

func shade(nodes: Array) -> void:
	_shaded = nodes
	_colour(1.0)

var _shaded: Array = []
var _shade_from := Color.WHITE

func _colour(k: float) -> void:
	for n in _shaded:
		if is_instance_valid(n):
			n.self_modulate = _shade_from.lerp(SHADES[phase], k)

func _process(delta: float) -> void:
	var w: Dictionary = GameState.world
	if running:
		w["clock"] = float(w["clock"]) + delta / DAY_LENGTH
		if w["clock"] >= 1.0:
			w["clock"] = 0.0
			w["day"] = int(w["day"]) + 1
			new_day.emit(int(w["day"]))
	var want := phase_at(w["clock"])
	if want != phase and _k >= 1.0:
		_begin(want)
	if _k < 1.0:
		_k = minf(1.0, _k + delta / FADE)
		_apply()
	if _hero_light:
		_hero_light.energy = move_toward(_hero_light.energy, 0.16 if phase == "night" else 0.0, delta * 0.05)

## At once, without the slow change (after a rest)
func jump() -> void:
	var want := phase_at(GameState.world["clock"])
	if want != phase or _k < 1.0:
		_begin(want)
		_k = 1.0
		_apply()

func _begin(want: String) -> void:
	if _old and is_instance_valid(_old):
		_old.queue_free()
	_old = _bd
	_from = TerrainArt.palette(BIOMES[phase])
	_to = TerrainArt.palette(BIOMES[want])
	_tint_from = Backdrop.TINTS[phase]
	_shade_from = SHADES[phase]
	phase = want
	_bd = Backdrop.apply(level, "forest", want, ground_y)
	_bd.layer = -99
	_bd.shore = _old.shore if is_instance_valid(_old) else 0.0
	_bd.set_alpha(0.0)
	_k = 0.0
	_step = -1
	changed.emit(want)

func _apply() -> void:
	_bd.set_alpha(_k)
	var tint := level.get_node_or_null("NightTint") as CanvasModulate
	if tint:
		tint.color = _tint_from.lerp(Backdrop.TINTS[phase], _k)
	var s := int(_k * 20.0)                # the ground changes in 20 small steps
	if s != _step:
		_step = s
		_colour(_k)
		var art := level.get_node_or_null("TerrainArt")
		if art:
			for key in _to:
				var v = (_from[key] as Color).lerp(_to[key], _k) if _to[key] is Color else _to[key]
				for q in get_tree().get_nodes_in_group("sky_lit"):
					if q.pal.is_empty():
						q.pal = _from.duplicate()
					q.pal[key] = v
				for c in art.get_children():
					if c is ColorRect:
						(c.material as ShaderMaterial).set_shader_parameter(key, v)
		get_tree().call_group("sky_lit", "queue_redraw")
		if s >= 10:
			_swap()
	if _k >= 1.0:
		_bd.layer = -100
		if _old and is_instance_valid(_old):
			_old.queue_free()
		_old = null

func _swap() -> void:
	for p in _props:
		if is_instance_valid(p[0]):
			p[0].texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s.png" % (p[1] % phase))
	get_tree().call_group("boughs", "set_phase", phase)
	var deco := level.get_node_or_null("GroundDeco")
	var tex := CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/plants_%s.png" % phase)
	if deco and tex:
		for c in deco.get_children():
			if c is Sprite2D:
				c.texture = tex
