class_name BearFriend
extends Node

## The first friend: the bear man. He is in the same boat as the hero.
##   0 nothing yet · 1 the guide asked · 2 the warrior's daughter said the same
##   3 a night by the fence, then he ran off into the forest  (acquaintance)
##   4 wolves beaten, breathed together                       (pal)
##   5 he waits in the ruins, at the post where he was kept
##   6 the post is broken                                     (friend)
## GameState.world.friends.bear_man = {step, day}

const HOME := 6170.0
const FOREST := Vector2(6912, 300)
const POST_X := 2470.0
const POST_Y := 250.0
const RANKS := {3: "acquaintance", 4: "pal", 6: "friend"}

var level: WorldLevel
var man: AnimatedSprite2D
var bear: AnimatedSprite2D
var _talk: StoryTalk
var _wolves: Array = []
var _fight := 0                    # 0 waiting, 1 fighting, 2 over
var _post: Post
var _busy := false

static func make(lv: WorldLevel) -> BearFriend:
	var b := BearFriend.new()
	b.level = lv
	return b

static func step_of() -> int:
	return int((GameState.world["friends"].get("bear_man", {}) as Dictionary).get("step", 0)) if GameState.world["friends"].get("bear_man") is Dictionary else 0

func _set_step(n: int) -> void:
	GameState.world["friends"]["bear_man"] = {"step": n, "day": int(GameState.world["day"])}
	GameState.save_progress()
	if RANKS.has(n):
		show_rank(level, "Bear Man", {3: 1, 4: 2, 6: 3}[n])

func _day() -> int:
	return int((GameState.world["friends"].get("bear_man", {}) as Dictionary).get("day", 0))

func _ready() -> void:
	man = level._people["bear_man"]
	bear = AnimatedSprite2D.new()
	bear.sprite_frames = CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/enemies/great_bear", Vector2i(84, 78), {
		"idle": {"frames": 4, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 11.0, "loop": true}, "smash": {"frames": 5, "fps": 14.0, "loop": false}, "roar": {"frames": 4, "fps": 10.0, "loop": true}, "hurt": {"frames": 2, "fps": 5.0, "loop": true}})
	bear.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bear.z_index = -1
	bear.visible = false
	level.add_child(bear)
	_talk = StoryTalk.make(level, man, [], _ask)
	level.add_child(_talk)
	_post = Post.new()
	_post.position = Vector2(POST_X, POST_Y + 1.0)
	_post.friend = self
	level.add_child(_post)
	place()

## Where he is today
func place() -> void:
	bear.visible = false
	man.visible = true
	_talk.enabled = true
	match step_of():
		3:
			man.position = FOREST - Vector2(0, 23)
			man.play("kneel")
			_talk.enabled = false
		5:
			man.position = Vector2(POST_X + 74.0, POST_Y - 23.0)
			man.flip_h = true
			man.play("idle")
		_:
			man.position = Vector2(HOME, 277)
			man.flip_h = true
			man.play("idle")

func errand() -> String:
	match step_of():
		1, 2: return "Talk to the bear man by the fence"
		3: return "Find the bear man in the boar forest"
		4: return "" if _day() >= int(GameState.world["day"]) else "The bear man wants to say something"
		5: return "The post in the old ruins: come to the bear man"
	return ""

# ------------------------------------------------------------------ those who worry about him

## What the guide says instead of his usual lines, [] = nothing special
func guide_lines() -> Array:
	if step_of() == 0 and int(GameState.world["carpenter"]) == 1:
		return [
			["guide", "Guide", "Wait, boy. Look over there, by the fence."],
			["guide", "Guide", "Four nights he hasn't slept. He thinks nobody notices."],
			["guide", "Guide", "I can bring him soup. But I can't tell him I know what it's like. You can."],
			["guide", "Guide", "You two are in the same boat. Make friends with him. It will be easier to row."],
		]
	return []

func guide_done() -> void:
	if step_of() == 0:
		_set_step(1)

func daughter_lines() -> Array:
	if step_of() in [0, 1] and int(GameState.world["carpenter"]) == 1:
		if step_of() == 0:
			return [["daughter", "Warrior's Daughter", "He walks along the fence all night. Back and forth. I counted four hundred steps and fell asleep."], ["daughter", "Warrior's Daughter", "It's bad for him. Ask the guide, he sees it too."]]
		return [
			["daughter", "Warrior's Daughter", "The guide sent you to him? He's right."],
			["daughter", "Warrior's Daughter", "I sat in a cellar and knew: the door will open one day. He's locked in with himself. There's no door there."],
			["daughter", "Warrior's Daughter", "Father teaches him to stand. But somebody has to simply sit beside him."],
		]
	return []

