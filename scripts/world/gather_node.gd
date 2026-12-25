class_name GatherNode
extends StaticBody2D

## A young pine or a boulder in the open world. A few blows and it gives wood or stone.
## The right tool is twice as fast: an axe for trees, a mace for stone, the Bear for both.
## It grows back after REGROW days (GameState.world.gone).

signal gathered(what: String, amount: int)

const REGROW := 2
const HP := {"wood": 8, "stone": 10}
const GIVES := {"wood": 4, "stone": 3}

var id := ""
var what := "wood"
var hp := 8
var is_dead := false
var _art := "pine_0"
var _sprite: Sprite2D
var _rest: Sprite2D
var _shake := 0.0

static func make(kind: String, pos: Vector2, look := 0) -> GatherNode:
	var g := GatherNode.new()
	g.what = kind
	g.position = pos
	g.id = "%s_%d_%d" % [kind, int(pos.x), int(pos.y)]
	g._art = "pine_%d" % (look % 2) if kind == "wood" else "ore"
	return g

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	z_index = -3
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(18, 80) if what == "wood" else Vector2(40, 30)
	cs.shape = r
	cs.position.y = -r.size.y * 0.5
	add_child(cs)
	_rest = CampProps.picture("stump" if what == "wood" else "ore_2", Vector2(0, -6 if what == "wood" else -17), 0)
	add_child(_rest)
	_sprite = CampProps.picture(_art if what == "wood" else "ore_0", Vector2(0, -51 if what == "wood" else -17), 0)
	if what == "wood":               # it turns around its foot when it falls
		_sprite.offset = Vector2(0, -51)
		_sprite.position = Vector2(0, 0)
	add_child(_sprite)
	refresh()

## Stands or not, by the calendar
func refresh() -> void:
	var gone: Dictionary = GameState.world["gone"]
	if gone.has(id) and int(GameState.world["day"]) - int(gone[id]) >= REGROW:
		gone.erase(id)
	is_dead = gone.has(id)
	hp = HP[what]
	collision_layer = 0 if is_dead else 8
	_sprite.visible = not is_dead
	_sprite.rotation = 0.0
	_sprite.modulate.a = 1.0
	_rest.visible = is_dead
	if what == "stone":
		_sprite.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/ore_0.png")

func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 4.0)
		_sprite.rotation = sin(_shake * 20.0) * (0.05 if what == "wood" else 0.03) * _shake

func _tool(p: Player) -> int:
	if p == null:
		return 1
	if p.current_form.form_id == "bear":
		return 2
	var w: String = str(p.weapons.current().get("id", "")) if p.weapons.armed() else ""
	return 2 if (what == "wood" and w == "axe") or (what == "stone" and w == "mace") else 1

func take_damage(amount: int, _source: String) -> void:
	if is_dead:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	hp -= clampi(amount, 1, 3) * _tool(p)
	_shake = 1.0
	var col := [Color("a88058"), Color("4a9a62")] if what == "wood" else [Color("b8c0d2"), Color("7f87a0")]
	ParticleBurst.spawn_at(get_parent(), position + Vector2(0, -24), 7, col[0], col[1], 30.0, 120.0, 0.4, 2, 240.0)
	AudioManager.play_sfx("attack_hit" if what == "wood" else "worm_clang", 0.15)
	if what == "stone" and hp <= HP[what] / 2:
		_sprite.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/ore_1.png")
	if hp <= 0:
		_fall(p)

func _fall(p: Player) -> void:
	is_dead = true
	set_deferred("collision_layer", 0)
	GameState.world["gone"][id] = int(GameState.world["day"])
	_shake = 0.0
	_rest.visible = true
	var side := signf(position.x - p.global_position.x) if p else 1.0
	if what == "wood":
		var tw := create_tween()
		tw.tween_property(_sprite, "rotation", side * PI * 0.5, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(_land.bind(side))
		tw.tween_property(_sprite, "modulate:a", 0.0, 0.3)
	else:
		_sprite.visible = false
		_land(0.0)

func _land(side: float) -> void:
	AudioManager.play_sfx("wall_break")
	for i in 3:
		ParticleBurst.spawn_at(get_parent(), position + Vector2(side * (15.0 + i * 30.0), -6), 8, Color("a88058") if what == "wood" else Color("b8c0d2"), Color("4a9a62") if what == "wood" else Color("5f6680"), 30.0, 130.0, 0.5, 3, 260.0)
	GameState.world[what] = int(GameState.world[what]) + GIVES[what]
	gathered.emit(what, GIVES[what])
