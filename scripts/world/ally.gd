class_name Ally
extends Node2D

## A friend who fights next to the hero: goes to the nearest enemy, strikes, comes back.
## Enemies don't touch him, he is here to help and to be seen.

const KINDS := {
	"daughter": {"folder": "enemies/daughter_sword", "frame": Vector2i(64, 48), "dmg": 1, "cd": 1.4, "speed": 150.0, "reach": 34.0, "fx": "arc"},
	"daughter_excalibur": {"folder": "enemies/daughter_excalibur", "frame": Vector2i(64, 48), "dmg": 3, "cd": 1.1, "speed": 175.0, "reach": 42.0, "fx": "heavy"},
	"trainer": {"folder": "enemies/trainer_sword", "frame": Vector2i(64, 48), "dmg": 1, "cd": 1.7, "speed": 105.0, "reach": 34.0, "fx": "arc"},
	"bear": {"folder": "enemies/great_bear", "frame": Vector2i(84, 78), "dmg": 2, "cd": 2.6, "speed": 120.0, "reach": 50.0, "fx": "heavy",
		"anims": {"idle": {"frames": 4, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 11.0, "loop": true}, "windup": {"frames": 3, "fps": 8.0, "loop": false}, "attack": {"file": "smash", "frames": 5, "fps": 14.0, "loop": false}}},
	"wolf": {"folder": "enemies/she_wolf", "frame": Vector2i(140, 92), "dmg": 2, "cd": 2.4, "speed": 230.0, "reach": 56.0, "fx": "",
		"anims": {"idle": {"frames": 6, "fps": 6.0, "loop": true}, "run": {"frames": 8, "fps": 14.0, "loop": true}, "windup": {"frames": 3, "fps": 9.0, "loop": false}, "attack": {"file": "bite", "frames": 4, "fps": 15.0, "loop": false}}},
	"white": {"folder": "enemies/birdman_white", "frame": Vector2i(152, 104), "dmg": 1, "cd": 2.0, "speed": 210.0, "reach": 40.0, "fx": "arc",
		"anims": {"idle": {"frames": 4, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 12.0, "loop": true}, "windup": {"frames": 3, "fps": 8.0, "loop": false}, "attack": {"frames": 4, "fps": 14.0, "loop": false}}},
}
const USUAL := {"idle": {"frames": 4, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 12.0, "loop": true}, "windup": {"frames": 3, "fps": 9.0, "loop": false}, "attack": {"frames": 4, "fps": 14.0, "loop": false}}

var kind := "daughter"
var home := 0.0
var ground := 300.0
var range_ := 280.0
var facing := 1.0
var off := false                  # stands still (scenes)
var sprite: AnimatedSprite2D
var _cd := 1.0
var _hit_t := -1.0
var _target: Node2D

static func make(who: String, x: float, floor_y := 300.0) -> Ally:
	var a := Ally.new()
	a.home = x
	a.ground = floor_y
	a.position = Vector2(x, floor_y)
	a.wear(who)
	return a

## Another look and strength (the daughter gets the sword)
func wear(who: String) -> void:
	kind = who
	var k: Dictionary = KINDS[who]
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)
	var fr: Vector2i = k["frame"]
	var sf := SpriteFrames.new()
	var anims: Dictionary = k.get("anims", USUAL)
	for n in anims:
		var one := CampProps.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/" + str(k["folder"]), fr, {anims[n].get("file", n): anims[n]})
		var src: String = anims[n].get("file", n)
		if not sf.has_animation(n):
			sf.add_animation(n)
		sf.set_animation_speed(n, anims[n]["fps"])
		sf.set_animation_loop(n, anims[n]["loop"])
		for i in one.get_frame_count(src):
			sf.add_frame(n, one.get_frame_texture(src, i))
	sprite.sprite_frames = sf
	sprite.position.y = -fr.y * 0.5 + 1.0
	z_index = -1
	sprite.play("idle")

func _find() -> Node2D:
	var best: Node2D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D) or ("is_dead" in e and e.is_dead) or absf(e.global_position.y - ground) > 90.0 or absf(e.global_position.x - home) > range_:
			continue
		if best == null or absf(e.global_position.x - position.x) < absf(best.global_position.x - position.x):
			best = e
	return best

func _play(a: String) -> void:
	if sprite.animation != StringName(a) or not sprite.is_playing() and a in ["idle", "run"]:
		sprite.play(a)

func _physics_process(delta: float) -> void:
	if off:
		_play("idle")
		return
	var k: Dictionary = KINDS[kind]
	_cd -= delta
	if _hit_t >= 0.0:
		_hit_t -= delta
		if _hit_t < 0.0:
			_play("attack")
			_strike(k)
		return
	if sprite.animation == &"attack" and sprite.is_playing():
		return
	_target = _find()
	var goal := home if _target == null else _target.global_position.x
	var dx := goal - position.x
	if absf(dx) > (8.0 if _target == null else float(k["reach"]) * 0.8):
		facing = signf(dx)
		position.x += facing * float(k["speed"]) * delta
		_play("run")
	else:
		if _target != null and dx != 0.0:
			facing = signf(dx)
		_play("idle")
		if _target != null and _cd <= 0.0:
			_cd = float(k["cd"]) * randf_range(0.85, 1.25)
			_hit_t = 0.24
			sprite.play("windup")
	sprite.flip_h = facing < 0.0

func _strike(k: Dictionary) -> void:
	if k["fx"] != "":
		SlashFX.spawn(get_parent(), global_position + Vector2(facing * 12.0, -24.0), facing, float(k["reach"]), Color(1.0, 0.92, 0.7) if kind == "daughter_excalibur" else Color(0.9, 0.92, 1.0), k["fx"], 0.2)
	AudioManager.play_sfx("tiger_cut" if kind != "bear" else "bear_smash", 0.12)
	if _target != null and is_instance_valid(_target) and absf(_target.global_position.x - position.x) < float(k["reach"]) + 26.0 and _target.has_method("take_damage"):
		_target.take_damage(k["dmg"], "Friend")