func daughter_done() -> void:
	if step_of() == 1:
		_set_step(2)

# ------------------------------------------------------------------ talking to him

func _ask() -> void:
	if _busy or PlayerInput.locked or level._busy:
		return
	match step_of():
		0: await _say([["bear_man", "Bear Man", "Mine hasn't lain down yet. But it listens."]])
		1, 2: await _night_watch()
		4:
			if _day() >= int(GameState.world["day"]):
				await _say([["bear_man", "Bear Man", "I slept. Can you imagine? Two whole hours."], ["bear_man", "Bear Man", "Let me be quiet today. It's a good quiet."]])
			else:
				await _say([
					["bear_man", "Bear Man", "I keep dreaming of that post. In the ruins. The chain is short, and it's cold."],
					["bear_man", "Bear Man", "I want to go there myself. On my own legs. And not alone."],
					["hero", "Hero", "Then let's go."],
					["bear_man", "Bear Man", "I'll be there. If I'm not, then I got scared. Come anyway."],
				])
				await _fade_step(5)
		5: await _say([["bear_man", "Bear Man", "Here it is. I thought it was bigger."], ["bear_man", "Bear Man", "A man won't break it. But there are two bears here. Hit it, and I'll hit it."]])
		6: await _say([["bear_man", "Bear Man", ["It snores. My bear. Does yours snore?", "I still don't remember my name. But now I'm in no hurry.", "If you need something heavy carried, call. We're good at heavy."][randi() % 3]]])
	level._site_changed()

func _say(lines: Array) -> void:
	var p := level.player
	p.velocity.x = 0.0
	man.flip_h = p.global_position.x < man.position.x
	var was := man.animation
	if was != &"kneel" and was != &"sit":
		man.play("talk")
	await DialogueBox.say(level, lines)
	if man.animation == &"talk":
		man.play("idle")

## Fade out, move him, fade in
func _fade_step(n: int) -> void:
	_busy = true
	PlayerInput.locked = true
	var veil := _veil()
	await create_tween().tween_property(veil, "color:a", 1.0, 0.6).finished
	_set_step(n)
	place()
	await create_tween().tween_property(veil, "color:a", 0.0, 0.6).finished
	veil.get_parent().queue_free()
	PlayerInput.locked = false
	_busy = false

