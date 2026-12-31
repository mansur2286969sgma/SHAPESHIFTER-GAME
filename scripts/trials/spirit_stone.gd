class_name SpiritStone
extends Node2D

## A stone in the free world with the spirit of an animal on it. [E] starts its trial (SpiritTrial).

## where they stand: id -> [x, ground]
const PLACES := {"tiger": [1490.0, 170.0], "fox": [4180.0, 300.0], "squirrel": [6860.0, 300.0], "mole": [11645.0, 130.0], "fish": [14520.0, 330.0]}
const ASK := {"fox": "[E] the trail of the fox", "tiger": "[E] the mountain of the tiger", "squirrel": "[E] the wind of the squirrel", "mole": "[E] the burrow of the mole", "fish": "[E] the river of the pike"}

var id := "fox"
var _t := 0.0
var _ghost: AnimatedSprite2D

static func won(animal: String) -> bool:
	return animal in GameState.story_forms

static func place_all(level: WorldLevel) -> void:
	for k in PLACES:
		var s := SpiritStone.new()
		s.id = k
		s.position = Vector2(PLACES[k][0], PLACES[k][1])
		level.add_child(s)
		level.add_child(WorldSpot.make(s.position, ASK[k], func():
			GameState.run_from = s.position + Vector2(-40, 0)
			GameState.start_run(k)
			SceneLoader.change_scene(GameState.story_scene(Runs.LIST[k]["stage"]))))

## A see-through figure of cold light
static func light_up(s: CanvasItem) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/trials/spirit.gdshader")
	s.material = m

func _ready() -> void:
	z_index = -2
	var stone := CampProps.picture("spirit_stone", Vector2.ZERO, 0)
	stone.position.y = -stone.texture.get_height() * 0.5 + 3.0
	add_child(stone)
	var f: Resource = (load("res://scripts/forms/form_registry.gd")).create_all_forms()[id]
	_ghost = AnimatedSprite2D.new()
	_ghost.sprite_frames = StoryLevel.SpriteLoaderClass.build_sprite_frames("res://assets/sprites/" + id, f.frame_size, f.animations)
	_ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ghost.light_mask = 0
	light_up(_ghost)
	_ghost.position.y = -33.0 - f.frame_size.y * 0.5
	add_child(_ghost)
	_ghost.play("idle" if id != "fish" else "swim")
	if won(id):
		_ghost.modulate.a = 0.35
	elif Settings.lighting:
		Lighting.add_light(self, Color(0.45, 0.85, 1.0), 0.7, 0.9, Vector2(0, -50))

func _process(delta: float) -> void:
	_t += delta
	_ghost.offset.y = roundf(sin(_t * 2.0) * 2.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or won(id):
		return
	_ghost.flip_h = p.global_position.x < global_position.x
	var level := get_parent() as StoryLevel
	if level and p.global_position.distance_to(global_position) < 260.0 and is_visible_in_tree():
		level._hint("The spirit of an animal. Run its trial, and the animal is yours.", func(): return p.global_position.distance_to(global_position) > 420.0)
