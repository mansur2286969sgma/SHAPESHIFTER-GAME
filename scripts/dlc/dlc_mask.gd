class_name DlcMask
extends DlcLevel

## The last stairs, the last fight, and a mask with nobody under it.

const L := 1500.0
const R := 2240.0

var boss: WizardBoss
var _state := 0

func _setup() -> void:
	time = "evening"
	biome = "peak"
	background = "mountains"
	camera_top = -1400
	camera_bottom = 470
	world_bottom = 900.0
	death_y = 1100.0
	next = "demo_world"
	_part("dlc_mask")
	ground(480)
	band(120, ["archer", "rogue"])
	wall(170)
	ground(260)
	gap(170)
	ground(360, 10)
	band(150, ["brute", "archer"])
	ground(1400)
	spawns.append(Vector2(L - 70.0, cy - 30.0))
	_close_end()

func _decorate() -> void:
	super._decorate()
	for x in [L - 40.0, L + 170.0, L + 380.0, R - 160.0, R + 40.0]:
		var s := _prop("sky_pillar_%d" % (int(x / 10.0) % 2), x, cy)
		s.modulate = Color(0.9, 0.72, 0.8)
	AmbientFX.add_to(self, "snow", 30)

func _story() -> void:
	AudioManager.set_music_state("exploration", "sky")
	if spawn_index == 0:
		line("Enough walking away.", HER, 2.4)

func _tick(delta: float) -> void:
	super._tick(delta)
	if _state == 0 and player.global_position.x > L + 60.0 and player.is_on_floor():
		_state = 1
		_meet()

func _meet() -> void:
	player.velocity = Vector2.ZERO
	_put()
	if once("talk"):
		await DialogueBox.say(self, [
			["necromancer", "Necromancer", "I am tired, boy. You can't imagine how tired."],
			["hero", "Hero", "Take off the mask and say it to me."],
			["necromancer", "Necromancer", "The mask? The mask is all there is."],
		])
	PlayerInput.locked = false
	_state = 2
	AudioManager.set_boss_music(true)
	boss.begin()

func _put() -> void:
	boss = WizardBoss.new()
	boss.folder = "necromancer"
	boss.title = "Necromancer"
	boss.strength = 72
	boss.second_phase = true
	boss.arena_left = L
	boss.arena_right = R
	boss.floor_y = cy
	boss.position = Vector2(L + 420.0, cy - 23.0)
	add_child(boss)
	boss.beaten.connect(_beaten)

func _after_fall() -> void:
	if boss and is_instance_valid(boss):
		boss.hud_call("hide_boss_bar", [])
		boss.queue_free()
	for g in get_tree().get_nodes_in_group("boss_projectiles"):
		g.queue_free()
	_state = 0

func _beaten(_b: StoryBoss) -> void:
	_state = 3
	finished = true
	PlayerInput.locked = true
	player.velocity.x = 0.0
	player.story_safe = true
	AudioManager.set_boss_music(false)
	for g in get_tree().get_nodes_in_group("boss_projectiles"):
		g.queue_free()
	boss.modulate.a = 1.0
	boss.play("kneel" if boss.sprite.sprite_frames.has_animation("kneel") else "hurt")
	var at := Vector2(boss.position.x, cy)
	create_tween().tween_property(boss, "position:y", cy - 23.0, 0.3)
	await _wait(1.2)
	await DialogueBox.say(self, [["necromancer", "Necromancer", "Tell him... the red one... that I tried."]])
	PlayerInput.locked = true
	# the cloak falls, and there is nobody in it
	ParticleBurst.spawn_at(self, at + Vector2(0, -24), 50, Color("23202e"), Color("6ac8ff"), 10.0, 90.0, 1.4, 4, -30.0)
	AudioManager.play_sfx("shadow_shift")
	await create_tween().tween_property(boss, "modulate:a", 0.0, 0.8).finished
	boss.queue_free()
	var m := CampProps.picture("necro_mask", at + Vector2(0, -60), 2)
	add_child(m)
	var tw := create_tween()
	tw.tween_property(m, "position:y", cy - 12.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "rotation", 0.5, 0.45)
	await tw.finished
	AudioManager.play_sfx("human_pickup")
	await _wait(1.3)
	await DialogueBox.say(self, [
		["hero", "Hero", "It's warm. And there's nobody under it."],
		["hero", "Hero", "Was that him? Or his right hand? They all wear the same one."],
	])
	PlayerInput.locked = true
	Dlc.data()["done"] = true
	GameState.unlock_achievement("heart_of_stone")
	GameState.set_story_stage("demo_world")
	await _last_scene()

## Somewhere else: a table, a lamp, and one more mask
func _last_scene() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 51
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.025, 0.05, 0.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	await create_tween().tween_property(bg, "color:a", 1.0, 1.4).finished
	var row: Array = []
	for i in 5:
		var m := Sprite2D.new()
		m.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/necro_mask.png")
		m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		m.scale = Vector2(2, 2)
		m.position = Vector2(110 + i * 65, 120)
		m.modulate = Color(0.5, 0.48, 0.6, 0.0)
		layer.add_child(m)
		row.append(m)
		create_tween().tween_property(m, "modulate:a", 1.0, 0.8).set_delay(i * 0.25)
	var text := GamePopup.label("", 12, Color("b8c8e8"))
	text.position = Vector2(40, 180)
	text.size = Vector2(400, 40)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(text)
	await _wait(2.4)
	text.text = "\"One is gone. It doesn't matter.\""
	await _wait(2.4)
	# a hand takes the third one
	AudioManager.play_sfx("human_pickup")
	create_tween().tween_property(row[2], "position:y", 60.0, 0.9).set_trans(Tween.TRANS_SINE)
	await create_tween().tween_property(row[2], "modulate", Color(1.2, 1.1, 1.3, 1.0), 0.9).finished
	text.text = "\"Friend, are you coming? The fire's going out.\""
	await _wait(3.0)
	for n in row:
		create_tween().tween_property(n, "modulate:a", 0.0, 0.7)
	text.text = ""
	await _wait(1.0)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	layer.add_child(vb)
	for spec in [["Heart of Stone", 24, Color("c98aff")], ["The end?", 12, Color(0.9, 0.86, 0.95)]]:
		var l := GamePopup.label(spec[0], spec[1], spec[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
	var first: Button = null
	for spec in [["Back to the village", GameState.story_scene("demo_world")], ["Main Menu", GameState.TEST_SCENE if GameState.test_mode else GameState.MAIN_MENU_SCENE]]:
		var target: String = spec[1]
		var b := GamePopup.button(spec[0], func():
			PlayerInput.locked = false
			SceneLoader.change_scene(target))
		b.custom_minimum_size = Vector2(150, 18)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(b)
		if first == null:
			first = b
	first.grab_focus()