func _veil() -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 45
	level.add_child(layer)
	var v := ColorRect.new()
	v.color = Color(0.03, 0.03, 0.08, 0.0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(v)
	return v

func _night_watch() -> void:
	_busy = true
	await _say([
		["bear_man", "Bear Man", "Did they send you? The old man, right?"],
		["hero", "Hero", "He's worried. Do you sleep at all?"],
		["bear_man", "Bear Man", "If I fall asleep, it wakes up. So one of us has to be on watch."],
		["hero", "Hero", "Then tonight there will be two of us."],
	])
	PlayerInput.locked = true
	var p := level.player
	var veil := _veil()
	await create_tween().tween_property(veil, "color:a", 1.0, 0.8).finished
	if float(GameState.world["clock"]) < 0.66:
		GameState.world["clock"] = 0.67
	level.sky.jump()
	level._clear_foes()
	p.global_position = Vector2(HOME - 44.0, 276.0)
	p.facing_direction = 1.0
	p.update_facing_visuals()
	p.story_anim = "kneel"
	man.play("sit")
	man.position.y = 284.0
	man.flip_h = true
	await create_tween().tween_property(veil, "color:a", 0.0, 1.0).finished
	veil.get_parent().queue_free()
	await level._wait(0.8)
	await DialogueBox.say(level, [
		["bear_man", "Bear Man", "Do you hear yours too? At night?"],
		["hero", "Hero", "Every night. It breathes. I used to think it was the wind."],
		["bear_man", "Bear Man", "Yes! Like wind, but warm. I thought I was the only one losing my mind."],
		["hero", "Hero", "Now there are two of us."],
		["bear_man", "Bear Man", "Ha. That's the first time I've... wait. Quiet."],
		["bear_man", "Bear Man", "It's awake. Get away. GET AWAY FROM ME!"],
	])
	PlayerInput.locked = true
	p.story_anim = ""
	man.position.y = 277.0
	_turn(true, HOME)
	level.player.trigger_screen_shake(6.0, 0.5)
	AudioManager.play_sfx("yeti_roar")
	bear.play("roar")
	await level._wait(1.0)
	# he runs from people, not at them
	bear.play("run")
	bear.flip_h = false
	bear.speed_scale = 1.7
	await create_tween().tween_property(bear, "position:x", HOME + 560.0, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).finished
	bear.speed_scale = 1.0
	await level._wait(0.4)
	await DialogueBox.say(level, [["daughter", "Warrior's Daughter", "He ran for the forest! He ran away from us, not at us. Go, he'll listen to you!"]])
	_set_step(3)
	place()
	PlayerInput.locked = false
	_busy = false

## man <-> bear in a flash
func _turn(to_bear: bool, x: float, ground := 300.0) -> void:
	man.visible = not to_bear
	bear.visible = to_bear
	bear.position = Vector2(x, ground - 38.0)
	if not to_bear:
		man.position = Vector2(x, ground - 23.0)
	ParticleBurst.spawn_at(level, Vector2(x, ground - 28.0), 26, Color(0.5, 0.95, 1.0), Color(1.0, 0.8, 0.5), 50.0, 190.0, 0.6, 3, 60.0)

# ------------------------------------------------------------------ the forest, the ruins

func _physics_process(_delta: float) -> void:
	if step_of() != 3 or _busy:
		return
	var p := level.player
	var d := absf(p.global_position.x - FOREST.x)
	if _fight == 0 and d < 330.0:
		_fight = 1
		_turn(true, FOREST.x)
		bear.play("hurt")
		for x in [FOREST.x - 130.0, FOREST.x + 80.0, FOREST.x + 130.0]:
			var w := Foe.create("wolf")
			w.position = Vector2(x, 300.0 - Foe.KINDS["wolf"]["size"].y * 0.5 - 1.0)
			level.add_child(w)
			_wolves.append(w)
		p._show_feedback(tr("He isn't fighting back!"), Color(1.0, 0.8, 0.5))
		AudioManager.play_sfx("yeti_roar")
	elif _fight == 1:
		if _wolves.all(func(w): return not is_instance_valid(w) or w.is_dead):
			if d > 90.0:
				return
			if p.is_on_floor():
				_calm()
		elif d > 1000.0:
			for w in _wolves:
				if is_instance_valid(w):
					w.queue_free()
			_wolves.clear()
			_fight = 0
			place()

func _calm() -> void:
	_fight = 2
	_busy = true
	PlayerInput.locked = true
	var p := level.player
	p.velocity.x = 0.0
	if p.current_form.form_id != "human":
		p.request_transformation_by_id("human")
	p.facing_direction = signf(FOREST.x - p.global_position.x)
	p.update_facing_visuals()
	bear.flip_h = p.global_position.x < FOREST.x
	bear.play("roar")
	await level._wait(0.7)
	await DialogueBox.say(level, [
		["hero", "Hero", "Hey. It's me. You didn't touch anyone, hear me?"],
		["hero", "Hero", "Mine wants out too. Let's do it together. Breathe in."],
	])
	var g := RhythmGame.play(level, "Breathe together", "breath")
	g.struck.connect(func(q): bear.play("idle" if q > 0 else "roar"))
	await g.finished
	PlayerInput.locked = true
	_turn(false, FOREST.x)
	man.play("kneel")
	AudioManager.play_sfx("star")
	await level._wait(0.8)
	await DialogueBox.say(level, [
		["bear_man", "Bear Man", "I... I heard you. In there. Before, I never heard anyone."],
		["bear_man", "Bear Man", "I remember all of it. I remember running. For the first time I remember!"],
		["hero", "Hero", "You ran away from the village. Away from people. You chose that, not it."],
		["bear_man", "Bear Man", "Hm. Then maybe we aren't that hopeless. The two of us. The four of us."],
	])
	await _fade_step(4)

## The hero hit the post: the friend hits it too
func post_hit(by_bear: bool) -> void:
	if step_of() != 5 or _busy:
		return
	if not by_bear:
		level.player._show_feedback(tr("Only a bear can break it: [Animal1]").replace("[Animal1]", Settings.format_keys("[Animal1]")), Color(1.0, 0.85, 0.5))
		return
	if not bear.visible:
		_turn(true, POST_X + 74.0, POST_Y)
		bear.flip_h = true
		_talk.enabled = false
		AudioManager.play_sfx("yeti_roar")
	bear.play("smash")
	await level._wait(0.3)
	AudioManager.play_sfx("bear_smash")
	level.player.trigger_screen_shake(4.0, 0.2)
	if _post.hit():
		_freed()

func _freed() -> void:
	_busy = true
	PlayerInput.locked = true
	level.player.velocity.x = 0.0
	AudioManager.play_sfx("wall_break")
	await level._wait(0.9)
	bear.play("roar")
	AudioManager.play_sfx("yeti_roar")
	await level._wait(1.1)
	_turn(false, POST_X + 74.0, POST_Y)
	man.flip_h = true
	man.play("talk")
	if level.player.current_form.form_id != "human":
		level.player.request_transformation_by_id("human")
	await level._wait(0.6)
	await DialogueBox.say(level, [
		["bear_man", "Bear Man", "That's it? Just a stone. I was afraid of a stone."],
		["hero", "Hero", "You turned and turned back. Did you notice?"],
		["bear_man", "Bear Man", "I noticed. It asked. It never asked before."],
		["bear_man", "Bear Man", "Listen. When yours pulls, don't pull back. Stand next to it, like you stood next to me."],
		["bear_man", "Bear Man", "Thanks, brother. If something heavy has to be carried, I'm in."],
	])
	GameState.bear_control = minf(1.0, GameState.bear_control + 0.15)
	await _fade_step(6)
	level._hint("Your bear is calmer now. And the bear man will help with the building.", func(): return false)
	get_tree().create_timer(9.0).timeout.connect(level._clear_hints)
	level._site_changed()

# ------------------------------------------------------------------ a board: how close we are

static func show_rank(level: Node, who: String, full: int) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	level.add_child(layer)
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.modulate.a = 0.0
	var text := "%s: %s" % [level.tr(who), level.tr(["acquaintance", "pal", "friend"][full - 1])]
	c.draw.connect(func():
		c.draw_style_box(UIStyle.board(), Rect2(150, 200, 180, 40))
		UIStyle.draw_text(c, Vector2(150, 216), text, 12, Color("ffd873"), HORIZONTAL_ALIGNMENT_CENTER, 180)
		for i in 3:
			var o := Vector2(213 + i * 20, 222)
			var col := Color("ff8a6a") if i < full else Color(0.3, 0.2, 0.18)
			c.draw_circle(o + Vector2(3, 3), 3.0, col)
			c.draw_circle(o + Vector2(9, 3), 3.0, col)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, 4), o + Vector2(12, 4), o + Vector2(6, 11)]), col))
	layer.add_child(c)
	AudioManager.play_sfx("achievement")
	var tw := layer.create_tween()
	tw.tween_property(c, "modulate:a", 1.0, 0.3)
	tw.tween_interval(3.0)
	tw.tween_property(c, "modulate:a", 0.0, 0.6)
	tw.tween_callback(layer.queue_free)


