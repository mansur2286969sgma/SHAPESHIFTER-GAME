class_name ShowForest
extends ChaseLevel

## Part one: speed. A forest at night, no time to think.

var _wall_x := 0.0
var _hook_x := 0.0
var _root_x := 0.0

func _setup() -> void:
	level_id = "show_forest"
	stage = "show_forest"
	time = "night"
	camera_top = -900
	camera_bottom = 520
	world_bottom = 900.0
	death_y = 1100.0
	solids.append([Vector2(-60, -900), Vector2(0, 900), false])
	spawns = [Vector2(420, 270)]
	ground(1050)
	block(430, 40, 34)
	block(260, 46, 54)
	gap(190)
	ground(330, -20)
	gap(230)
	ground(300, 30)
	block(150, 50, 60)
	ground(260, -60)
	checkpoint(200)
	gap(560)                          # the ravine with vines
	cx -= 560.0
	vine(190, -250, 190)
	vine(410, -250, 180)
	cx += 560.0
	ground(420, 40)
	checkpoint(330)
	spring(60, 760)
	ground(360, -170)
	gap(250)
	ground(200, 20)
	cliffs(-60, 700)
	gap(640)                          # stones that break
	cx -= 640.0
	crumbs([[90, -8], [235, -34], [385, -6], [535, -40]])
	cx += 640.0
	ground(360, 40)
	block(180, 60, 50)
	ground(260, 60)
	ground(260, 60)
	ground(420, 40)
	checkpoint(340)
	_wall_x = cx
	wall(300)                         # the lynx
	ground(460)
	ground(240, 50)
	ground(240, 50)
	ground(520, 50)
	_root_x = cx - 180.0
	roots(180)
	gap(270)
	ground(300, -10)
	checkpoint(220)
	_hook_x = cx
	cliffs(-60, 660, -330)
	hook(170)
	hook(455)
	gap(640)                          # the rope and the rocks
	ground(300, 30)
	gap(230)
	ground(240, -40)
	gap(230)
	ground(900, -30)
	level_end = cx

func _begin() -> void:
	super._begin()
	AudioManager.set_music_state("combat", "forest")
	if spawn_index == 0:
		_intro.call_deferred()
	else:
		dark.on = true

func _intro() -> void:
	PlayerInput.locked = true
	dark.place(player.global_position.x - 700.0)
	player.story_anim = "kneel"
	await _wait(0.9)
	line("Just don't look back.", HER, 1.6)
	await _wait(1.3)
	player.story_anim = ""
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(7.0, 0.5)
	dark.on = true
	dark.place(player.global_position.x - 470.0)
	PlayerInput.locked = false
	_hint("Run! [Space] twice: a double jump. [K]: dash.", func(): return player.global_position.x > 1500.0, true)

func _tick(delta: float) -> void:
	super._tick(delta)
	var x := player.global_position.x
	if x > 2150.0 and once("fast"):
		line("You are fast.", VOICE)
	if x > _wall_x - 330.0 and once("wall"):
		line("All right. The other way, then.")
		_hint("[Animal1]: the lynx. Run straight up the slope.", func(): return player.global_position.x > _wall_x + 60.0, true)
	if x > _root_x - 260.0 and x < _root_x and once("roots"):
		_hint("[J]: claws tear the roots.", func(): return player.global_position.x > _root_x, true)
	if x > _hook_x - 300.0 and once("hook"):
		_hint("[Animal1] again: the girl. Jump, [K] near a rock: swing. [Space]: let go.", func(): return player.global_position.x > _hook_x + 600.0, true)
	if x > level_end - 700.0 and once("almost"):
		line("Faster. I like it.", VOICE)
	if x > level_end - 60.0 and not finished:
		finished = true
		go_to_stage("show_pass")
