class_name SpiritTrial
extends PathLevel

## A trial of an animal: the hero is that animal from the first step and runs after its spirit.
## Whoever reaches the end keeps the animal for good (GameState.win_spirit). Started like a run
## from the board, so there is a clock, medals and a ghost of the best try.

var animal := "fox"
var words := ["", "", ""]            # at the start, half way, at the end
var _tips: Array = []
var _stations: Array = []
var _at := 0
var _ghost: AnimatedSprite2D
var _t := 0.0
var _hop := 1.0
var _from := Vector2.ZERO
var _waters: Array = []

func _frame(name: String) -> void:   # what every trial shares
	animal = name
	level_id = "trial_" + name
	stage = "trial_" + name
	lend = [name]
	solids.append([Vector2(-60, camera_top), Vector2(0, world_bottom), false])
	spawns = [Vector2(120, 270)]

func _end() -> void:
	station(-300.0, -30.0)
	level_end = cx
	solids.append([Vector2(cx, camera_top), Vector2(cx + 60, world_bottom), false])

## Where the spirit waits next: from the cursor
func station(dx: float, dy: float) -> void:
	_stations.append(Vector2(cx + dx, cy + dy))

func _tip(text: String, long := 300.0) -> void:
	_tips.append([cx - 230.0, text, cx + long])

# ------------------------------------------------------------------ pieces only the animals can use

## A hollow tree that has fallen over the way: only somebody small gets through it
func low(length: float) -> void:
	ground(length)
	var at := Vector2(cx - length, cy)
	things.append(func():
		var b := CampProps._body(Vector2(length, 32), false)
		b.position = at + Vector2(length * 0.5, -46.0)
		add_child(b)
		var x := 0.0
		while x < length:
			var w := minf(60.0, length - x)
			for front in [false, true]:
				var s := Sprite2D.new()
				s.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/hollow_%s_%d.png" % ["front" if front else "back", 0 if x == 0.0 else (2 if x + w >= length else 1)])
				s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				s.centered = false
				s.position = at + Vector2(x - 6.0, -66.0)
				s.z_index = 2 if front else -3
				add_child(s)
			x += w)

## A pool between two banks. The bed lies `depth` under the bank, the water a little under it.
func pool(width: float, depth: float) -> void:
	solids.append([Vector2(cx, cy + depth), Vector2(cx + width, world_bottom), false])
	var r := Rect2(cx, cy + 12.0, width, depth - 12.0)
	_waters.append(r)
	things.append(func(): fill(self, r))
	cx += width

## Water with its waves, weeds and corals
static func fill(level: Node, r: Rect2) -> void:
	var w := CampProps.picture("water_deep", r.get_center(), 2)
	w.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	w.region_enabled = true
	w.region_rect = Rect2(Vector2.ZERO, r.size)
	w.modulate = Color(0.45, 0.8, 0.9, 0.55)
	level.add_child(w)
	var fx := WaterSurfaceFX.new()
	fx.size = r.size
	fx.position = r.get_center()
	level.add_child(fx)
	fx.z_index = 3
	for i in int(r.size.x / 130.0):
		var weed := CampProps.picture("sea_weed" if i % 3 else "coral_%d" % (i % 2), Vector2.ZERO, -2)
		weed.position = Vector2(r.position.x + 60.0 + i * 130.0 + (i * 37) % 50, r.end.y - weed.texture.get_height() * 0.5 + 2.0)
		level.add_child(weed)

## A gate in the air that turns the hero into an animal
func gate(dx: float, dy: float, id: String) -> void:
	add_at(FormGate.make(id, Vector2.ZERO), cx + dx, cy + dy)

## A wall of rock across the pool that was laid last, with a window in it
func window(back: float, w: float, from: float, to: float, depth: float) -> void:
	reef(back, w, -36.0, from)
	reef(back, w, to, depth)
	var r := Rect2(cx - back - 4.0, cy + from - 6.0, w + 8.0, to - from + 12.0)
	things.append(func():
		CampProps.wall(self, "mine_wall", r, -4)
		get_child(get_child_count() - 1).modulate = Color(1.15, 0.8, 0.55))

## A rock in the pool that was laid last, from its bed up
func reef(back: float, w: float, from: float, to: float) -> void:
	solids.append([Vector2(cx - back, cy + from), Vector2(cx - back + w, cy + to), false])

func updraft(dx: float, w: float, h: float, bottom := 160.0) -> void:
	var z := UpdraftZone.new()
	z.zone_size = Vector2(w, h)
	z.rise_speed = 230.0
	add_at(z, cx + dx, cy + bottom - h * 0.5)

