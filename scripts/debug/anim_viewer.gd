class_name AnimViewer
extends Control

## Debug Animation Viewer scene.
## Lets the user cycle through all forms, enemies, NPCs, and static objects,
## previewing every animation at 1x, 2x, or 4x zoom, with frame counts and FPS.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const FormRegistryClass = preload("res://scripts/forms/form_registry.gd")

var entries: Array[Dictionary] = []
var current_entry_idx: int = 0
var current_anim_idx: int = 0
var preview_scale: int = 3

@onready var title_label: Label = $Margin/VBox/TitleLabel
@onready var entry_label: Label = $Margin/VBox/TopBar/EntryLabel
@onready var anim_label: Label = $Margin/VBox/AnimBar/AnimLabel
@onready var info_label: Label = $Margin/VBox/InfoLabel
@onready var anim_sprite: AnimatedSprite2D = $PreviewCenter/PreviewRoot/AnimatedSprite2D
@onready var static_sprite: Sprite2D = $PreviewCenter/PreviewRoot/StaticSprite2D
@onready var preview_bg: ColorRect = $PreviewCenter/PreviewBG

func _ready() -> void:
	_build_entries()
	$Margin/VBox/TopBar/PrevEntryBtn.pressed.connect(func(): _change_entry(-1))
	$Margin/VBox/TopBar/NextEntryBtn.pressed.connect(func(): _change_entry(1))
	$Margin/VBox/AnimBar/PrevAnimBtn.pressed.connect(func(): _change_anim(-1))
	$Margin/VBox/AnimBar/NextAnimBtn.pressed.connect(func(): _change_anim(1))
	$Margin/VBox/BottomBar/ReplayBtn.pressed.connect(_replay_current)
	$Margin/VBox/BottomBar/ScaleBtn.pressed.connect(_cycle_scale)
	$Margin/VBox/BottomBar/BackBtn.pressed.connect(_on_back_pressed)
	_refresh_view()

func _build_entries() -> void:
	entries.clear()
	var forms: Dictionary = FormRegistryClass.create_all_forms()
	var form_order: Array[String] = ["human", "bear", "fox", "bird", "fish", "tiger", "mole", "squirrel"]
	for fid in form_order:
		var form_res = forms.get(fid)
		if form_res:
			entries.append({
				"type": "animated",
				"name": "Form: " + String(form_res.display_name) + " (" + fid + ")",
				"folder": "res://assets/sprites/" + fid,
				"frame_size": form_res.frame_size,
				"animations": form_res.animations
			})
			if fid == "human":
				entries.append({
					"type": "animated",
					"name": "Form Variant: Human Female (human_female)",
					"folder": "res://assets/sprites/human_female",
					"frame_size": form_res.frame_size,
					"animations": form_res.animations
				})

	entries.append({
		"type": "animated",
		"name": "Enemy: Patrol Enemy",
		"folder": "res://assets/sprites/enemies/patrol_enemy",
		"frame_size": Vector2i(28, 28),
		"animations": {
			"idle": {"fps": 6.0, "loop": true},
			"run": {"fps": 9.0, "loop": true},
			"hurt": {"fps": 10.0, "loop": false}
		}
	})
	entries.append({
		"type": "animated",
		"name": "Enemy: Dummy Target",
		"folder": "res://assets/sprites/enemies/dummy_target",
		"frame_size": Vector2i(28, 48),
		"animations": {
			"idle": {"fps": 5.0, "loop": true},
			"hurt": {"fps": 10.0, "loop": false}
		}
	})
	for id in ["guide", "wizard", "bear_man", "elder", "woman"]:
		entries.append({"type": "animated", "name": "NPC: " + id, "folder": "res://assets/sprites/npcs/" + id, "frame_size": Vector2i(48, 48),
			"animations": {"idle": {"fps": 5.0, "loop": true}, "talk": {"fps": 6.0, "loop": true}}})
	for id in Foe.KINDS:
		entries.append({"type": "animated", "name": "Enemy: " + id, "folder": "res://assets/sprites/enemies/" + str(Foe.KINDS[id].get("folder", id)), "frame_size": Foe.KINDS[id]["frame"], "animations": Foe.ANIMS})
	entries.append({
		"type": "animated",
		"name": "NPC: Villager",
		"folder": "res://assets/sprites/npcs/villager",
		"frame_size": Vector2i(48, 48),
		"animations": {
			"idle": {"fps": 5.0, "loop": true}
		}
	})
	entries.append({
		"type": "animated",
		"name": "NPC: Upgrade Keeper",
		"folder": "res://assets/sprites/npcs/upgrade_keeper",
		"frame_size": Vector2i(48, 48),
		"animations": {
			"idle": {"fps": 5.0, "loop": true}
		}
	})

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_left"):
		_change_anim(-1)
	elif event.is_action_pressed("move_right"):
		_change_anim(1)
	elif event.is_action_pressed("move_up"):
		_change_entry(-1)
	elif event.is_action_pressed("move_down"):
		_change_entry(1)
	elif event.is_action_pressed("jump"):
		_replay_current()
	elif event.is_action_pressed("pause"):
		_on_back_pressed()

