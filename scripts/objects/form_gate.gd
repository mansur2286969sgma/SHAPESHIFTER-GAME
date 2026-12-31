class_name FormGate
extends Area2D

## A ring of light in the air with an animal in it: whoever leaps through becomes that animal at
## once, for nothing, and keeps the speed. Its jump, dash and wings are fresh.

var animal := "fox"
var _t := 0.0
var _off := 0.0
var _s: AnimatedSprite2D

static func make(id: String, at: Vector2) -> FormGate:
	var g := FormGate.new()
	g.animal = id
	g.position = at
	return g

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	z_index = 1
	var cs := CollisionShape2D.new()
	var c := RectangleShape2D.new()
	c.size = Vector2(26, 92)
	cs.shape = c
	add_child(cs)
	var f: Resource = (load("res://scripts/forms/form_registry.gd")).create_all_forms()[animal]
	if animal == "bird":
		f = EagleForm.new()
	_s = AnimatedSprite2D.new()
	_s.sprite_frames = StoryLevel.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/" + (f.sprite_folder if f.sprite_folder != "" else animal), f.frame_size, f.animations)
	_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_s.light_mask = 0
	SpiritStone.light_up(_s)
	add_child(_s)
	var play: String = {"squirrel": "glide", "fish": "swim", "fox": "dash", "bird": "fly", "mole": "dig"}.get(animal, "run")
	_s.play(play)
	if Settings.lighting:
		Lighting.add_light(self, Color(0.5, 0.85, 1.0), 0.7, 0.9)

func _physics_process(delta: float) -> void:
	_t += delta
	_off = maxf(0.0, _off - delta)
	_s.modulate.a = 0.25 if _off > 0.0 else 0.9
	_s.offset.y = roundf(sin(_t * 3.0) * 2.0)
	queue_redraw()
	if _off > 0.0:
		return
	for b in get_overlapping_bodies():
		if b is Player and b.through_gate(animal):
			_off = 1.6
			AudioManager.play_sfx("spark")
			ShockRing.spawn(get_parent(), global_position, Color("8fe8ff"), 70.0, 0.4, 4.0)
			ParticleBurst.spawn_at(get_parent(), global_position, 24, Color("8fe8ff"), Color.WHITE, 50.0, 200.0, 0.6, 3, 0.0)
			break

func _draw() -> void:
	var a := 0.3 if _off > 0.0 else 1.0
	for i in 28:
		var q := i / 28.0 * TAU + _t * 0.8
		var k := 1.0 + 0.04 * sin(_t * 5.0 + i)
		var at := Vector2(cos(q) * 27.0, sin(q) * 46.0) * k
		var s := 3.0 if i % 4 else 5.0
		draw_rect(Rect2(at.round() - Vector2(s, s) * 0.5, Vector2(s, s)), Color("8fe8ff" if i % 4 else "f2ffff", a))
	draw_arc(Vector2.ZERO, 1.0, 0, 0.1, 2, Color.WHITE, 1.0)
