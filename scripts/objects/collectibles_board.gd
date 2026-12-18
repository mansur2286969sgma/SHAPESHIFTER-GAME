class_name CollectiblesBoard
extends "res://scripts/objects/interactable.gd"

## Village board showing collectibles found and best times per level.

const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

signal board_opened(summary_text: String)

func _ready() -> void:
	super._ready()
	SpriteLoaderClass.apply_object_sprite(self, "hub_board", [get_node_or_null("Post"), get_node_or_null("BoardRect")], Vector2(56, 48))

func get_prompt_text() -> String:
	return "[E] Read Progress Board"

func interact(player: Node2D) -> void:
	super.interact(player)
	var lines: Array[String] = [tr("--- VILLAGE PROGRESS BOARD ---")]
	for lvl_id in GameState.LEVEL_ORDER:
		var lvl_name = GameState.LEVEL_NAMES.get(lvl_id, lvl_id)
		var total = GameState.LEVEL_TOTAL_COLLECTIBLES.get(lvl_id, 0)
		var found = GameState.get_collected_for_level(lvl_id).size()
		var best = GameState.get_best_time(lvl_id)
		var best_str = "%.1fs" % best if best >= 0.0 else "--"
		var status = "✓" if GameState.is_level_completed(lvl_id) else ("Open" if GameState.is_level_unlocked(lvl_id) else "Locked")
		lines.append(tr("%s [%s] | Collectibles: %d/%d | Best: %s") % [tr(lvl_name), tr(status), found, total, best_str])
	
	board_opened.emit("\n".join(lines))