func _change_entry(delta: int) -> void:
	if entries.is_empty():
		return
	current_entry_idx = posmod(current_entry_idx + delta, entries.size())
	current_anim_idx = 0
	_refresh_view()

func _change_anim(delta: int) -> void:
	if entries.is_empty():
		return
	var entry: Dictionary = entries[current_entry_idx]
	var anim_keys: Array = entry["animations"].keys()
	if anim_keys.is_empty():
		return
	current_anim_idx = posmod(current_anim_idx + delta, anim_keys.size())
	_refresh_view()

func _replay_current() -> void:
	if anim_sprite and anim_sprite.visible and anim_sprite.sprite_frames:
		anim_sprite.frame = 0
		anim_sprite.play()

func _cycle_scale() -> void:
	if preview_scale == 2:
		preview_scale = 3
	elif preview_scale == 3:
		preview_scale = 4
	else:
		preview_scale = 2
	$Margin/VBox/BottomBar/ScaleBtn.text = "Zoom: %dx" % preview_scale
	_refresh_view()

func _refresh_view() -> void:
	if entries.is_empty():
		return
	var entry: Dictionary = entries[current_entry_idx]
	var anim_dict: Dictionary = entry["animations"]
	var anim_keys: Array = anim_dict.keys()
	var anim_name: String = String(anim_keys[current_anim_idx])
	var cfg: Dictionary = anim_dict[anim_name]
	var fsize: Vector2i = entry["frame_size"]

	entry_label.text = "[%d/%d] %s" % [current_entry_idx + 1, entries.size(), entry["name"]]
	anim_label.text = "Animation [%d/%d]: %s" % [current_anim_idx + 1, anim_keys.size(), anim_name]

	var sf: SpriteFrames = SpriteLoaderClass.build_sprite_frames(entry["folder"], fsize, anim_dict)
	anim_sprite.scale = Vector2(preview_scale, preview_scale)
	static_sprite.visible = false
	if sf != null and sf.has_animation(anim_name):
		anim_sprite.visible = true
		anim_sprite.sprite_frames = sf
		anim_sprite.play(anim_name)
		var fcount: int = sf.get_frame_count(anim_name)
		var fps: float = float(cfg.get("fps", 8.0))
		var loops: bool = bool(cfg.get("loop", true))
		info_label.text = "Folder: %s/%s.png\nFrame Size: %dx%d px | Frames: %d | FPS: %.1f | Loop: %s\nControls: [W/S or Up/Down] Change Entity | [A/D or Left/Right] Change Anim | [Space] Replay" % [
			entry["folder"], anim_name, fsize.x, fsize.y, fcount, fps, "Yes" if loops else "No"
		]
	else:
		anim_sprite.visible = false
		info_label.text = "Missing file: %s/%s.png (Fallback active)" % [entry["folder"], anim_name]

func _on_back_pressed() -> void:
	SceneLoader.change_scene(GameState.MAIN_MENU_SCENE)
