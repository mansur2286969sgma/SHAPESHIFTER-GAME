class_name ArenaRun
extends StoryLevel

## Four bosses of the story, one after another, with a breath between them.

const ORDER := ["Wizard", "Great Bear", "Commander", "Chief"]
var _i := -1
var _boss: StoryBoss
var _pause := 1.0

func _setup() -> void:
	level_id = "run_arena"
	stage = "run_arena"
	time = "evening"
	level_end = 1100.0
	solids = [[Vector2(-60, -500), Vector2(0, 520), false], [Vector2(0, 300), Vector2(1100, 720), false], [Vector2(1100, -500), Vector2(1160, 520), false]]
	spawns = [Vector2(200, 270)]

func _decorate() -> void:
	for spec in [[60.0, 1], [230.0, 0], [400.0, 2], [700.0, 0], [880.0, 1], [1040.0, 2]]:
		_prop("standing_stone_%d" % spec[1], spec[0], 300.0, spec[1] == 1)
	RockShelf.add(self, 250.0, 330.0, 216.0, 0, 300.0, "forest_evening")
	RockShelf.add(self, 770.0, 850.0, 216.0, 0, 300.0, "forest_evening")

func _after_fall() -> void:
	if _boss and is_instance_valid(_boss):
		_boss.hud_call("hide_boss_bar", [])
		_boss.queue_free()
	_boss = null
	_i -= 1
	_pause = 1.5

func _tick(delta: float) -> void:
	if _boss != null or finished:
		return
	_pause -= delta
	if _pause > 0.0:
		return
	_i += 1
	if _i >= ORDER.size():
		finished = true
		go_to_stage("demo_world")
		return
	match ORDER[_i]:
		"Wizard":
			_boss = WizardBoss.new()
			_boss.second_phase = true      # short, quick, without his bear
		"Great Bear": _boss = BearBoss.new()
		"Commander": _boss = CaptainBoss.new()
		_: _boss = ChiefBoss.new()
	_boss.arena_left = 40.0
	_boss.arena_right = 1060.0
	_boss.floor_y = 300.0
	var x := 860.0 if player.global_position.x < 550.0 else 240.0
	_boss.position = Vector2(x, 276.0)
	add_child(_boss)
	AudioManager.set_boss_music(true)
	if _boss is WizardBoss:
		_boss.begin()
	else:
		_boss.show_bar()
	_boss.beaten.connect(_down)

func _down(b: StoryBoss) -> void:
	player.heal_full()
	AudioManager.play_sfx("wall_break")
	ShockRing.spawn(self, b.global_position, Color(1.0, 0.85, 0.5), 120.0, 0.5, 4.0)
	ParticleBurst.spawn_at(self, b.global_position, 40, Color("c8b8a8"), Color.WHITE, 60.0, 240.0, 0.9, 4, 200.0)
	b.queue_free()
	_boss = null
	_pause = 1.6
