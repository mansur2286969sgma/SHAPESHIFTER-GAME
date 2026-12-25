class_name StrawMan
extends StaticBody2D

## A training dummy. Only the Bear can break it.

signal broken()
const HP := 5
var is_dead := false
var hp := HP
var _sprite: Sprite2D
var _shake := 0.0

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22, 44)
	cs.shape = r
	add_child(cs)
	_sprite = CampProps.picture("straw_man_0", Vector2(0, -1), 0)
	add_child(_sprite)

func _look() -> void:
	var k := 2 if is_dead else (1 if hp < HP else 0)
	_sprite.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/straw_man_%d.png" % k)

func _process(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 4.0)
	_sprite.rotation = sin(_shake * 22.0) * 0.16 * _shake

func take_damage(amount: int, _source: String) -> void:
	if is_dead:
		return
	_shake = 1.0
	var p := get_tree().get_first_node_in_group("player") as Player
	ParticleBurst.spawn_at(get_parent(), global_position + Vector2(0, -6), 8, Color("e8c270"), Color("c79a4a"), 30.0, 120.0, 0.45, 2, 240.0)
	if p == null or p.current_form.form_id != "bear":
		return
	hp -= amount
	if hp <= 0:
		is_dead = true
		set_deferred("collision_layer", 0)
		AudioManager.play_sfx("wall_break")
		ParticleBurst.spawn_at(get_parent(), global_position + Vector2(0, -10), 22, Color("e8c270"), Color("8f6830"), 60.0, 200.0, 0.7, 3, 300.0)
		broken.emit()
	_look()

func restore() -> void:
	is_dead = false
	hp = HP
	collision_layer = 8
	_shake = 0.6
	_look()
