class_name Encounter
extends Node2D

## A fight that closes the road with fire until it is won. Waves come one after another;
## the first one is already there, asleep, so the player sees the fight before it starts.

signal cleared()
signal started()
signal wave_started(index: int)

var left := 0.0
var right := 0.0
var floor_y := 300.0
## Array of waves, a wave is an array of [kind, x, y offset]
var waves: Array = []
var is_cleared := false
var running := false
var _wave := -1
var _alive: Array = []
var _walls: Array = []

func setup(l: float, r: float, y: float, w: Array) -> Encounter:
	left = l
	right = r
	floor_y = y
	waves = w
	return self

func _ready() -> void:
	if not is_cleared:
		_spawn(0, true)

func _physics_process(_delta: float) -> void:
	if is_cleared:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	if not running:
		if p.global_position.x > left + 26.0 and p.global_position.x < right:
			_start()
		return
	_alive = _alive.filter(func(f): return is_instance_valid(f) and not f.is_dead)
	if _alive.is_empty():
		if _wave + 1 < waves.size():
			_spawn(_wave + 1, false)
		else:
			_finish()

func _start() -> void:
	running = true
	_wall(left - 14.0)
	_wall(right + 14.0)
	for f in _alive:
		f.asleep = false
	started.emit()
	wave_started.emit(0)

func _spawn(index: int, sleeping: bool) -> void:
	_wave = index
	_alive.clear()
	for spec in waves[index]:
		var f := Foe.create(spec[0])
		f.position = Vector2(spec[1], floor_y - Foe.KINDS[spec[0]]["size"].y * 0.5 - 1.0 + (spec[2] if spec.size() > 2 else 0.0))
		f.asleep = sleeping
		add_child(f)
		_alive.append(f)
		if not sleeping:
			ParticleBurst.spawn_at(self, f.position, 8, Color(0.7, 0.6, 0.5), Color.WHITE, 30.0, 90.0, 0.35, 3, 80.0)
	if not sleeping:
		wave_started.emit(index)

func _wall(x: float) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 700)
	cs.shape = r
	b.add_child(cs)
	b.position = Vector2(x, floor_y - 350.0)
	var fire := FireFX.make(20.0, 74.0)
	fire.position = Vector2(0, 350)
	b.add_child(fire)
	add_child(b)
	_walls.append(b)

## Move the fire: the arena gets smaller
func set_bounds(l: float, r: float) -> void:
	left = l
	right = r
	if _walls.size() == 2:
		_walls[0].position.x = l - 14.0
		_walls[1].position.x = r + 14.0

func _drop_walls() -> void:
	for w in _walls:
		w.queue_free()
	_walls.clear()

func _finish() -> void:
	is_cleared = true
	running = false
	_drop_walls()
	AudioManager.play_sfx("star")
	cleared.emit()

## The hero fell: the fight starts over
func reset() -> void:
	if is_cleared:
		return
	running = false
	_drop_walls()
	for c in get_children():
		if c is Foe or c is FoeArrow:
			c.queue_free()
	_spawn(0, true)
