class_name TowerWatch
extends Watch

## A sentry on a watchtower. He does not walk: his lantern sweeps the ground, and only who stands
## in that light is seen. Planks and crates throw a shadow. Without the sentry the light goes out.

const HALF := 36.0
const RAYS := 9

var ground := 300.0
var lamp := Vector2.ZERO          # in the level
var aim := 0.0
var sweep := 85.0
var _ends: Array = []

## Builds a whole tower: steps, floor, sentry. The light sweeps from x0 to x1.
static func tower(level: Node, x: float, ground_at: float, x0: float, x1: float, side := 1.0) -> Foe:
	level.add_child(CampProps.picture("watchtower", Vector2(x, ground_at - 107.0), -4))
	CampProps.planks(level, x + 2.0, x + 56.0, ground_at - 50.0)
	CampProps.planks(level, x - 56.0, x - 2.0, ground_at - 100.0)
	CampProps.planks(level, x - 54.0, x + 54.0, ground_at - 152.0)
	return sentry(level, x, ground_at, x0, x1, side)

static func sentry(level: Node, x: float, ground_at: float, x0: float, x1: float, side := 1.0) -> Foe:
	var f := Foe.create("archer")
	f.post = true
	f.position = Vector2(x + side * 14.0, ground_at - 152.0 - 21.0)
	f.facing = side
	var w := TowerWatch.new()
	w.foe = f
	w.from_x = x0
	w.to_x = x1
	w.ground = ground_at
	w.lamp = Vector2(x + side * 58.0, ground_at - 138.0)
	w.aim = x0 if side > 0.0 else x1
	w._dir = side
	w.hear = 380.0
	f.watch = w
	f.add_child(w)
	level.add_child(f)
	return f

func _ray(x: float) -> float:
	var to := Vector2(x, ground - 1.0)
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(lamp, to, 2))
	return 1.0 if hit.is_empty() else lamp.distance_to(hit["position"]) / lamp.distance_to(to)

func sees(p: Player) -> bool:
	if p == null or p.current_hp <= 0 or p.current_form == null or HidingGrass.hides(p):
		return false
	var k := (p.global_position.y - lamp.y) / (ground - lamp.y)
	if k < 0.05 or k > 1.1:
		return alarmed and p.global_position.y < lamp.y + 20.0 and absf(p.global_position.x - lamp.x) < 150.0
	if absf(p.global_position.x - lerpf(lamp.x, aim, k)) > HALF * k + 8.0:
		return false
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(lamp, p.global_position + Vector2(0, -8), 2)).is_empty()

func _range(_p: Player) -> float:
	return 420.0

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if foe.is_dead:
		return
	var p := foe._player()
	if (alarmed or suspicion > 0.05) and p and not HidingGrass.hides(p):
		aim = move_toward(aim, clampf(p.global_position.x, from_x - 40.0, to_x + 40.0), 110.0 * delta)   # the light follows him
	elif _wait > 0.0:
		_wait -= delta
	else:
		var goal := to_x if _dir > 0.0 else from_x
		aim = move_toward(aim, goal, sweep * delta)
		if absf(aim - goal) < 1.0:
			_dir = -_dir
			_wait = 0.7
	if not alarmed:
		foe.facing = 1.0 if aim > foe.global_position.x else -1.0
	_ends.clear()
	for i in RAYS:
		_ends.append(_ray(aim + lerpf(-HALF, HALF, i / float(RAYS - 1))))

func step(_delta: float) -> float:
	return 0.0

func off_guard(p: Player) -> bool:
	return not alarmed and p != null

func _draw() -> void:
	var col := Color(1.0, 0.92, 0.55).lerp(Color(1.0, 0.35, 0.2), 1.0 if alarmed else clampf(suspicion, 0.0, 1.0))
	var o := lamp - foe.global_position
	draw_rect(Rect2((o - Vector2(4, 5)).round(), Vector2(8, 10)), Color("3a3040"))
	draw_rect(Rect2((o - Vector2(3, 3)).round(), Vector2(6, 6)), col.lightened(0.4))
	var y := 6.0
	var h := ground - lamp.y
	while y < h and _ends.size() == RAYS:
		var k := y / h
		var mid := (aim - lamp.x) * k
		var w := (HALF * k + 3.0) * 2.0 / RAYS
		var start := -1
		for i in RAYS + 1:           # neighbours in one rectangle: no seams
			var lit: bool = i < RAYS and _ends[i] >= k
			if lit and start < 0:
				start = i
			elif not lit and start >= 0:
				draw_rect(Rect2(roundf(o.x + mid + (start - RAYS * 0.5) * w), roundf(o.y + y), roundf((i - start) * w), 6.0), Color(col, 0.2 + 0.14 * k))
				start = -1
		y += 6.0
	var top := -foe.enemy_size.y * 0.5 - 18.0
	if _mark > 0.0:
		UIStyle.draw_text(self, Vector2(-3, top), "!", 24, Color(1.0, 0.35, 0.3))
	elif suspicion > 0.02:
		UIStyle.draw_text(self, Vector2(-3, top), "?", 12, Color(1.0, 0.85, 0.4))
		draw_rect(Rect2(-11, top + 3, 22, 4), Color(UIStyle.DARK, 0.9))
		draw_rect(Rect2(-10, top + 4, roundf(20.0 * minf(1.0, suspicion)), 2), col)
