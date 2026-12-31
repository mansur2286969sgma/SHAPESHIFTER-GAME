class_name DlcGiant
extends DlcLevel

## The giant without its seals. It can be hurt now.

const W := 900.0

var boss: StoneGiant
var _busy := true

func _setup() -> void:
	level_id = "dlc_giant"
	stage = "dlc_giant"
	time = "night"
	biome = "peak"
	background = "mountains"
	level_end = W
	camera_top = 0
	camera_bottom = 372
	next = "dlc_mask"
	solids = [[Vector2(-60, -500), Vector2(0, 700), false], [Vector2(0, 300), Vector2(W, 720), false], [Vector2(W, -500), Vector2(W + 60, 700), false]]
	spawns = [Vector2(240, 270)]

func _decorate() -> void:
	super._decorate()
	AmbientFX.add_to(self, "snow", 40)
	RockShelf.add(self, 150.0, 244.0, 214.0, 0, 300.0, "peak")
	RockShelf.add(self, W - 244.0, W - 150.0, 214.0, 0, 300.0, "peak")

func _story() -> void:
	await _wait(0.4)
	if once("start") and not GameState.has_meta("giant_seen"):
		GameState.set_meta("giant_seen", true)
		await DialogueBox.say(self, [
			["hero", "Hero", "No more seals. Come out."],
			["necromancer", "Necromancer", "You don't understand. It was alone in the mountain for ten thousand years. I only woke it up."],
			["hero", "Hero", "And did you ask it?"],
		])
	_put()

func _put() -> void:
	_busy = true
	if boss and is_instance_valid(boss):
		boss.clear()
		boss.hud_call("hide_boss_bar", [])
		boss.queue_free()
	for n in get_children():
		if n is StoneGiant.Crystal or n is GolemBoss.Wave:
			n.queue_free()
	boss = StoneGiant.new()
	boss.arena_left = 0.0
	boss.arena_right = W
	boss.floor_y = 300.0
	boss.position = Vector2(W * 0.5, 400.0)
	add_child(boss)
	boss.beaten.connect(_down)
	boss.part_changed.connect(_part_two)
	AudioManager.set_boss_music(true)
	boss.rise()
	_busy = false
	_hint("Break a fist, and it will bow its head.", func(): return boss.state == StoneGiant.S.OPEN)

func _part_two(part: int) -> void:
	line(["", "", "...it... hurts...", "...let... me... sleep..."][part], DEEP, 2.2)

func _after_fall() -> void:
	_put()

func _down(_b: StoryBoss) -> void:
	_busy = true
	finished = true
	player.story_safe = true
	AudioManager.set_boss_music(false)
	line("...thank... you...", DEEP, 3.0)
	await boss.fall_apart()
	await _wait(1.0)
	await DialogueBox.say(self, [
		["hero", "Hero", "It said thank you."],
		["hero", "Hero", "And he fell with it. No. There he goes, up the stairs. He always walks away."],
	])
	PlayerInput.locked = false
	go_to_stage(next)
