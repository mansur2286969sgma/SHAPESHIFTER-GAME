class_name DragonForm
extends BirdForm

## The blue dragon. The hero gets him at the very end of the story and keeps him.
## Attack: blue fire. Heavy attack: a roar that throws everyone back (in the last fight the
## warrior's daughter strikes from his back instead, see DragonSky).

const ROAR_WAIT := 3.0
## Called instead of the roar when somebody sits on his back
static var rider_strike := Callable()

var centered := true              # the picture hangs round the middle of the body
var _roar_at := -100.0

func _init() -> void:
	super._init()
	form_id = "dragon"
	display_name = "Dragon"
	form_color = Color(0.25, 0.55, 0.85)
	collider_size = Vector2(64, 58)
	frame_size = Vector2i(200, 200)
	animations = {
		"idle": {"frames": 6, "fps": 5.0, "loop": true}, "run": {"frames": 8, "fps": 12.0, "loop": true}, "fly": {"frames": 8, "fps": 11.0, "loop": true},
		"jump": {"frames": 8, "fps": 12.0, "loop": true}, "fall": {"frames": 8, "fps": 9.0, "loop": true}, "hurt": {"frames": 8, "fps": 14.0, "loop": true},
		"attack": {"frames": 8, "fps": 14.0, "loop": true}, "dash": {"frames": 8, "fps": 18.0, "loop": true},
	}
	flight_speed = 330.0
	flight_acceleration = 1500.0
	max_flight_time = 14.0
	move_speed = 260.0
	max_hp = 9
	power = 3
	stamina_cost = 45.0

func attack(player: CharacterBody2D) -> void:
	player.attack_cooldown_timer = 0.24
	var f := BlueFire.new()
	var up := PlayerInput.get_axis("move_up", "move_down")
	f.speed = Vector2(player.facing_direction, up * 0.5).normalized() * 560.0 + Vector2(player.velocity.x * 0.35, 0)
	f.position = player.global_position + Vector2(player.facing_direction * 58.0, -28.0)
	player.get_parent().add_child(f)
	player._play_sfx("fox_dash")

func heavy_action(player: CharacterBody2D) -> void:
	var now := Time.get_ticks_msec() * 0.001 * Engine.time_scale
	if rider_strike.is_valid():
		rider_strike.call()
		return
	if now - _roar_at < ROAR_WAIT:
		return
	_roar_at = now
	player.attack_cooldown_timer = 0.5
	player._play_sfx("yeti_roar")
	player.trigger_screen_shake(6.0, 0.35)
	ShockRing.spawn(player.get_parent(), player.global_position, Color(0.5, 0.85, 1.0), 170.0, 0.45, 4.0)
	for e in player.get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.global_position.distance_to(player.global_position) < 180.0 and e.has_method("take_damage"):
			e.take_damage(4, "Dragon Roar")
			if is_instance_valid(e) and e.has_method("apply_knockback"):
				e.apply_knockback(Vector2(signf(e.global_position.x - player.global_position.x) * 380.0, -240.0))


class BlueFire extends Node2D:
	var speed := Vector2.ZERO
	var damage := 2
	var _life := 0.85
	var _t := 0.0
	var _hit := {}

	func _ready() -> void:
		z_index = 7
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m

	func _physics_process(delta: float) -> void:
		_t += delta
		_life -= delta
		position += speed * delta
		queue_redraw()
		var r := 12.0 + _t * 16.0
		for e in get_tree().get_nodes_in_group("enemies"):
			if not (e is Node2D) or _hit.has(e.get_instance_id()) or ("is_dead" in e and e.is_dead) or not e.has_method("take_damage"):
				continue
			var half: Vector2 = (e.enemy_size if "enemy_size" in e else Vector2(24, 40)) * 0.5
			var d: Vector2 = (e.global_position - global_position).abs()
			if d.x < half.x + r and d.y < half.y + r:
				_hit[e.get_instance_id()] = true
				e.take_damage(damage, "Dragon Fire")
				ParticleBurst.spawn_at(get_parent(), global_position, 8, Color("9fe0ff"), Color.WHITE, 40.0, 140.0, 0.4, 3, 40.0)
				if e.is_in_group("boss"):
					queue_free()
					return
		if _life <= 0.0 or not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position - speed * delta, global_position, 2)).is_empty():
			ParticleBurst.spawn_at(get_parent(), global_position, 6, Color("9fe0ff"), Color("3f9be0"), 20.0, 80.0, 0.3, 2, 60.0)
			queue_free()

	func _draw() -> void:
		var back := -speed.normalized()
		for i in 7:
			var s := (15.0 + _t * 14.0) * (1.0 - i * 0.11)
			var c := back * i * 7.0 + back.orthogonal() * sin(_t * 26.0 + i * 1.4) * i * 1.1
			draw_rect(Rect2((c - Vector2(s, s) * 0.5).snapped(Vector2(2, 2)), Vector2(s, s).snapped(Vector2(2, 2))), [Color("eaffff"), Color("b6ecff"), Color("7fd0ff"), Color("4aa8ee"), Color("2f7fd0"), Color("2458a4"), Color("1c3a78")][i])
