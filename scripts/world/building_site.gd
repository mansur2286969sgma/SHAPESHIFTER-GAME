class_name BuildingSite
extends Node2D

## Rebuilding the village: what stands where, and the three days of work on one building.
##   day 1  break up the burnt beams (the Bear is three times faster)
##   day 2  carry the logs from the pile (the Bear takes two at once)
##   day 3  carry the shingles up the scaffold
## Every day ends with the hammer in rhythm. GameState.world: build {id, stage, day, on}, built [].

const PLANS := {
	"tavern": {"name": "Tavern", "about": "A place to sit together in the evening. Arm wrestling and axe throwing.", "x": 5850.0, "stone": 10, "wood": 20, "door": 5839.0},
	"house2": {"name": "Two-storey house", "about": "A roof for everyone who still sleeps in a tent. What else it will be, we'll see.", "x": 4920.0, "stone": 10, "wood": 20, "door": 4920.0},
}
## what a stage takes at its start: [stone, wood]
const COSTS := [[10, 0], [0, 12], [0, 8]]
const JOBS := ["Break up the burnt beams: %d of %d", "Carry the logs from the pile: %d of %d", "Carry the shingles up the scaffold: %d of %d"]
const AMOUNT := [4, 4, 3]

signal changed()
signal finished_building(id: String)

var level: WorldLevel
var done := 0
var _pictures := {}               # id -> Sprite2D
var _work: Array = []             # things that belong to today's stage only
var _carry := 0
var _load: Sprite2D
var _hammering := false

static func make(lv: WorldLevel) -> BuildingSite:
	var s := BuildingSite.new()
	s.level = lv
	return s

func state() -> Dictionary:
	return GameState.world["build"]

func built(id: String) -> bool:
	return id in GameState.world["built"]

func left() -> Array:
	return PLANS.keys().filter(func(id): return not built(id))

func active() -> bool:
	return str(state().get("id", "")) != ""

func working() -> bool:
	return active() and bool(state().get("on", false))

func resting() -> bool:
	return active() and not working() and int(state().get("day", 0)) >= int(GameState.world["day"])

func _ready() -> void:
	_load = CampProps.picture("carry_log", Vector2.ZERO, 6)
	_load.visible = false
	add_child(_load)
	redraw_all()
	if working():
		_begin_work.call_deferred()

## The right picture on every plot
func redraw_all() -> void:
	for id in PLANS:
		if _pictures.has(id):
			_pictures[id].queue_free()
		var pic := "village_house_burnt"
		if built(id):
			pic = id + "_2"
		elif state().get("id", "") == id:
			var n := int(state()["stage"])
			pic = "%s_%d" % [id, n - 1] if n > 0 else ("" if working() else pic)
		if pic == "":
			_pictures.erase(id)
			continue
		var s := level._prop(pic, PLANS[id]["x"], 300.0)
		s.z_index = -6
		_pictures[id] = s
		if built(id) and Settings.lighting:
			for dx in ([-66, 48] if id == "tavern" else [-56, 58]):
				Lighting.add_light(s, Color(1.0, 0.78, 0.42), 0.55, 0.9, Vector2(dx, s.texture.get_height() * 0.5 - 52))

func choose(id: String) -> void:
	GameState.world["build"] = {"id": id, "stage": 0, "day": 0, "on": false}
	GameState.save_progress()
	changed.emit()

func lacks() -> Array:
	var c: Array = COSTS[int(state()["stage"])]
	return [maxi(0, c[0] - int(GameState.world["stone"])), maxi(0, c[1] - int(GameState.world["wood"]))]

## Pay for the stage and start the day's work
func start_stage() -> bool:
	var l := lacks()
	if l[0] + l[1] > 0:
		return false
	var c: Array = COSTS[int(state()["stage"])]
	GameState.world["stone"] = int(GameState.world["stone"]) - c[0]
	GameState.world["wood"] = int(GameState.world["wood"]) - c[1]
	state()["on"] = true
	GameState.save_progress()
	_begin_work()
	return true

