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
	var col: Color = RANK_COLORS[_rank]
	var w := size.x
	# rank letter (a small hop on every new rank, a shake at S) with the word beside it
	var hop := Vector2(0, -roundf(_pop * 4.0))
	if _rank == 4:
		hop += Vector2(randi_range(-1, 1), randi_range(-1, 1))
	UIStyle.draw_text(self, Vector2(w - 18, 24) + hop, RANKS[_rank], 24, col)
	UIStyle.draw_text(self, Vector2(0, 23), tr(RANK_WORDS[_rank]), 12, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, w - 24.0)
	UIStyle.draw_text(self, Vector2(0, 40), tr("%d HITS") % _hits, 8, UIStyle.SAND, HORIZONTAL_ALIGNMENT_RIGHT, w - 4.0)
	# animals used in this chain
	for i in _forms:
		draw_rect(Rect2(w - 8 - i * 6, 44, 4, 4), UIStyle.DARK)
		draw_rect(Rect2(w - 7 - i * 6, 45, 2, 2), col)
	# drain bar
	var bw := 68.0
	draw_rect(Rect2(w - 5 - bw, 28, bw + 2, 3), UIStyle.DARK)
	draw_rect(Rect2(w - 4 - bw, 29, roundf(bw * _frac), 1), col)
	# free switch flash
	if _switch_flash > 0.0:
		var a := minf(1.0, _switch_flash * 2.0)
		for li in 2:
			var t: String = tr("SWITCH!") if li == 0 else _switch_text
			UIStyle.draw_text(self, Vector2(0, 60.0 + li * 10.0), t, 8, Color(0.5, 1.0, 1.0, a), HORIZONTAL_ALIGNMENT_RIGHT, w - 4.0)
