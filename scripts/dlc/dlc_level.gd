class_name DlcLevel
extends SpiritTrial

## A part of "Heart of Stone": a way laid like the trials (so all their pieces can be used), with
## the people of the necromancer on it, the fist of the giant that comes down from above, and a
## seal at the end.

const DEEP := Color("c98aff")          # the voice of the giant and of its master

var next := ""
var _bands: Array = []                 # [x, [[kind, dx], ...], y]
var _far_giant: FarGiant
var seal: SummonSeal

func _part(id: String) -> void:
	level_id = id
	stage = id
	solids.append([Vector2(-60, camera_top), Vector2(0, world_bottom), false])
	spawns = [Vector2(120, 270)]

func _close_end() -> void:
	level_end = cx
	solids.append([Vector2(cx, camera_top), Vector2(cx + 60, world_bottom), false])

## People of the necromancer; dx from the cursor back
func band(back: float, kinds: Array) -> void:
	var list: Array = []
	for i in kinds.size():
		list.append([kinds[i], i * 52.0])
	_bands.append([cx - back, list, cy])

## The giant strikes at this place when somebody runs over it
func slam(back: float) -> void:
	var s := StoneSlam.new()
	s.ground = cy
	add_at(s, cx - back, cy)

func seal_here(back: float) -> void:
	var s := SummonSeal.new()
	s.level = self
	seal = s
	add_at(s, cx - back, cy)

func _begin() -> void:
	_build_subtitles()
	player.swim.pools = _waters
	var d := Dlc.data()
	for i in Dlc.PARTS.size():
		if Dlc.PARTS[i][0] == stage and i > int(d["step"]):
			d["step"] = i
			GameState.save_progress()
	_bands = _bands.filter(func(b): return b[0] > spawns[spawn_index].x)      # those before the checkpoint are beaten
	if seal:
		seal.broken.connect(_seal_broken)
	if player.body.part_in("arms") == null or player.body.part_in("arms").id != "tiger_claws":
		_hint("Steep slopes need the tiger claws: put them on in the body menu.", func(): return false)
	_story()

func _story() -> void: pass

func _tick(delta: float) -> void:
	# like PathLevel, without the spirit of a trial
	var at := player.global_position
	for q in pits:
		if at.x > q[0] and at.x < q[1] and at.y > q[2]:
			_slip(Vector2(q[0] - 46.0, q[2] - 190.0))
			break
	if _far:
		var k := 0.0
		for h in highs:
			k = maxf(k, 1.0 - clampf(maxf(h[0] - 260.0 - at.x, at.x - h[1] - 160.0) / 260.0, 0.0, 1.0))
		_far.set_alpha(move_toward(_far.alpha, k, delta * 1.5))
	for t in _tips:
		if at.x > t[0] and at.x < t[2] and once(t[1]):
			var to: float = t[2]
			_hint(t[1], func(): return player.global_position.x > to)
	for i in range(_bands.size() - 1, -1, -1):
		if at.x > _bands[i][0] - 300.0:
			for f in _bands[i][1]:
				foe(f[0], _bands[i][0] + f[1], _bands[i][2])
			_bands.remove_at(i)

func foe(kind: String, x: float, ground_at: float, hunter := false) -> Foe:
	var f := Foe.create(kind)
	f.cult = true
	f.hunter = hunter
	f.position = Vector2(x, ground_at - Foe.KINDS[kind]["size"].y * 0.5 - 1.0)
	add_child(f)
	return f

func _seal_broken() -> void:
	finished = true
	for f in get_tree().get_nodes_in_group("foes"):
		if f is Foe and not f.is_dead:
			f.take_damage(99, "seal")
	player.story_safe = true
	player.trigger_screen_shake(12.0, 0.9)
	AudioManager.play_sfx("yeti_roar")
	await _wait(2.6)
	PlayerInput.locked = false
	go_to_stage(next)


## The heart of a seal: strike it. Its people come running when it cries.
class SummonSeal extends StaticBody2D:
	signal broken()
	var level: DlcLevel
	var hp := 14
	var enemy_size := Vector2(56, 90)
	var is_dead := false
	var waves := [["rogue", "rogue"], ["archer", "rogue", "brute"]]
	var _s: Sprite2D
	var _t := 0.0
	var _hit := 0.0

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 0
		add_to_group("enemies")
		z_index = -1
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = enemy_size
		cs.shape = r
		cs.position.y = -enemy_size.y * 0.5
		add_child(cs)
		_s = Sprite2D.new()
		_s.texture = StoryLevel.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/seal.png")
		_s.hframes = 3
		_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_s.position.y = -50.0
		add_child(_s)
		if Settings.lighting:
			Lighting.add_light(self, Color(0.7, 0.36, 1.0), 1.0, 1.3, Vector2(0, -50))

	func _process(delta: float) -> void:
		_t += delta
		_hit = maxf(0.0, _hit - delta)
		_s.offset.x = randf_range(-2, 2) if _hit > 0.0 else 0.0
		_s.modulate = Color(2.4, 2.0, 2.6) if _hit > 0.1 else (Color.WHITE if is_dead else Color.WHITE * (1.0 + 0.12 * sin(_t * 3.0)))
		_s.modulate.a = 1.0

	func take_damage(amount: int, _source: String) -> void:
		if is_dead:
			return
		var guards := get_tree().get_nodes_in_group("foes").filter(func(f): return f is Foe and not f.is_dead and absf(f.global_position.x - global_position.x) < 420.0)
		if hp <= 7 and not guards.is_empty():
			AudioManager.play_sfx("worm_clang", 0.1)
			level.player._show_feedback(tr("They feed it. First them!"), Color("c98aff"))
			return
		_hit = 0.16
		hp -= clampi(amount, 1, 4)
		AudioManager.play_sfx("ice_break")
		ParticleBurst.spawn_at(level, global_position + Vector2(0, -50), 10, Color("b45cff"), Color("f6e2ff"), 40.0, 170.0, 0.6, 3, 200.0)
		if hp <= 10 and waves.size() == 2 or hp <= 7 and waves.size() == 1:
			hp = maxi(hp, 7 if waves.size() == 2 else 6)
			_s.frame = 1
			var list: Array = waves.pop_front()
			level.player.trigger_screen_shake(6.0, 0.4)
			for i in list.size():
				var side := -1.0 if i % 2 else 1.0
				var x := clampf(global_position.x + side * (150.0 + i * 30.0), 40.0, level.level_end - 40.0)
				ParticleBurst.spawn_at(level, Vector2(x, global_position.y - 20.0), 20, Color("6a2fa0"), Color("b45cff"), 20.0, 120.0, 0.7, 3, -40.0)
				level.foe.call_deferred(list[i], x, global_position.y, true)
		if hp <= 0:
			is_dead = true
			collision_layer = 0
			_s.frame = 2
			AudioManager.play_sfx("wall_break")
			ShockRing.spawn(level, global_position + Vector2(0, -50), Color("b45cff"), 190.0, 0.8, 6.0)
			ParticleBurst.spawn_at(level, global_position + Vector2(0, -50), 60, Color("b45cff"), Color.WHITE, 60.0, 300.0, 1.2, 4, 160.0)
			broken.emit()