## Soft earth, w and h in blocks of 24
func dirt(back: float, w: int, h: int, up := 0.0) -> void:
	var f := DirtField.new()
	f.field_size = Vector2(w * 24, h * 24)
	add_at(f, cx - back + w * 12.0, cy - up - h * 12.0)

## A passage under the ground: floor and ceiling
func tunnel(length: float, room := 96.0, dy := 0.0) -> void:
	ground(length, dy)
	solids.append([Vector2(cx - length, camera_top), Vector2(cx, cy - room), false])

## The way goes down through a plug of earth into the next passage
func plug(drop := 192.0) -> void:
	solids.append([Vector2(cx, camera_top), Vector2(cx + 72.0, cy - 96.0), false])
	var f := DirtField.new()
	f.field_size = Vector2(72, 96)
	add_at(f, cx + 36.0, cy + 48.0)
	cy += drop
	solids.append([Vector2(cx, cy), Vector2(cx + 72.0, world_bottom), false])
	cx += 72.0

# ------------------------------------------------------------------ life

func _begin() -> void:
	AudioManager.set_music_state("combat", "caves" if biome == "caves" else "forest")
	_build_subtitles()
	player.swim.pools = _waters
	GameState.only_form = animal
	player.apply_form(player.available_forms[animal], false)
	_ghost = AnimatedSprite2D.new()
	var f: Resource = player.available_forms[animal]
	_ghost.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/" + animal, f.frame_size, f.animations)
	_ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	SpiritStone.light_up(_ghost)
	_ghost.z_index = 3
	_ghost.light_mask = 0
	add_child(_ghost)
	_ghost.position = _stations[0]
	_ghost.play("idle")
	if Settings.lighting:
		Lighting.add_light(_ghost, Color(0.45, 0.85, 1.0), 0.7, 0.8)
	line(words[0], Color("b8f0ff"), 3.0)

func _tick(delta: float) -> void:
	super._tick(delta)
	var x := player.global_position.x
	for t in _tips:
		if x > t[0] and x < t[2] and once(t[1]):
			var to: float = t[2]
			_hint(t[1], func(): return player.global_position.x > to)
	if x > level_end * 0.5 and once("half"):
		line(words[1], Color("b8f0ff"))
	_lead(delta)

## The spirit waits, and leaps on when the hero is near
func _lead(delta: float) -> void:
	_t += delta
	var to: Vector2 = _stations[_at]
	if _hop < 1.0:
		_hop = minf(1.0, _hop + delta * clampf(420.0 / maxf(60.0, _from.distance_to(to)), 1.0, 2.4))
		_ghost.position = _from.lerp(to, _hop) - Vector2(0, sin(_hop * PI) * 46.0)
		if Engine.get_physics_frames() % 3 == 0:
			ParticleBurst.spawn_at(self, _ghost.position, 2, Color("8fe8ff"), Color.WHITE, 5.0, 26.0, 0.6, 2, -20.0)
		if _hop >= 1.0:
			_ghost.play("idle" if animal != "fish" else "swim")
		if player.global_position.x < to.x - 170.0 or _at == _stations.size() - 1:
			return
	_ghost.position = to + Vector2(0, sin(_t * 3.0) * 2.0)
	_ghost.flip_h = player.global_position.x < to.x - 60.0 and _at > 0 and absf(player.global_position.x - to.x) > 200.0
	var near := player.global_position.distance_to(to)
	if _at == _stations.size() - 1:
		if (near < 46.0 or player.global_position.x > to.x - 20.0) and not finished:
			_win()
	elif near < 170.0 or player.global_position.x > to.x:
		_from = to
		_at += 1
		_hop = 0.0
		_ghost.flip_h = false
		_ghost.play({"squirrel": "glide", "mole": "dig", "fish": "swim", "fox": "dash"}.get(animal, "run"))

func _win() -> void:
	finished = true
	PlayerInput.locked = true
	player.velocity = Vector2.ZERO
	AudioManager.play_sfx("achievement")
	ShockRing.spawn(self, _ghost.position, Color("8fe8ff"), 130.0, 0.7, 5.0)
	ParticleBurst.spawn_at(self, _ghost.position, 60, Color("8fe8ff"), Color.WHITE, 40.0, 220.0, 1.2, 3, -30.0)
	line(words[2], Color("b8f0ff"), 2.0)
	var tw := create_tween()
	tw.tween_property(_ghost, "position", player.global_position, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_ghost, "modulate:a", 0.0, 0.5)
	await _wait(1.8)
	go_to_stage("demo_world")
