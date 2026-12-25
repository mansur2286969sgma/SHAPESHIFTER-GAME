class_name Chapter3End
extends StoryLevel

## The evening after the training. Everybody is at the fire. Then ash begins to fall like snow,
## and something huge crosses the sky. End of the demo.
## Coming back later (stage "demo_end") it is simply a quiet evening in the village.

var _people := {}
var _ash: _Ash
var _fire_fx: FireFX
var _after := false

func _setup() -> void:
	level_id = "chapter3_end"
	stage = "chapter3_end"
	time = "evening"
	level_end = 1500.0
	solids = [
		[Vector2(-60, -500), Vector2(0, 380), false],
		[Vector2(0, 300), Vector2(1500, 380), false],
		[Vector2(1500, -500), Vector2(1560, 380), false],
	]
	spawns = [Vector2(800, 270)]
	if GameState.story_stage == "demo_end":
		stage = "demo_end"
		_after = true

func _build_checkpoints() -> void: pass

func _decorate() -> void:
	_prop("village_house", 420.0, 300.0).z_index = -6
	_prop("village_house_burnt", 180.0, 300.0)
	for t in [["tent_home_0", 620.0, false], ["tent_home_1", 1010.0, true], ["tent_home_0", 1130.0, false], ["tent_home_1", 1400.0, true]]:
		_prop(t[0], t[1], 300.0, t[2])
	for q in [["log_pile", 310.0], ["washing", 1250.0], ["barrel", 540.0], ["barrel", 1070.0], ["camp_table", 700.0]]:
		_prop(q[0], q[1], 300.0)
	for x in [350.0, 960.0, 1330.0]:
		CampProps.lantern(self, x, 300.0)
	_prop("camp_pot", 850.0, 300.0).z_index = -3
	_fire_fx = _fire(850.0, 300.0, 18.0, 16.0)
	var spots := {"guide": [760.0, "sit", false, 307.0], "woman": [722.0, "idle", false, 300.0], "trainer": [900.0, "idle", true, 300.0],
		"daughter": [934.0, "sit", true, 307.0], "wizard_free": [985.0, "sit", true, 307.0], "bear_man": [1030.0, "idle", true, 300.0], "villager": [672.0, "idle", false, 300.0]}
	for id in spots:
		var s: Array = spots[id]
		_people[id] = _person(id, s[0], s[3], s[1])
		_people[id].flip_h = s[2]
	var cat := AnimatedSprite2D.new()
	cat.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/cat", Vector2i(32, 26), {"sit": {"frames": 4, "fps": 2.0, "loop": true}})
	cat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cat.position = Vector2(878, 288)
	cat.flip_h = true
	cat.play("sit")
	add_child(cat)
	_people["cat"] = cat

func _begin() -> void:
	AudioManager.set_music_state("village")
	_ash = _Ash.new()
	add_child(_ash)
	if _after:
		_free_evening()
	else:
		_scene.call_deferred()

func _free_evening() -> void:
	PlayerInput.locked = false
	var talks := {
		"trainer": [["trainer", "Old Warrior", "Rest. The next road will be longer."]],
		"daughter": [["daughter", "Warrior's Daughter", "Father smiled today. I'd forgotten he could."]],
		"guide": [["guide", "Guide", "I've seen that shadow twice in my life. Both times I was lucky."]],
		"bear_man": [["bear_man", "Bear Man", "Mine hasn't lain down yet. But it listens."]],
		"wizard_free": [["wizard_free", "Wizard", "Ash... Where do I know that smell from?"]],
		"woman": [["woman", "Townswoman", "Eat while it's hot, dragon or no dragon."]],
	}
	for id in talks:
		add_child(StoryTalk.make(self, _people[id], [talks[id]]))
	_hint("The story goes on in the full game. Thank you for playing!", func(): return absf(player.global_position.x - 800.0) > 260.0)

func _scene() -> void:
	PlayerInput.locked = true
	player.facing_direction = 1.0
	player.update_facing_visuals()
	player.story_anim = "kneel"
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	var veil := ColorRect.new()
	veil.color = Color(1.0, 0.95, 0.86)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(veil)
	await _wait(0.6)
	await create_tween().tween_property(veil, "color:a", 0.0, 2.0).finished
	layer.queue_free()
	_people["trainer"].play("talk")
	await DialogueBox.say(self, [["trainer", "Old Warrior", "You sat there till evening. Well?"]])
	PlayerInput.locked = true
	player.story_anim = ""
	_people["trainer"].play("idle")
	await _wait(0.4)
	await DialogueBox.say(self, [
		["hero", "Hero", "It lay down next to me."],
		["bear_man", "Bear Man", "Just... lay down?"],
		["hero", "Hero", "It was tired of being afraid too."],
		["trainer", "Old Warrior", "The king's guard needed a year for that. Don't let it go to your head."],
		["daughter", "Warrior's Daughter", "Father, that was a compliment. Write down the date."],
		["woman", "Townswoman", "Sit down, all of you! The soup is getting cold."],
	])
	PlayerInput.locked = true
	await _wait(1.6)
	# ash
	_ash.on = true
	AudioManager.set_music_state("exploration", "caves")
	await _wait(2.2)
	await DialogueBox.say(self, [
		["guide", "Guide", "Snow? In summer?"],
		["wizard_free", "Wizard", "It's not snow... It's ash."],
	])
	PlayerInput.locked = true
	await _wait(0.5)
	await _dragon()
	# the marks answer
	for id in ["bear_man", "cat"]:
		_glow_mark(_people[id].position + Vector2(0, -8))
	_glow_mark(player.global_position + Vector2(0, -12))
	AudioManager.play_sfx("transform_first")
	await _wait(1.6)
	await DialogueBox.say(self, [
		["hero", "Hero", "My mark is burning..."],
		["bear_man", "Bear Man", "Mine too. It's... calling us."],
	])
	PlayerInput.locked = true
	await _wait(0.5)
	_the_end()

