class_name Chapter3Canopy
extends PathLevel

## Chapter 3: lost in the forest, the hero runs after a bandit scout. Up the slopes on his claws,
## through the crowns on vines. The scout keeps ahead till the end of the wood.

var _scout: AnimatedSprite2D
var _way: Array = []                # the scout runs along these points
var _at := 0
var _tips: Array = []
var _busy := false

func _setup() -> void:
	level_id = "chapter3_canopy"
	stage = "chapter3_canopy"
	time = "evening"
	camera_top = -1300
	camera_bottom = 470
	world_bottom = 900.0
	death_y = 1100.0
	solids.append([Vector2(-60, -1300), Vector2(0, 900), false])
	spawns = [Vector2(120, 270)]
	ground(560)
	_tip("A steep slope: just run up. The claws will hold.", 200.0)
	wall(150)
	ground(300)
	gap(150)
	ground(240, 20)
	wall(190)
	ground(260)
	checkpoint(180)
	# the crowns
	_tip("Jump onto the vine. Forward swings it, jump lets go.", 560.0)
	vine(150, -235, 190)
	vine(360, -235, 185)
	gap(520)
	ground(200, 30)
	bough(80, -20, 80, 1)
	bough(270, -70, 80, 1)
	bough(460, -40, 80, -1)
	gap(620)
	ground(240, 20)
	spring(50, 760)
	ground(330, -190)
	checkpoint(250)
	# shelves that break
	cliffs(-60, 640)
	crumbs([[90, -8], [220, -32], [350, -8], [480, -36]])
	gap(570)
	ground(220, 10)
	_tip("In the air, near a rock: [K] throws the rope.", 420.0)
	cliffs(-40, 560, -330)
	hook(165)
	gap(400)
	ground(200)
	wall(230)
	ground(300)
	checkpoint(220)
	# all together
	bough(150, -20, 90, 1)
	vine(345, -260, 190)
	vine(540, -260, 190)
	bough(690, -30, 80, 1)
	gap(850)
	ground(300, 40)
	ground(240, 60)
	ground(1000, 60)
	level_end = cx

func _tip(text: String, long: float) -> void:
	_tips.append([cx - 260.0, text, cx + long])

func ground(length: float, dy := 0.0) -> void:
	super.ground(length, dy)
	_way.append(Vector2(cx - length + 40.0, cy))
	_way.append(Vector2(cx - 30.0, cy))

func bough(dx: float, dy: float, w := 74.0, trunk := 1) -> void:
	super.bough(dx, dy, w, trunk)
	_way.append(Vector2(cx + dx + w * 0.5, cy + dy))

func _decorate() -> void:
	super._decorate()
	for x in range(300, int(level_end), 640):
		var y := _ground_at(x)
		if y < 9000.0:
			tall_tree(x, y)

func _ground_at(x: float) -> float:
	for s in solids:
		if x > s[0].x + 40.0 and x < s[1].x - 40.0 and not s[2] and s[0].y > camera_top + 10.0:
			return s[0].y
	return INF

func _begin() -> void:
	AudioManager.set_music_state("combat", "forest")
	_build_subtitles()
	_way.sort_custom(func(a, b): return a.x < b.x)
	_scout = AnimatedSprite2D.new()
	_scout.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_scout.z_index = -1
	_dress()
	add_child(_scout)
	_place_scout()

var _tall := 23.0
var _pace := 235.0

func _dress() -> void:
	_scout.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/rogue", Vector2i(64, 48), {"run": {"frames": 8, "fps": 14.0, "loop": true}, "idle": {"frames": 4, "fps": 5.0, "loop": true}})
	line("Catch me first!", Color(1.0, 0.7, 0.6))

func _after_fall() -> void:
	_place_scout()

func _place_scout() -> void:
	_at = 0
	while _at < _way.size() - 1 and _way[_at].x < player.global_position.x + 190.0:
		_at += 1
	_scout.position = _way[_at] - Vector2(0, _tall)
	_from = _scout.position

var _from := Vector2.ZERO

func _tick(delta: float) -> void:
	super._tick(delta)
	var x := player.global_position.x
	for t in _tips:
		if x > t[0] and x < t[2] and once(t[1]):
			var to: float = t[2]
			_hint(t[1], func(): return player.global_position.x > to)
	if x > level_end * 0.5 and stage == "chapter3_canopy" and once("half"):
		line("He's still there?!", Color(1.0, 0.7, 0.6))
	_run_scout(delta)
	if x > level_end - 420.0 and not _busy and player.is_on_floor():
		_caught()

func _run_scout(delta: float) -> void:
	if _busy:
		return
	var ahead := _scout.position.x - player.global_position.x
	if _at >= _way.size() - 1 or ahead > 330.0 or _scout.position.x > level_end - 330.0:
		_scout.play("idle")
		_scout.flip_h = ahead > 330.0
		return
	var to: Vector2 = _way[_at + 1] - Vector2(0, _tall)
	var v := _pace + clampf(170.0 - ahead, 0.0, 170.0) * 2.0
	_scout.flip_h = false
	_scout.play("run")
	_scout.position.x = minf(to.x, _scout.position.x + v * delta)
	var k := inverse_lerp(_from.x, to.x, _scout.position.x) if to.x > _from.x else 1.0
	# over gaps and up the slopes he goes in a leap
	var leap: float = absf(to.y - _from.y) * 0.25 + (46.0 if _ground_at((_from.x + to.x) * 0.5) == INF else 0.0)
	_scout.position.y = lerpf(_from.y, to.y, k) - sin(k * PI) * leap
	if k >= 1.0:
		_at += 1
		_from = to

func _caught() -> void:
	_busy = true
	finished = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	_clear_hints()
	if _sub_tween:
		_sub_tween.kill()
	_sub.modulate.a = 0.0
	_scout.position = Vector2(level_end - 330.0, cy - 23.0)
	_scout.play("idle")
	_scout.flip_h = true
	if clock:
		go_to_stage("")
		return
	await _wait(0.5)
	await DialogueBox.say(self, [
		["rogue", "Bandit", "All right, all right! Phew. Are you a goat?"],
		["hero", "Hero", "Where is the old warrior?"],
		["rogue", "Bandit", "Teaching ours to fight. That smoke, see? I never told you."],
	])
	PlayerInput.locked = true
	_scout.flip_h = false
	_scout.play("run")
	create_tween().tween_property(_scout, "position:x", level_end + 60.0, 1.1)
	await _wait(1.0)
	go_to_stage("chapter3_ambush")
