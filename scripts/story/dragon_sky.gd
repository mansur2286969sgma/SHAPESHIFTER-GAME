class_name DragonSky
extends StoryLevel

## Two dragons over the sea, and somebody on the back of each. Then the shore, the last choice,
## the end of the story and one more small scene after it.

const SEA := 900.0
const BEACH := 1560.0          # the ground of the shore, far below the fight

var boss: RedBoss
var act := 0
var _busy := false
var _girl: AnimatedSprite2D
var _rider: AnimatedSprite2D
var _strike_t := 0.0
var _left := 999
var _said := 0
var _backdrop: Backdrop

func _setup() -> void:
	level_id = "dragon_sky"
	stage = "demo_dragon"
	time = "evening"
	background = "heaven"
	biome = "coast"
	level_end = 1900.0
	camera_top = -200
	camera_bottom = 960
	world_bottom = 2000.0
	death_y = 4000.0
	ground_y = 700.0
	solids = [[Vector2(-400, BEACH), Vector2(2400, 2000), false]]
	spawns = [Vector2(500, 400)]

func _build_checkpoints() -> void: pass
func _deep_room() -> bool: return true

func _decorate() -> void:
	var dusk := CanvasModulate.new()
	dusk.color = Color(1.0, 0.9, 0.86)
	add_child(dusk)

func _begin() -> void:
	_backdrop = get_node("Backdrop")
	GameState.story_slots()
	GameState.unlock_story_form("dragon", 4)
	# until the story is over the power of the dragon leaves room for nothing else
	GameState.only_form = "dragon"
	player.available_forms["dragon"].unlocked = true
	player.available_forms["dragon"].flight_time_limited = false
	player.apply_form(player.available_forms["dragon"], false)
	player.heal_full()
	_girl = AnimatedSprite2D.new()
	_girl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_girl.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/daughter_excalibur", Vector2i(64, 48), {"idle": {"frames": 4, "fps": 5.0, "loop": true}, "windup": {"frames": 3, "fps": 12.0, "loop": false}, "attack": {"frames": 4, "fps": 14.0, "loop": false}})
	_girl.scale = Vector2(0.85, 0.85)
	player.anim_sprite.add_child(_girl)
	_girl.play("idle")
	DragonForm.rider_strike = _sword
	_make_boss()
	_opening.call_deferred()

func _exit_tree() -> void:
	DragonForm.rider_strike = Callable()
	GameState.only_form = ""

func _make_boss() -> void:
	boss = RedBoss.new()
	boss.air = true
	boss.arena_left = -100.0
	boss.arena_right = 2000.0
	boss.arena_top = -160.0
	boss.floor_y = 860.0
	boss.position = Vector2(1150, 380)
	boss.facing = -1.0
	add_child(boss)
	boss.current_health = mini(boss.current_health, _left)
	boss.beaten.connect(_beaten)
	_rider = AnimatedSprite2D.new()
	_rider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	StoryLevel.set_person(_rider, "necromancer")
	_rider.scale = Vector2(0.72, 0.72)
	boss.sprite.add_child(_rider)
	_rider.play("cast")

