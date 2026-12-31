class_name StoryBoss
extends CharacterBody2D

## What the two bosses of chapter two share: health, boss bar, sprite, hits, numbers.

signal beaten(boss: StoryBoss)

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const GRAVITY := 1200.0

var boss_name := "Boss"
var max_health := 40
var current_health := 40
var is_dead := false
var shielded := false          # hits bounce off
var arena_left := 0.0
var arena_right := 800.0
var floor_y := 300.0
var enemy_size := Vector2(24, 44)
var facing := -1.0
var sprite: AnimatedSprite2D
var _flash := 0.0
var _t := 0.0
var _speed := 1.0              # hard mode and New Game+ make everything quicker

func setup_body(folder: String, frame: Vector2i, anims: Dictionary, size: Vector2) -> void:
	enemy_size = size
	add_to_group("enemies")
	add_to_group("boss")
	collision_layer = 8
	collision_mask = 2
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	add_child(cs)
	sprite = AnimatedSprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = SpriteLoaderClass.build_sprite_frames(folder, frame, anims)
	sprite.position.y = size.y * 0.5 - frame.y * 0.5 + 1.0
	add_child(sprite)
	var d: Dictionary = GameState.difficulty_for(self)
	max_health = ceili(max_health * float(d.get("hp", 1.0)))
	current_health = mini(current_health, max_health)
	_speed = float(d.get("speed", 1.0))

func play(anim: String) -> void:
	if sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)
		sprite.frame = 0

func hero() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func hud_call(method: String, args: Array) -> void:
	var h := get_tree().get_first_node_in_group("hud")
	if h and h.has_method(method):
		h.callv(method, args)

func show_bar() -> void:
	hud_call("show_boss_bar", [tr(boss_name), max_health])
	hud_call("update_boss_bar", [current_health, max_health])

func _update_look(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	sprite.flip_h = facing < 0.0
	if _flash > 0.0:
		sprite.modulate = Color(3, 3, 3)

func take_damage(amount: int, _source: String) -> void:
	if is_dead:
		return
	if shielded:
		AudioManager.play_sfx("worm_clang", 0.1)
		ShockRing.spawn(get_parent(), global_position, Color(0.75, 0.5, 1.0), 26.0, 0.2, 2.0)
		return
	current_health = maxi(0, current_health - amount)
	_flash = 0.07
	AudioManager.play_sfx("boss_hit", 0.1)
	hud_call("update_boss_bar", [current_health, max_health])
	_number(amount)
	_on_hurt(amount)
	if current_health <= 0:
		is_dead = true
		collision_layer = 0
		hud_call("hide_boss_bar", [])
		beaten.emit(self)

func _on_hurt(_amount: int) -> void: pass

func _number(amount: int) -> void:
	var l := GamePopup.label(str(amount), 9 if amount < 4 else 12, Color(1.0, 0.9, 0.55))
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.08))
	l.add_theme_constant_override("outline_size", 3)
	l.position = global_position + Vector2(randf_range(-10, 4), -enemy_size.y * 0.5 - 20.0)
	l.z_index = 20
	get_parent().add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14.0, 0.5)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

## The Player parried this boss: as after a block, only longer. Who can't be blocked is hurt by his own blow
func on_parried() -> void:
	var before = get("_s")
	if has_method("on_blocked"):
		call("on_blocked")
	if before != null and get("_s") != before:
		_t = maxf(_t, 1.7)
	elif not shielded:
		take_damage(4, "Parry")

## Hurt the hero if he is inside a box in front of / around the boss
func hit_box(offset: Vector2, size: Vector2, damage: int) -> bool:
	var p := hero()
	if p == null or p.current_form == null:
		return false
	var d := (p.global_position - (global_position + offset)).abs()
	var half: Vector2 = p.current_form.collider_size * 0.5 + size * 0.5
	if d.x < half.x and d.y < half.y:
		p.take_enemy_hit(damage, global_position, boss_name, self)
		return true
	return false