## The post with chains. Only bears can break it, and only two of them together.
class Post extends StaticBody2D:
	var friend: BearFriend
	var hp := 4
	var is_dead := false
	var _s: Sprite2D
	var _wait := 0.0

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 0
		z_index = -3
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(24, 80)
		cs.shape = r
		cs.position.y = -40
		add_child(cs)
		_s = CampProps.picture("chain_post_0", Vector2(0, -45), 0)
		add_child(_s)
		if BearFriend.step_of() >= 6:
			_break()

	func _process(delta: float) -> void:
		_wait = maxf(0.0, _wait - delta)
		_s.position.x = roundf(sin(_wait * 60.0) * 2.0) if _wait > 0.3 else 0.0

	func take_damage(_amount: int, _source: String) -> void:
		if is_dead or _wait > 0.0:
			return
		_wait = 0.6
		AudioManager.play_sfx("worm_clang", 0.15)
		var p := get_tree().get_first_node_in_group("player") as Player
		friend.post_hit(p != null and p.current_form.form_id == "bear")

	func hit() -> bool:
		if is_dead:
			return false
		hp -= 1
		ParticleBurst.spawn_at(get_parent(), position + Vector2(0, -40), 12, Color("565a74"), Color("8d95ac"), 40.0, 170.0, 0.5, 3, 260.0)
		if hp == 2:
			_s.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/chain_post_1.png")
		if hp <= 0:
			_break()
			ParticleBurst.spawn_at(get_parent(), position + Vector2(0, -50), 30, Color("565a74"), Color("c86aff"), 60.0, 220.0, 0.8, 4, 280.0)
			return true
		return false

	func _break() -> void:
		is_dead = true
		collision_layer = 0
		_s.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/chain_post_2.png")
