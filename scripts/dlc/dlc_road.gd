class_name DlcRoad
extends DlcLevel

## The first part: grey hoods on the road, the giant behind the trees, its fist from the sky.
## At the end the hero strikes it for the first time, and it feels nothing.

func _setup() -> void:
	time = "night"
	camera_top = -1000
	camera_bottom = 470
	world_bottom = 900.0
	death_y = 1100.0
	next = "dlc_chapel"
	_part("dlc_road")
	ground(620)
	band(120, ["rogue", "rogue"])
	gap(160)
	ground(300, 20)
	wall(150)
	ground(320)
	band(150, ["rogue", "archer"])
	gap(150)
	ground(160, 20)
	vine(150, -235, 190)
	gap(330)
	ground(520, 10)
	checkpoint(480)
	_tip("The shadow on the ground shows where the fist will fall.", 420.0)
	slam(300)
	slam(110)
	gap(170)
	ground(420, 10)
	slam(300)
	slam(90)
	wall(170)
	ground(260)
	cliffs(-60, 700, -330)
	hook(165)
	hook(430)
	gap(600)
	ground(440, 20)
	checkpoint(400)
	band(180, ["brute", "archer"])
	crumbs([[95, -10], [225, -34], [355, -8]])
	gap(450)
	ground(560, 20)
	slam(420)
	slam(250)
	slam(80)
	gap(160)
	ground(300, 10)
	wall(190)
	ground(900)
	checkpoint(820)
	_close_end()

func _decorate() -> void:
	super._decorate()
	_far_giant = FarGiant.new()
	_far_giant.level = self
	add_child(_far_giant)

func _story() -> void:
	AudioManager.set_music_state("exploration", "caves")
	if spawn_index > 0:
		return
	var girl := _person("daughter", 190.0, 300.0)
	girl.flip_h = true
	await _wait(0.6)
	await DialogueBox.say(self, [
		["daughter", "Warrior's Daughter", "Every night the plates jump on the shelves. And Father says: moles."],
		["hero", "Hero", "People in grey hoods have been seen on the road. They sing to the mountain."],
		["daughter", "Warrior's Daughter", "Then go and ask them to sing more quietly. I'll keep the village."],
	])
	line("The dragon sleeps. I won't wake him for this.", HER, 3.0)

var _met := false

func _tick(delta: float) -> void:
	super._tick(delta)
	if player.global_position.x > 2300.0 and once("far"):
		line("It's as high as the hill. No. It IS the hill.", HER, 3.0)
	if player.global_position.x > level_end - 520.0 and player.is_on_floor() and not _met and not PlayerInput.locked:
		_met = true
		_first_blow()

## The fist lands in front of him. Strike it: nothing.
func _first_blow() -> void:
	PlayerInput.locked = true
	player.velocity = Vector2.ZERO
	var fist := Sprite2D.new()
	fist.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/enemies/giant/fist.png")
	fist.hframes = 3
	fist.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fist.position = Vector2(player.global_position.x + 110.0, cy - 420.0)
	fist.z_index = 2
	add_child(fist)
	await create_tween().tween_property(fist, "position:y", cy - 50.0, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).finished
	AudioManager.play_sfx("bear_smash")
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(12.0, 0.6)
	ParticleBurst.spawn_at(self, fist.position + Vector2(0, 46), 50, Color("9c98ab"), Color("b45cff"), 60.0, 260.0, 0.9, 4, 400.0, Vector2.UP, 130.0)
	await _wait(0.7)
	PlayerInput.locked = false
	var target := Unbroken.new()
	target.position = fist.position + Vector2(0, 50)
	add_child(target)
	_hint("[J]: strike it!", func(): return target.blows >= 3, true)
	while target.blows < 3:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	target.queue_free()
	PlayerInput.locked = true
	await _wait(0.4)
	await DialogueBox.say(self, [
		["necromancer", "Necromancer", "Don't, boy. Stone doesn't feel. That's why I chose it."],
		["necromancer", "Necromancer", "The first one was small and stupid. It ran after some girl and fell to pieces. This one won't fall."],
		["hero", "Hero", "Everything falls. What is holding it?"],
		["necromancer", "Necromancer", "...Three seals. I never could lie."],
	])
	PlayerInput.locked = true
	await create_tween().tween_property(fist, "position:x", fist.position.x - 150.0, 0.22).set_ease(Tween.EASE_IN).finished
	AudioManager.play_sfx("wall_break")
	player.trigger_screen_shake(14.0, 0.5)
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 1)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 45
	layer.add_child(black)
	add_child(layer)
	await _wait(0.9)
	PlayerInput.locked = false
	finished = true
	go_to_stage(next)


class Unbroken extends StaticBody2D:
	var blows := 0
	var enemy_size := Vector2(110, 96)
	var is_dead := false

	func _ready() -> void:
		collision_layer = 8 | 2
		collision_mask = 0
		add_to_group("enemies")
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = enemy_size
		cs.shape = r
		cs.position.y = -enemy_size.y * 0.5
		add_child(cs)

	func take_damage(_amount: int, _source: String) -> void:
		blows += 1
		AudioManager.play_sfx("worm_clang", 0.1)
		var p := get_tree().get_first_node_in_group("player") as Player
		p._show_feedback("0", Color("b8b4c4"))
		p.trigger_screen_shake(2.0, 0.1)
		ParticleBurst.spawn_at(get_parent(), global_position + Vector2(-50, -46), 8, Color("ffe9a0"), Color.WHITE, 40.0, 160.0, 0.3, 2, 200.0)