func _glow_mark(at: Vector2) -> void:
	for i in 3:
		ShockRing.spawn(self, at, Color(0.5, 0.95, 1.0), 26.0 + i * 14.0, 0.7 + i * 0.25, 2.0)
	ParticleBurst.spawn_at(self, at, 16, Color(0.5, 0.95, 1.0), Color.WHITE, 15.0, 70.0, 0.9, 3, -40.0)

## A shadow over the village, wind, the fire goes out
func _dragon() -> void:
	var d := AnimatedSprite2D.new()
	d.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/objects", Vector2i(200, 200), {"dragon": {"frames": 8, "fps": 9.0, "loop": true}})
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	d.modulate = Color(0.16, 0.08, 0.2)
	d.z_index = -8
	d.position = Vector2(player.global_position.x - 470.0, 130)
	add_child(d)
	d.play("dragon")
	var dark := CanvasLayer.new()
	dark.layer = 3
	add_child(dark)
	var r := ColorRect.new()
	r.color = Color(0.05, 0.02, 0.1, 0.0)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.add_child(r)
	AudioManager.play_sfx("yeti_roar")
	var tw := create_tween()
	tw.tween_property(d, "position", Vector2(player.global_position.x + 480.0, 90), 5.0)
	tw.parallel().tween_property(r, "color:a", 0.5, 1.8)
	await _wait(1.9)
	player.trigger_screen_shake(7.0, 1.0)
	_ash.wind = 260.0
	if is_instance_valid(_fire_fx):
		_fire_fx.queue_free()
		var s := SmokeFX.new()
		s.position = Vector2(850, 292)
		add_child(s)
	for id in _people:
		if id != "cat" and _people[id].sprite_frames.has_animation("kneel"):
			_people[id].play("kneel")
	await _wait(2.2)
	create_tween().tween_property(r, "color:a", 0.18, 1.0)
	await tw.finished
	_ash.wind = 30.0
	d.queue_free()
	for id in _people:
		if id != "cat" and _people[id].animation == &"kneel":
			_people[id].play("idle")
	await _wait(0.6)

func _the_end() -> void:
	finished = true
	PlayerInput.locked = true
	GameState.set_story_stage("demo_end")
	AudioManager.play_sfx("level_complete")
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color(0.02, 0.02, 0.04, 0.0)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 7)
	layer.add_child(vb)
	var sec := int(GameState.stat("play_time"))
	var rows := [
		[tr("END OF THE DEMO"), 24, Color(1.0, 0.86, 0.5)],
		[tr("Somewhere behind the ash, someone is waiting for the marked ones."), 12, Color(0.86, 0.84, 0.92)],
		["", 8, Color.WHITE],
		[tr("Time played: %d min") % maxi(1, sec / 60) + "     " + tr("Enemies beaten: %d") % int(GameState.stat("enemies")) + "     " + tr("Falls: %d") % int(GameState.stat("falls")), 12, Color(0.7, 0.85, 0.8)],
		["", 8, Color.WHITE],
		[tr("Thank you for playing!"), 12, Color(1.0, 0.95, 0.8)],
	]
	var fade: Array = []
	for spec in rows:
		var l := GamePopup.label(spec[0], spec[1], spec[2])
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.modulate.a = 0.0
		vb.add_child(l)
		fade.append(l)
	var b := GamePopup.button("Main Menu", func(): SceneLoader.change_scene(GameState.TEST_SCENE if GameState.test_mode else GameState.MAIN_MENU_SCENE))
	b.custom_minimum_size = Vector2(110, 18)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.modulate.a = 0.0
	vb.add_child(b)
	fade.append(b)
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 1.6)
	for f in fade:
		tw.tween_property(f, "modulate:a", 1.0, 0.45)
	tw.tween_callback(b.grab_focus)

## Flakes of ash over the whole view
class _Ash extends Node2D:
	var on := false
	var wind := 14.0
	var _bits: Array = []
	var _k := 0.0
	func _ready() -> void:
		z_index = 20
		for i in 90:
			_bits.append(Vector4(randf() * 680.0, randf() * 400.0, randf_range(16.0, 38.0), randf() * 6.0))
	func _process(delta: float) -> void:
		_k = move_toward(_k, 1.0 if on else 0.0, delta * 0.4)
		if _k <= 0.0:
			return
		for i in _bits.size():
			var b: Vector4 = _bits[i]
			b.w += delta
			b.x = fposmod(b.x + (wind + sin(b.w * 1.4) * 14.0) * delta, 680.0)
			b.y = fposmod(b.y + b.z * delta, 400.0)
			_bits[i] = b
		var cam := get_viewport().get_camera_2d()
		if cam:
			global_position = (cam.get_screen_center_position() - Vector2(340, 200)).round()
		queue_redraw()
	func _draw() -> void:
		for i in int(_bits.size() * _k):
			var b: Vector4 = _bits[i]
			var s := 2.0 if i % 3 else 3.0
			draw_rect(Rect2(roundf(b.x), roundf(b.y), s, 2), Color(0.78, 0.74, 0.78, 0.85) if i % 2 else Color(0.5, 0.45, 0.52, 0.85))
