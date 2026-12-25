class_name Watch
extends Node2D

## Eyes of a guard (child of a Foe). He walks his route and looks ahead; suspicion fills while
## he sees the hero, faster up close. Full = alarm: he fights and calls the ones nearby.
## A strike from behind or out of the grass takes an unaware guard out at once.

const FORGET := 6.0          # seconds without seeing the hero

var foe: Foe
var from_x := 0.0
var to_x := 0.0
var view := 165.0
var pause := 1.5
var hear := 270.0            # an alarm wakes guards this close
## Dark places: the lamps by which he sees. Outside their light he notices only what is close.
var lamps: Array = []
const DIM := 46.0
var alarmed := false
var tough := false           # a silent blow hurts him badly but does not finish him
var suspicion := 0.0
var _wait := 0.0
var _dir := 1.0
var _lost := 0.0
var _mark := 0.0
var _reach := 0.0          # the light ends at a wall

static func guard(kind: String, x0: float, x1: float, feet: float, look := 1.0) -> Foe:
	var f := Foe.create(kind)
	f.position = Vector2(x0 if look > 0.0 else x1, feet - Foe.KINDS[kind]["size"].y * 0.5 - 1.0)
	f.facing = look
	var w := Watch.new()
	w.foe = f
	w.from_x = x0
	w.to_x = x1
	w._dir = look
	if kind == "archer":
		w.view = 210.0
	f.watch = w
	f.add_child(w)
	return f

func _ready() -> void:
	z_index = 6
	var m := CanvasItemMaterial.new()      # stays readable at night
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m

func _eye() -> Vector2:
	return Vector2(foe.facing * 6.0, -foe.enemy_size.y * 0.5 + 9.0)

func _range(p: Player) -> float:
	return view * (1.4 if p.current_form.form_id == "bear" else 1.0)

func sees(p: Player) -> bool:
	if p == null or p.current_hp <= 0 or p.current_form == null or HidingGrass.hides(p):
		return false
	var from := foe.global_position + _eye()
	var d := p.global_position - from
	if absf(d.x) > _range(p) or signf(d.x) != foe.facing and absf(d.x) > 6.0 or absf(d.y) > 20.0 + absf(d.x) * 0.34:
		return false
	if not lamps.is_empty() and absf(d.x) > DIM and not WallTorch.is_lit(lamps, p.global_position):
		return false
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, p.global_position + Vector2(0, -6), 2)).is_empty()

func _physics_process(delta: float) -> void:
	if foe.is_dead:
		visible = false
		return
	_mark = maxf(0.0, _mark - delta)
	if foe.asleep:
		return            # a scene is on: nobody looks round
	var p := foe._player()
	var s := sees(p)
	if alarmed:
		_lost = 0.0 if s else _lost + delta
		if _lost > FORGET:
			alarmed = false
			suspicion = 0.3
			foe._enter(Foe.State.IDLE, 0.5)
	elif s:
		var near := 1.0 - absf(p.global_position.x - foe.global_position.x) / _range(p)
		suspicion += delta * (0.9 + 2.4 * near)
		if suspicion >= 1.0:
			alarm()
	else:
		suspicion = maxf(0.0, suspicion - delta * 0.45)
	var from := foe.global_position + _eye()
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(foe.facing * view, 0), 2))
	_reach = view if hit.is_empty() else absf(hit["position"].x - from.x)
	queue_redraw()

func alarm(spread := true) -> void:
	if alarmed or foe.is_dead:
		return
	alarmed = true
	suspicion = 0.0
	_lost = 0.0
	_mark = 1.1
	AudioManager.play_sfx("human_punch", 0.1)
	if not spread:
		return
	for f in get_tree().get_nodes_in_group("foes"):
		if f != foe and f.watch and not f.watch.alarmed and f.global_position.distance_to(foe.global_position) < hear:
			var w: Watch = f.watch
			get_tree().create_timer(randf_range(0.3, 0.7), false).timeout.connect(func():
				if is_instance_valid(w):
					w.alarm(false))

## Speed the guard wants on his route (the Foe asks while he is calm)
func step(delta: float) -> float:
	if suspicion > 0.25:
		return 0.0            # stands and stares
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_dir = -_dir
			foe.facing = _dir
		return 0.0
	var goal := to_x if _dir > 0.0 else from_x
	if (goal - foe.global_position.x) * _dir < 4.0 or (foe.is_on_wall() and foe.get_wall_normal().x * _dir < 0.0):
		_wait = pause
		return 0.0
	foe.facing = _dir
	return _dir * foe._speed * 0.42

## Is a strike from the hero a silent one?
func off_guard(p: Player) -> bool:
	return not alarmed and p != null and (signf(p.global_position.x - foe.global_position.x) != foe.facing or HidingGrass.in_grass(p))

func _draw() -> void:
	var top := -foe.enemy_size.y * 0.5 - 18.0
	if _mark > 0.0:
		UIStyle.draw_text(self, Vector2(-3, top), "!", 24, Color(1.0, 0.35, 0.3))
	if alarmed:
		return
	# the field of view, drawn in columns so it stays on the pixel grid
	var e := _eye().round()
	var col := Color(1.0, 0.95, 0.6).lerp(Color(1.0, 0.35, 0.2), clampf(suspicion, 0.0, 1.0))
	var x := 8.0
	var feet := foe.enemy_size.y * 0.5
	while x < _reach:
		var h := roundf(4.0 + x * 0.34)
		var here := foe.global_position + e + Vector2(x * foe.facing, 0)
		var a := 1.0 if lamps.is_empty() or x < DIM or WallTorch.is_lit(lamps, here) else 0.25
		draw_rect(Rect2(e.x + (x if foe.facing > 0.0 else -x - 6.0), e.y - h, 6.0, minf(h * 2.0, feet - e.y + h)), Color(col, a * (0.3 + suspicion * 0.15) * (1.0 - x / view * 0.7)))
		x += 6.0
	if suspicion > 0.02:
		UIStyle.draw_text(self, Vector2(-3, top), "?", 12, Color(1.0, 0.85, 0.4))
		draw_rect(Rect2(-11, top + 3, 22, 4), Color(UIStyle.DARK, 0.9))
		draw_rect(Rect2(-10, top + 4, roundf(20.0 * minf(1.0, suspicion)), 2), col)
