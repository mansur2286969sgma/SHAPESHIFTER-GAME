class_name EagleRun
extends StoryLevel

## The eagle against the clock: through all the rings of cloud, one after another.
## Every ring gives back the strength of the wings.

const RINGS := [[620, 160], [900, 60], [1180, -60], [1480, -20], [1760, 120], [2020, 210], [2300, 100], [2520, -90], [2760, -250], [3040, -330], [3340, -260], [3560, -90], [3800, 90], [4080, 190], [4380, 120], [4640, -30], [4900, -170], [5200, -120], [5480, 40]]
var _next := 0
var _rings: Array = []

func _setup() -> void:
	level_id = "run_eagle"
	stage = "run_eagle"
	time = "day"
	background = "heaven"
	biome = "heaven"
	level_end = 6200.0
	camera_top = -700
	camera_bottom = 460
	world_bottom = 520.0
	death_y = 640.0
	solids = [[Vector2(-60, -900), Vector2(0, 700), false], [Vector2(0, 300), Vector2(420, 364), false], [Vector2(5640, 200), Vector2(6200, 270), false], [Vector2(6200, -900), Vector2(6260, 700), false]]
	spawns = [Vector2(200, 270)]

func _decorate() -> void:
	for i in RINGS.size():
		var r := Ring.new()
		r.position = Vector2(RINGS[i][0], RINGS[i][1])
		add_child(r)
		_rings.append(r)
	for q in [["sky_pillar_0", 60, 300], ["sky_pillar_1", 380, 300], ["sky_pillar_0", 5700, 200], ["sky_pillar_0", 6100, 200]]:
		_prop(q[0], q[1], q[2])
	for x in range(700, 5600, 420):
		add_child(SkyIslands.Cloud.make(Vector2(x, 330 + (x * 7) % 90), int(x / 420.0) % 2))

func _begin() -> void:
	AudioManager.set_music_state("combat", "sky")
	player.free_switching = true
	player.apply_form(player.available_forms["bird"], false)
	_light()

func _light() -> void:
	for i in _rings.size():
		_rings[i].mode = 2 if i < _next else (1 if i == _next else 0)

func _after_fall() -> void:
	# back to the last ring he has flown through
	if _next > 0:
		player.global_position = Vector2(RINGS[_next - 1][0], RINGS[_next - 1][1])
	player.apply_form(player.available_forms["bird"], false)

func _tick(_delta: float) -> void:
	if _next < _rings.size():
		var d: Vector2 = player.global_position - _rings[_next].position
		if absf(d.x) < 26.0 and absf(d.y) < 52.0:
			_next += 1
			_rings[_next - 1].burst()
			player.flight_time_remaining = player.current_form.max_flight_time
			player.refill_air_actions()
			player.current_stamina = player.max_stamina
			_light()
	elif not finished:
		finished = true
		go_to_stage("demo_world")


class Ring extends Node2D:
	var mode := 0                  # 0 later, 1 this one, 2 done
	var _t := 0.0
	var _pop := 0.0

	func burst() -> void:
		_pop = 1.0
		AudioManager.play_sfx("star")
		ParticleBurst.spawn_at(get_parent(), global_position, 22, Color.WHITE, Color("ffe08a"), 60.0, 220.0, 0.7, 4, 0.0)

	func _process(delta: float) -> void:
		_t += delta
		_pop = maxf(0.0, _pop - delta * 2.0)
		queue_redraw()

	func _draw() -> void:
		var a: float = [0.45, 1.0, 0.0][mode] + _pop
		if a <= 0.0:
			return
		var k := 1.0 + _pop * 0.6 + (0.05 * sin(_t * 6.0) if mode == 1 else 0.0)
		for i in 16:
			var q := i / 16.0 * TAU + _t * 0.3
			var c := Vector2(cos(q) * 22.0, sin(q) * 48.0) * k
			draw_circle(c.round() + Vector2(1, 2), 8.0, Color(0.62, 0.74, 0.88, a * 0.8))
			draw_circle(c.round(), 7.0, Color(1, 1, 1, a) if mode != 1 else Color(1.0, 0.92, 0.66, a))
		if mode == 1:
			draw_colored_polygon(PackedVector2Array([Vector2(-8, -76), Vector2(8, -76), Vector2(0, -64 + sin(_t * 6.0) * 3.0)]), Color("ffd873"))
