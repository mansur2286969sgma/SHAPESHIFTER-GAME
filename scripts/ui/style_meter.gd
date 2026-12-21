class_name StyleMeter
extends Control

## Combat style meter (right side of the HUD): rank letter D C B A S, hit count,
## how many animals were used in the chain, and a bar that drains until the chain ends.
## Pops on rank-up and on a free animal switch.

const RANKS := ["D", "C", "B", "A", "S"]
const RANK_WORDS := ["Warm-up", "Sharp", "Fierce", "Alpha", "WILD!"]
const RANK_COLORS := [Color(0.65, 0.7, 0.8), Color(0.45, 0.85, 1.0), Color(0.5, 1.0, 0.55), Color(1.0, 0.8, 0.3), Color(1.0, 0.4, 0.85)]

var _rank := 0
var _hits := 0
var _forms := 0
var _frac := 0.0
var _pop := 0.0
var _switch_flash := 0.0
var _switch_text := ""
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -92
	offset_right = -6
	offset_top = -44
	offset_bottom = 40
	visible = false

func bind_player(p: Node) -> void:
	if p.has_signal("style_changed"):
		p.style_changed.connect(_on_style)
	if p.has_signal("switch_cancelled"):
		p.switch_cancelled.connect(_on_switch)

func _on_style(rank: int, hits: int, forms: int, frac: float) -> void:
	if rank > _rank:
		_pop = 1.0
	_rank = rank
	_hits = hits
	_forms = forms
	_frac = frac
	visible = hits > 0
	queue_redraw()

func _on_switch(from_id: String, to_id: String) -> void:
	_switch_flash = 1.0
	_switch_text = "→ " + tr(to_id.capitalize())
	_pop = maxf(_pop, 0.6)
	visible = true

func _process(delta: float) -> void:
	_t += delta
	_pop = maxf(0.0, _pop - delta * 3.0)
	_switch_flash = maxf(0.0, _switch_flash - delta * 1.2)
	if visible:
		queue_redraw()

func _draw() -> void:
	if _hits <= 0 and _switch_flash <= 0.0:
		return
	var font := get_theme_default_font()
	var col: Color = RANK_COLORS[_rank]
	var w := size.x
	# rank letter (bigger and shaking a bit at S)
	var scale_k := 1.0 + _pop * 0.5
	var fs := int(26 * scale_k)
	var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) if _rank == 4 else Vector2.ZERO
	var letter_pos := Vector2(w - 26 - fs * 0.25, 26) + shake
	draw_string_outline(font, letter_pos, RANKS[_rank], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.05, 0.04, 0.08))
	draw_string(font, letter_pos, RANKS[_rank], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	# rank word + hits
	var word := tr(RANK_WORDS[_rank])
	draw_string_outline(font, Vector2(0, 36), word, HORIZONTAL_ALIGNMENT_RIGHT, w - 4, 8, 3, Color(0.05, 0.04, 0.08))
	draw_string(font, Vector2(0, 36), word, HORIZONTAL_ALIGNMENT_RIGHT, w - 4, 8, col)
	var hits := tr("%d HITS") % _hits
	draw_string_outline(font, Vector2(0, 46), hits, HORIZONTAL_ALIGNMENT_RIGHT, w - 4, 7, 3, Color(0.05, 0.04, 0.08))
	draw_string(font, Vector2(0, 46), hits, HORIZONTAL_ALIGNMENT_RIGHT, w - 4, 7, Color(1, 0.96, 0.86))
	# animals used in this chain
	for i in _forms:
		draw_rect(Rect2(w - 8 - i * 6, 50, 4, 4), col)
	# drain bar
	var bw := 60.0
	draw_rect(Rect2(w - 4 - bw, 57, bw, 3), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(w - 4 - bw * _frac, 57, bw * _frac, 3), col)
	# free switch flash
	if _switch_flash > 0.0:
		var a := minf(1.0, _switch_flash * 2.0)
		for li in 2:
			var t: String = tr("SWITCH!") if li == 0 else _switch_text
			var y := 70.0 + li * 9.0
			draw_string_outline(font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_RIGHT, w - 4, 7, 3, Color(0.05, 0.04, 0.08, a))
			draw_string(font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_RIGHT, w - 4, 7, Color(0.5, 1.0, 1.0, a))