## The fist of the giant comes down on whoever runs here
class StoneSlam extends Node2D:
	var ground := 300.0
	var _st := 0
	var _t := 0.0
	var _s: Sprite2D
	var _hit := false

	func _ready() -> void:
		z_index = 3
		_s = Sprite2D.new()
		_s.texture = StoryLevel.SpriteLoaderClass.load_texture_safe("res://assets/sprites/enemies/giant/fist.png")
		_s.hframes = 3
		_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_s.position.y = -520.0
		add_child(_s)

	func _physics_process(delta: float) -> void:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p == null:
			return
		_t -= delta
		var dx := position.x - p.global_position.x
		match _st:
			0:
				_s.position.y = -520.0
				if _t <= 0.0 and dx < 190.0 and dx > -40.0 and absf(p.global_position.y - ground) < 260.0:
					_st = 1
					_t = 0.62
					_hit = false
					AudioManager.play_sfx("bear_push")
			1:
				_s.position = Vector2(randf_range(-2, 2), lerpf(-330.0, -400.0, _t / 0.62))
				if _t <= 0.0:
					_st = 2
			2:
				_s.position.x = 0.0
				_s.position.y = minf(-50.0, _s.position.y + 1500.0 * delta)
				if not _hit and absf(dx) < 74.0 and p.global_position.y > position.y + _s.position.y - 30.0 and p.global_position.y < ground + 10.0:
					_hit = true
					p.take_enemy_hit(1, position + Vector2(0, -40), "Stone fist", null)
				if _s.position.y >= -50.0:
					_st = 3
					_t = 0.9
					AudioManager.play_sfx("bear_smash")
					AudioManager.play_sfx("wall_break")
					p.trigger_screen_shake(9.0, 0.35)
					ParticleBurst.spawn_at(get_parent(), position, 34, Color("9c98ab"), Color("b45cff"), 60.0, 240.0, 0.8, 4, 400.0, Vector2.UP, 120.0)
			3:
				if _t <= 0.0:
					_st = 4
			4:
				_s.position.y -= 520.0 * delta
				if _s.position.y < -520.0:
					_st = 0
					_t = 1.0
		queue_redraw()

	func _draw() -> void:
		if _st == 1 or _st == 2:
			var k := 1.0 - clampf(_t / 0.62, 0.0, 1.0)
			draw_rect(Rect2(-62.0 * k, -4, 124.0 * k, 5), Color(0.1, 0.05, 0.15, 0.55))
			draw_rect(Rect2(-62.0, -2, 124.0, 2), Color(0.71, 0.36, 1.0, 0.35 + 0.4 * k))


## The giant walks behind the forest, as high as the sky
class FarGiant extends Node2D:
	var level: DlcLevel
	var x := 215.0                     # on the screen, from its middle
	var _t := 0.0
	var _b: Sprite2D
	var _h: Sprite2D

	func _ready() -> void:
		z_index = -9
		_b = _sprite("body", 1)
		_h = _sprite("head", 4)
		_h.position = Vector2(0, -110)
		modulate = Color(0.32, 0.28, 0.46)
		light_mask = 0
		scale = Vector2(0.85, 0.85)

	func _sprite(id: String, frames: int) -> Sprite2D:
		var s := Sprite2D.new()
		s.texture = StoryLevel.SpriteLoaderClass.load_texture_safe("res://assets/sprites/enemies/giant/%s.png" % id)
		s.hframes = frames
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.light_mask = 0
		add_child(s)
		return s

	func _draw() -> void:              # it goes on far below
		draw_colored_polygon(PackedVector2Array([Vector2(-170, 90), Vector2(170, 90), Vector2(230, 900), Vector2(-230, 900)]), Color(0.16, 0.13, 0.22))

	func _process(delta: float) -> void:
		_t += delta
		var c := level.player.camera.get_screen_center_position()
		var step := absf(sin(_t * 1.1))
		global_position = Vector2(c.x + x + sin(_t * 0.55) * 26.0, c.y + 30.0 - step * 9.0)
		_h.position.x = sin(_t * 0.55 + 0.6) * 6.0
