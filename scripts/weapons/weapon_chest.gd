class_name WeaponChest
extends Interactable

## A chest with a whole weapon. Each opens once per save (chest_id).

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

var chest_id := ""
var weapon_id := "short_sword"
var _sprite: Sprite2D
var opened := false

static func make(id: String, weapon: String, pos: Vector2) -> WeaponChest:
	var c := WeaponChest.new()
	c.chest_id = id
	c.weapon_id = weapon
	c.position = pos
	return c

func _ready() -> void:
	opened = GameState.chests_opened.has(chest_id)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(50, 40)
	cs.shape = r
	cs.position.y = -16
	add_child(cs)
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.position.y = -15
	add_child(_sprite)
	z_index = -1
	prompt_label = GamePopup.label("", 8, Color(1.0, 0.95, 0.6))
	prompt_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt_label.add_theme_constant_override("outline_size", 3)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.position = Vector2(-70, -50)
	prompt_label.size = Vector2(140, 12)
	add_child(prompt_label)
	super._ready()
	_look()

func _look() -> void:
	_sprite.texture = SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s.png" % ("chest_open" if opened else "chest"))

func get_prompt_text() -> String:
	return "" if opened else Settings.format_keys(tr("[E] Open the chest"))

func interact(by: Node2D) -> void:
	if opened or not (by is Player) or by.weak:
		return
	super.interact(by)
	opened = true
	GameState.open_chest(chest_id)
	_look()
	prompt_label.visible = false
	AudioManager.play_sfx("gate_open")
	ParticleBurst.spawn_at(get_parent(), global_position + Vector2(0, -18), 16, Color(1.0, 0.85, 0.4), Color.WHITE, 40.0, 130.0, 0.5, 3, 120.0)
	WeaponPickup.spawn.call_deferred(get_parent(), global_position + Vector2(0, -20), WeaponRegistry.make(weapon_id, true))
