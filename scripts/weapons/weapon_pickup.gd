class_name WeaponPickup
extends Interactable

## A weapon lying on the ground. [E] takes it; with full hands it swaps places with the drawn one.

const LIFE := 90.0

var weapon: Dictionary = {}
var velocity := Vector2(0, -170)
var _t := 0.0
var _landed := false
var _icon: Sprite2D

static func spawn(parent: Node, pos: Vector2, w: Dictionary) -> WeaponPickup:
	var p: WeaponPickup = FoodPickup.new() if Food.is_food(w) else WeaponPickup.new()
	p.weapon = w
	p.position = pos
	parent.add_child(p)
	return p

func _ready() -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(44, 34)
	cs.shape = r
	add_child(cs)
	_icon = Sprite2D.new()
	_icon.texture = WeaponRegistry.icon(weapon["id"])
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.position.y = -8
	add_child(_icon)
	prompt_label = GamePopup.label("", 8, Color(1.0, 0.95, 0.6))
	prompt_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt_label.add_theme_constant_override("outline_size", 3)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.position = Vector2(-90, -50)
	prompt_label.size = Vector2(180, 12)
	prompt_label.z_index = 20
	add_child(prompt_label)
	super._ready()
	if Settings.lighting:
		Lighting.add_light(self, (Food.ALL[weapon["id"]] if Food.is_food(weapon) else WeaponRegistry.get_data(weapon["id"]))["color"], 0.5, 0.3)

func get_prompt_text() -> String:
	var worn := int(weapon["left"]) <= WeaponRegistry.WORN.y
	return Settings.format_keys("[E] %s%s" % [tr(WeaponRegistry.get_data(weapon["id"])["name"]), " " + tr("(nearly broken)") if worn else ""])

func interact(by: Node2D) -> void:
	if not (by is Player) or by.weak:
		return
	super.interact(by)
	var old: Dictionary = by.weapons.take(weapon)
	AudioManager.play_sfx("human_pickup")
	if not old.is_empty():
		WeaponPickup.spawn.call_deferred(get_parent(), global_position + Vector2(0, -6), old)
	queue_free()

func _physics_process(delta: float) -> void:
	_t += delta
	_icon.position.y = -8.0 + sin(_t * 3.0) * 2.0 if _landed else -8.0
	if _t > LIFE:
		modulate.a = 1.0 - (_t - LIFE)
		if _t > LIFE + 1.0:
			queue_free()
	if _landed:
		return
	velocity.y = minf(velocity.y + 900.0 * delta, 500.0)
	if velocity.x != 0.0 and not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(signf(velocity.x) * 14.0, 0), 2)).is_empty():
		velocity.x = 0.0
	_icon.rotation += delta * 7.0
	var from := global_position
	global_position += velocity * delta
	if velocity.y > 0.0:
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from + Vector2(0, -4), global_position + Vector2(0, 12), 2))
		if not hit.is_empty():
			global_position.y = hit["position"].y - 12.0
			_landed = true
			_icon.rotation = 0.0