func job_text() -> String:
	var n := int(state()["stage"])
	if done >= AMOUNT[n]:
		return tr("Now the hammer: come to the building")
	return tr(JOBS[n]) % [done, AMOUNT[n]]

func _begin_work() -> void:
	# the bear man does a part of it before you come
	done = 1 if BearFriend.step_of() >= 6 and int(state()["stage"]) > 0 else 0
	_carry = 0
	redraw_all()
	var x: float = PLANS[state()["id"]]["x"]
	match int(state()["stage"]):
		0:
			for i in 4:
				var r := Rubble.new()
				r.look = i % 3
				r.position = Vector2(x - 78.0 + i * 52.0, 301.0)
				r.cleared.connect(_one_done)
				level.add_child(r)
				_work.append(r)
		1:
			var pile := level._prop("log_pile", x + 180.0, 300.0)
			var spot := WorldSpot.make(Vector2(x + 180.0, 300.0), "[E] take a log", _take.bind("carry_log"), func(): return _carry == 0 and done < AMOUNT[1], 60.0)
			level.add_child(spot)
			_work.append_array([pile, spot])
		2:
			_scaffold(x)
			var pile := level._prop("carry_shingles", x + 180.0, 300.0)
			var spot := WorldSpot.make(Vector2(x + 180.0, 300.0), "[E] take the shingles", _take.bind("carry_shingles"), func(): return _carry == 0 and done < AMOUNT[2], 60.0)
			level.add_child(spot)
			_work.append_array([pile, spot])
	var h := WorldSpot.make(Vector2(x, 300.0), "[E] take the hammer", _hammer, func(): return done >= AMOUNT[int(state()["stage"])] and not _hammering, 150.0)
	level.add_child(h)
	_work.append(h)
	changed.emit()

func top_y() -> float:
	return 300.0 - (128.0 if state().get("id", "") == "house2" else 112.0)

func _scaffold(x: float) -> void:
	var before := level.get_child_count()
	var y := 300.0
	var side := 1.0
	while y - 56.0 > top_y() - 1.0:
		y -= 56.0
		CampProps.planks(level, x + (40.0 if side > 0 else -120.0), x + (120.0 if side > 0 else -40.0), y, 300.0)
		side = -side
	CampProps.planks(level, x - 60.0, x + 60.0, top_y() - 44.0, top_y())
	for i in range(before, level.get_child_count()):
		_work.append(level.get_child(i))

func _take(pic: String) -> void:
	var bear: bool = level.player.current_form.form_id == "bear"
	_carry = mini(2 if bear and pic == "carry_log" else 1, AMOUNT[int(state()["stage"])] - done)
	_load.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s.png" % pic)
	_load.visible = true
	AudioManager.play_sfx("human_pickup")

func _process(_delta: float) -> void:
	if _carry == 0:
		return
	var p := level.player
	_load.global_position = (p.global_position + Vector2(0, -34.0 + sin(Time.get_ticks_msec() * 0.012) * (1.0 if absf(p.velocity.x) > 20.0 else 0.0))).round()
	_load.scale = Vector2(1.0, 1.0 + 0.7 * (_carry - 1))
	if not working():
		_drop()
		return
	var x: float = PLANS[state()["id"]]["x"]
	var there := absf(p.global_position.x - x) < 70.0 and p.is_on_floor()
	if int(state()["stage"]) == 2:
		there = there and p.global_position.y < top_y() - 40.0
	if there:
		var n := _carry
		_drop()
		ParticleBurst.spawn_at(level, p.global_position, 8, Color("d9b27c"), Color("8a5a3a"), 30.0, 90.0, 0.4, 2, 200.0)
		AudioManager.play_sfx("step_heavy")
		for i in n:
			_one_done()

func _drop() -> void:
	_carry = 0
	_load.visible = false

func _one_done() -> void:
	done += 1
	level.player._show_feedback(tr(JOBS[int(state()["stage"])]) % [done, AMOUNT[int(state()["stage"])]], Color(1.0, 0.93, 0.7))
	changed.emit()

