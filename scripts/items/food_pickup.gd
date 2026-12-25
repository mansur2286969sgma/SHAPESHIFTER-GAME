class_name FoodPickup
extends WeaponPickup

## Meat on the ground. A tap of [E] puts it into a free slot, holding [E] eats it on the spot.

const HOLD := 0.35

var _eater: Player = null
var _held := 0.0

func _ready() -> void:
	super._ready()
	_icon.scale = Vector2(0.65, 0.65)

func get_prompt_text() -> String:
	return Settings.format_keys(tr("[E] take · hold [E]: eat"))

func interact(by: Node2D) -> void:
	if not (by is Player) or by.weak or _eater != null:
		return
	interacted.emit(by)
	_eater = by
	_held = 0.0

func _process(delta: float) -> void:
	if _eater == null:
		return
	if Input.is_action_pressed("interact"):
		_held += delta
		queue_redraw()
		if _held >= HOLD:
			if Food.eat(_eater, weapon["id"]):
				queue_free()
			_stop()
		return
	# a short press: into a slot
	for i in 3:
		if GameState.weapon_slots[i].is_empty():
			GameState.set_weapon(i, weapon)
			_eater._show_feedback(tr(Food.ALL[weapon["id"]]["name"]), Food.ALL[weapon["id"]]["color"])
			AudioManager.play_sfx("human_pickup")
			queue_free()
			_stop()
			return
	_eater._show_feedback(tr("No free slot. Hold to eat."), Color(1.0, 0.8, 0.5))
	_stop()

func _stop() -> void:
	_eater = null
	_held = 0.0
	queue_redraw()

func _draw() -> void:
	if _held > 0.0:
		draw_rect(Rect2(-13, -32, 26, 4), Color(UIStyle.DARK, 0.9))
		draw_rect(Rect2(-12, -31, 24.0 * minf(1.0, _held / HOLD), 2), Color("d9e08a"))
