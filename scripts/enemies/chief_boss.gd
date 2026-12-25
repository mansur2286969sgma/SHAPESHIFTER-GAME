class_name ChiefBoss
extends CaptainBoss

## The chief of the bandits. The commander's school, but his sword burns: where he lunges or lands,
## fire comes out of the ground a moment later.

func _init() -> void:
	folder = "chief"
	title = "Chief"
	strength = 92

func _rune(x: float, wait: float) -> void:
	if x < arena_left + 10.0 or x > arena_right - 10.0:
		return
	var r := FireRune.new()
	r.delay = wait
	r.position = Vector2(x, floor_y)
	get_parent().add_child(r)

func _landed() -> void:
	for i in (3 if _angry() else 2):
		for s in [-1.0, 1.0]:
			_rune(global_position.x + s * (58.0 + i * 46.0), 0.35 + i * 0.22)

func _lunged() -> void:
	for i in 5:
		_rune(global_position.x + facing * (30.0 + i * 52.0), 0.75 + i * 0.08)