func _opening() -> void:
	PlayerInput.locked = true
	_busy = true
	var layer := CanvasLayer.new()
	layer.layer = 46
	add_child(layer)
	var white := ColorRect.new()
	white.color = Color(0.86, 0.97, 1.0)
	white.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(white)
	player.set_physics_process(false)
	player.anim_sprite.play("fly")
	player.global_position = Vector2(500, 640)
	create_tween().tween_property(player, "global_position", Vector2(520, 400), 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await create_tween().tween_property(white, "color:a", 0.0, 1.6).finished
	layer.queue_free()
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(8.0, 0.6)
	await _wait(0.6)
	await DialogueBox.say(self, [
		["daughter", "Warrior's Daughter", "A-a-a-a! You're a dragon! You're a real dragon!"],
		["red_dragon", "Red Dragon", "Two against two. That's fair. I'd forgotten what that's like."],
		["necromancer", "Necromancer", "Don't let go of me, friend."],
		["red_dragon", "Red Dragon", "Never."],
	])
	player.set_physics_process(true)
	PlayerInput.locked = false
	_busy = false
	var until := Time.get_ticks_msec() + 6500
	_hint("[J] fire   [L] sword, up close   [K] dash", func(): return act != 1 or Time.get_ticks_msec() > until)
	AudioManager.set_boss_music(true)
	act = 1
	boss.begin()

## [L]: she strikes with Excalibur everything near
func _sword() -> void:
	if _strike_t > 0.0 or act != 1:
		return
	_strike_t = 2.2
	player.attack_cooldown_timer = 0.3
	_girl.play("windup")
	await _wait(0.12)
	if act != 1:
		return
	_girl.play("attack")
	AudioManager.play_sfx("tiger_cut")
	AudioManager.play_sfx("bear_smash")
	SlashFX.spawn(self, player.global_position + Vector2(player.facing_direction * 30.0, -30.0), player.facing_direction, 110.0, Color(1.0, 0.9, 0.55), "heavy", 0.3)
	ShockRing.spawn(self, player.global_position, Color(1.0, 0.9, 0.55), 120.0, 0.3, 3.0)
	if boss and boss.global_position.distance_to(player.global_position) < 190.0:
		boss.take_damage(11, "Excalibur")
		player.trigger_hitstop(0.09)
		player.trigger_screen_shake(8.0, 0.25)
		ParticleBurst.spawn_at(self, boss.global_position, 30, Color("ffe9a0"), Color("ff6a4a"), 60.0, 260.0, 0.8, 4, 100.0)

func _tick(delta: float) -> void:
	_strike_t = maxf(0.0, _strike_t - delta)
	if _girl and is_instance_valid(_girl):
		_girl.flip_h = player.anim_sprite.flip_h
		_girl.position = Vector2(26.0 if not _girl.flip_h else -26.0, -28.0)
		if _girl.animation == &"attack" and not _girl.is_playing():
			_girl.play("idle")
	if _rider and is_instance_valid(_rider) and boss and is_instance_valid(boss):
		_rider.flip_h = boss.sprite.flip_h
		_rider.position = Vector2(-30.0 if boss.sprite.flip_h else 30.0, -34.0)
	if act != 1:
		return
	var p := player.global_position
	player.global_position = Vector2(clampf(p.x, -60.0, 1960.0), clampf(p.y, -150.0, 830.0))
	var k := float(boss.current_health) / boss.max_health
	if _said == 0 and k < 0.66:
		_said = 1
		player._show_feedback(tr("\"Closer! Let me reach him!\""), Color(1.0, 0.9, 0.6))
	elif _said == 1 and k < 0.33:
		_said = 2
		player._show_feedback(tr("\"He's tired! And I'm not!\""), Color(1.0, 0.9, 0.6))

func _after_fall() -> void:
	for r in get_tree().get_nodes_in_group("boss_projectiles"):
		r.queue_free()
	if boss and is_instance_valid(boss):
		_left = boss.current_health + 14
		boss.queue_free()
	player.apply_form(player.available_forms["dragon"], false)
	player.global_position = Vector2(400, 380)
	_make_boss()
	act = 1
	player.invuln_timer = 2.0
	boss.begin()

# ------------------------------------------------------------------ the shore

func _beaten(_b: StoryBoss) -> void:
	act = 2
	_busy = true
	_clear_hints()
	AudioManager.set_boss_music(false)
	PlayerInput.locked = true
	DragonForm.rider_strike = Callable()
	for r in get_tree().get_nodes_in_group("boss_projectiles"):
		r.queue_free()
	boss.stop()
	Engine.time_scale = 0.35
	player.trigger_screen_shake(12.0, 0.6)
	AudioManager.play_sfx("yeti_roar")
	await get_tree().create_timer(0.7, true, false, true).timeout
	Engine.time_scale = 1.0
	player.set_physics_process(false)
	create_tween().tween_property(boss.sprite, "rotation", 0.9, 1.6)
	await create_tween().tween_property(boss, "position:y", boss.position.y + 700.0, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).finished
	var veil := _veil(Color(0.02, 0.02, 0.05, 0.0))
	await create_tween().tween_property(veil, "color:a", 1.0, 0.6).finished
	boss.queue_free()
	boss = null
	# the shore, evening
	_girl.queue_free()
	_girl = null
	player.available_forms["dragon"].flight_time_limited = true
	player.apply_form(player.available_forms["human"], false)
	player.set_physics_process(true)
	player.set_camera_limits(0, int(BEACH) - 330, 1900, int(BEACH) + 100)
	player.global_position = Vector2(700, BEACH - 26.0)
	player.velocity = Vector2.ZERO
	player.facing_direction = 1.0
	player.update_facing_visuals()
	player.camera.reset_smoothing()
	_backdrop.queue_free()
	_backdrop = Backdrop.apply(self, "forest", "evening", BEACH)
	_backdrop.set_shore(1.0)
	var red := Sprite2D.new()
	red.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/dragon_down.png")
	red.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	red.flip_h = true
	red.name = "RedDown"
	red.position = Vector2(950, BEACH - 47.0)
	red.z_index = -2
	red.modulate = Color(0.82, 0.74, 0.78)
	add_child(red)
	var girl := Ally.make("daughter_excalibur", 756.0, BEACH)
	girl.off = true
	add_child(girl)
	var necro := _person("necromancer", 858.0, BEACH, "kneel")
	necro.flip_h = false
	AudioManager.set_music_state("exploration", "coast")
	await _wait(0.8)
	await create_tween().tween_property(veil, "color:a", 0.0, 1.4).finished
	veil.get_parent().queue_free()
	await _wait(0.6)
	await DialogueBox.say(self, [
		["necromancer", "Necromancer", "Get up. Please, get up. You always get up."],
		["red_dragon", "Red Dragon", "Go away, silly. They'll kill you too."],
		["necromancer", "Necromancer", "I was the one who was supposed to stay with you. Me with you, not the other way round!"],
		["daughter", "Warrior's Daughter", "He burned my village. He held the wing over his friend while we were falling. I saw it. He held it over him all the way down."],
		["daughter", "Warrior's Daughter", "The sword is in my hands. But we flew here together. Tell me."],
	])
	var a: int = await ChoiceBox.ask(self, "The red dragon looks at the two of you.", ["Finish it. So that nobody ever burns again.", "Let him go. We're not them."])
	PlayerInput.locked = true
	DragonLair.data()["end"] = "kill" if a == 0 else "spare"
	if a == 0:
		await _finish_him(girl, necro, red)
	else:
		await _let_him_go(girl, necro, red)
	DragonLair.data()["step"] = 4
	GameState.world["day"] = int(GameState.world["day"]) + 1
	GameState.world["clock"] = 0.05
	GameState.world["fire"] = WorldLevel.HOME_FIRE
	GameState.save_progress()
	await _farewell(girl)
	_credits()

func _veil(c: Color) -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	var v := ColorRect.new()
	v.color = c
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(v)
	return v

func _run_away(necro: AnimatedSprite2D) -> void:
	necro.play("walk")
	necro.flip_h = false
	var tw := create_tween()
	tw.tween_property(necro, "position:x", necro.position.x + 420.0, 3.4)
	tw.parallel().tween_property(necro, "modulate:a", 0.0, 1.0).set_delay(2.4)

func _finish_him(girl: Ally, necro: AnimatedSprite2D, red: Sprite2D) -> void:
	await DialogueBox.say(self, [["red_dragon", "Red Dragon", "Look away, friend."], ["necromancer", "Necromancer", "NO!"]])
	PlayerInput.locked = true
	girl.sprite.play("run")
	await create_tween().tween_property(girl, "position:x", 838.0, 0.6).finished
	girl.sprite.play("windup")
	await _wait(0.5)
	var veil := _veil(Color(1.0, 0.93, 0.75, 0.0))
	girl.sprite.play("attack")
	AudioManager.play_sfx("tiger_cut")
	await create_tween().tween_property(veil, "color:a", 1.0, 0.25).finished
	AudioManager.play_sfx("bear_smash")
	await _wait(1.0)
	red.modulate = Color(0.42, 0.38, 0.44)
	girl.sprite.play("idle")
	await create_tween().tween_property(veil, "color:a", 0.0, 1.6).finished
	veil.get_parent().queue_free()
	await DialogueBox.say(self, [
		["daughter", "Warrior's Daughter", "That's all. I thought it would be easier."],
		["necromancer", "Necromancer", "..."],
		["necromancer", "Necromancer", "He was the only one. In the whole world. You'll find out what that's like. Not today. But you'll find out."],
	])
	PlayerInput.locked = true
	_run_away(necro)
	await _wait(2.6)

func _let_him_go(_girl_: Ally, necro: AnimatedSprite2D, red: Sprite2D) -> void:
	await DialogueBox.say(self, [
		["daughter", "Warrior's Daughter", "Fly. And if I ever see smoke over the forest, I'll come by myself. I've got the sword, and I've got something to fly on."],
		["red_dragon", "Red Dragon", "Why?"],
		["hero", "Hero", "You held the wing over him."],
		["red_dragon", "Red Dragon", "...Keep the gold. It's found better hands."],
		["red_dragon", "Red Dragon", "Let's go home, friend. That's enough. You were a good friend for forty years. I didn't need a thousand."],
		["necromancer", "Necromancer", "You didn't... need it?"],
		["necromancer", "Necromancer", "No. You're just tired. You don't understand. I'll find another way. You'll see, I'll find one!"],
	])
	PlayerInput.locked = true
	_run_away(necro)
	await _wait(2.2)
	await DialogueBox.say(self, [["red_dragon", "Red Dragon", "He's never left first before."]])
	PlayerInput.locked = true
	AudioManager.play_sfx("bird_dive")
	var t := 0.0
	red.modulate = Color.WHITE
	red.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/dragon.png")
	red.hframes = 8
	red.flip_h = false
	var from := red.position + Vector2(0, 5)
	while t < 2.6:
		await get_tree().process_frame
		t += get_process_delta_time()
		red.frame = int(t * 10.0) % 8
		red.position = from + Vector2(t * t * 70.0, -t * t * 62.0)
	red.queue_free()

func _farewell(girl: Ally) -> void:
	PlayerInput.locked = true
	var veil := _veil(Color(0.02, 0.02, 0.05, 0.0))
	await create_tween().tween_property(veil, "color:a", 1.0, 0.8).finished
	if has_node("RedDown"):
		get_node("RedDown").queue_free()
	player.global_position = Vector2(300, BEACH - 26.0)
	player.camera.reset_smoothing()
	girl.position.x = 254.0
	var blue := AnimatedSprite2D.new()
	blue.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	blue.sprite_frames = SpriteLoaderClass.build_sprite_frames("res://assets/sprites/npcs/blue_dragon", Vector2i(150, 140), {"sit": {"frames": 6, "fps": 3.0, "loop": true}})
	blue.position = Vector2(420, BEACH - 65.0)
	blue.flip_h = true
	blue.z_index = -2
	blue.modulate = Color(0.86, 0.9, 1.0, 0.8)
	add_child(blue)
	blue.play("sit")
	await _wait(0.6)
	await create_tween().tween_property(veil, "color:a", 0.0, 1.2).finished
	veil.get_parent().queue_free()
	await DialogueBox.say(self, [
		["blue_dragon", "Blue Dragon", "You've come to give it back. Don't, I can see it in your eyes."],
		["hero", "Hero", "Take it. It's yours."],
		["blue_dragon", "Blue Dragon", "A gift isn't taken back. Fly sometimes. I like it when somebody flies over the sea."],
		["blue_dragon", "Blue Dragon", "And I'm going to the bottom. It's soft there, and nobody asks how to live long."],
		["hero", "Hero", "And how do you?"],
		["blue_dragon", "Blue Dragon", "Not alone. That's the whole secret. I only understood it today."],
	])
	PlayerInput.locked = true
	AudioManager.play_sfx("water_splash")
	var tw := create_tween()
	tw.tween_property(blue, "position", blue.position + Vector2(170, 130), 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(blue, "modulate:a", 0.0, 2.0).set_delay(1.6)
	await tw.finished
	await DialogueBox.say(self, [
		["daughter", "Warrior's Daughter", "Well then. Home? Father has probably counted all the birds on the road."],
		["hero", "Hero", "Shall we fly?"],
		["daughter", "Warrior's Daughter", "Walk. Please. Let's just walk."],
	])
	PlayerInput.locked = true

# ------------------------------------------------------------------ the end

func _credits() -> void:
	finished = true
	PlayerInput.locked = true
	GameState.set_story_stage("demo_world")
	AudioManager.play_sfx("level_complete")
	var black := _veil(Color(0.02, 0.02, 0.05, 0.0))
	black.get_parent().layer = 50
	await create_tween().tween_property(black, "color:a", 1.0, 1.8).finished
	var c := EndCredits.new()
	add_child(c)
	await c.finished
	# one more scene
	await _stone()
	_buttons()

## Somewhere else, later
func _stone() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 51
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color("0b0a12")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var hand := Sprite2D.new()
	hand.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/stone_hand_0.png")
	hand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hand.scale = Vector2(2, 2)
	hand.position = Vector2(310, 176)
	layer.add_child(hand)
	var n := AnimatedSprite2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	StoryLevel.set_person(n, "necromancer")
	n.scale = Vector2(2, 2)
	n.position = Vector2(88, 212)
	n.play("kneel")
	layer.add_child(n)
	var floor_ := ColorRect.new()
	floor_.color = Color("17151f")
	floor_.position = Vector2(0, 256)
	floor_.size = Vector2(480, 14)
	layer.add_child(floor_)
	var text := GamePopup.label("", 12, Color("b8c8e8"))
	text.position = Vector2(40, 34)
	text.size = Vector2(400, 40)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layer.add_child(text)
	layer.visible = true
	bg.modulate.a = 1.0
	for l in ["Flesh is weak. Flesh is always somebody's.", "But stone... stone belongs to nobody."]:
		text.text = l
		text.modulate.a = 0.0
		await create_tween().tween_property(text, "modulate:a", 1.0, 0.7).finished
		await _wait(2.3)
		await create_tween().tween_property(text, "modulate:a", 0.0, 0.5).finished
	n.play("cast")
	await _wait(1.2)
	hand.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/stone_hand_1.png")
	AudioManager.play_sfx("wall_break")
	AudioManager.play_sfx("yeti_roar")
	for i in 8:
		hand.position.x = 310.0 + (3.0 if i % 2 else -3.0)
		await _wait(0.05)
	hand.position.x = 310.0
	await _wait(1.0)
	var out := ColorRect.new()
	out.color = Color(0, 0, 0, 0)
	out.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(out)
	await create_tween().tween_property(out, "color:a", 1.0, 0.25).finished
	await _wait(0.8)
	layer.queue_free()

func _buttons() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 52
	add_child(layer)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	layer.add_child(vb)
	for spec in [["The story will go on. And the world is still yours.", 12, Color(1.0, 0.9, 0.6)], ["You can now turn into the dragon: [Animal3]", 8, Color(0.7, 0.9, 1.0)]]:
		var l := GamePopup.label(Settings.format_keys(tr(spec[0])), spec[1], spec[2])
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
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