func _hammer() -> void:
	_hammering = true
	var p := level.player
	p.velocity = Vector2.ZERO
	if p.current_form.form_id != "human":
		p.request_transformation_by_id("human")
	var g := RhythmGame.play(level)
	g.struck.connect(func(q):
		p.restart_anim("gs_1", 0.35)
		p._anim_attack_name = "gs_1"
		p._anim_attack_timer = 0.35
		if q > 0:
			p.trigger_screen_shake(2.0 + q, 0.12)
			ParticleBurst.spawn_at(level, p.global_position + Vector2(p.facing_direction * 18.0, 14.0), 6, Color("ffe08a"), Color.WHITE, 40.0, 120.0, 0.3, 2, 200.0))
	var score: int = await g.finished
	_hammering = false
	_stage_done(score)

func _stage_done(score: int) -> void:
	for w in _work:
		if is_instance_valid(w):
			w.queue_free()
	_work.clear()
	_drop()
	var id := str(state()["id"])
	var x: float = PLANS[id]["x"]
	state()["stage"] = int(state()["stage"]) + 1
	state()["day"] = int(GameState.world["day"])
	state()["on"] = false
	done = 0
	var ready := int(state()["stage"]) >= 3
	if ready:
		GameState.world["built"].append(id)
		GameState.world["build"] = {}
	GameState.save_progress()
	redraw_all()
	# it stands up in a cloud of dust
	var pic: Sprite2D = _pictures[id]
	var y := pic.position.y
	var h := pic.texture.get_height() * 0.5
	pic.scale = Vector2(1.06, 0.72)
	pic.position.y = y + h * 0.28
	var tw := create_tween().set_parallel()
	tw.tween_property(pic, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pic, "position:y", y, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 7:
		ParticleBurst.spawn_at(level, Vector2(x - 90.0 + i * 30.0, 292.0), 8, Color(0.85, 0.78, 0.66), Color(0.95, 0.92, 0.85), 20.0, 80.0, 0.7, 4, -10.0)
	level.player.trigger_screen_shake(5.0, 0.35)
	AudioManager.play_sfx("wall_break")
	AudioManager.play_sfx("star")
	level.player._show_feedback(tr("Clean work!" if score >= RhythmGame.BEATS else "Done for today"), Color(0.75, 1.0, 0.7))
	changed.emit()
	if ready:
		finished_building.emit(id)


## Burnt beams to be broken up
class Rubble extends StaticBody2D:
	signal cleared()
	var look := 0
	var hp := 6
	var is_dead := false
	var _s: Sprite2D
	var _shake := 0.0

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 0
		z_index = -3
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(40, 30)
		cs.shape = r
		cs.position.y = -15
		add_child(cs)
		_s = CampProps.picture("rubble_%d" % look, Vector2(0, -15), 0)
		add_child(_s)

	func _process(delta: float) -> void:
		_shake = maxf(0.0, _shake - delta * 4.0)
		_s.position.x = roundf(sin(_shake * 30.0) * 2.0 * _shake)

	func take_damage(amount: int, _source: String) -> void:
		if is_dead:
			return
		var p := get_tree().get_first_node_in_group("player") as Player
		hp -= clampi(amount, 1, 3) * (3 if p and p.current_form.form_id == "bear" else 1)
		_shake = 1.0
		ParticleBurst.spawn_at(get_parent(), position + Vector2(0, -14), 7, Color("4a3a3a"), Color("e8783c"), 30.0, 120.0, 0.4, 2, 240.0)
		AudioManager.play_sfx("attack_hit", 0.15)
		if hp <= 0:
			is_dead = true
			AudioManager.play_sfx("wall_break")
			ParticleBurst.spawn_at(get_parent(), position + Vector2(0, -10), 16, Color("3a3036"), Color("6b5a5a"), 40.0, 160.0, 0.6, 3, 260.0)
			cleared.emit()
			queue_free()
