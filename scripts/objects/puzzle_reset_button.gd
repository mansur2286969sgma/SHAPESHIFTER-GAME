class_name PuzzleResetButton
extends "res://scripts/objects/interactable.gd"

## Reusable puzzle reset button. Press [E] to restore linked HeavyBoxes and Cuttable ropes.

const CuttableScene = preload("res://scenes/objects/cuttable.tscn")
const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")

@export var target_paths: Array[NodePath] = []

var snapshots: Array[Dictionary] = []

func _ready() -> void:
	super._ready()
	SpriteLoaderClass.apply_object_sprite(self, "reset_button", [get_node_or_null("BaseRect"), get_node_or_null("BtnRect")], Vector2(24, 26))
	for p in target_paths:
		var node = get_node_or_null(p)
		if node == null:
			continue
		var snap = {
			"path": p,
			"parent": node.get_parent(),
			"name": node.name,
			"pos": node.global_position,
			"is_box": ("is_hanging" in node),
			"was_hanging": node.is_hanging if ("is_hanging" in node) else false,
			"is_cuttable": ("cuttable_type" in node),
			"cut_type": node.cuttable_type if ("cuttable_type" in node) else 0,
			"cut_size": node.object_size if ("object_size" in node) else Vector2(12, 60),
			"cut_target": node.target_object_path if ("target_object_path" in node) else NodePath(""),
		}
		snapshots.append(snap)

func get_prompt_text() -> String:
	return "[E] Reset Puzzle"

func interact(player: Node2D) -> void:
	super.interact(player)
	for snap in snapshots:
		var node = get_node_or_null(snap["path"])
		if snap["is_box"] and is_instance_valid(node):
			node.global_position = snap["pos"]
			node.velocity = Vector2.ZERO
			node.is_hanging = snap["was_hanging"]
			if "push_anchor_x" in node:
				node.push_anchor_x = node.global_position.x
		elif snap["is_cuttable"] and not is_instance_valid(node):
			var new_cut = CuttableScene.instantiate()
			new_cut.name = snap["name"]
			new_cut.cuttable_type = snap["cut_type"]
			new_cut.object_size = snap["cut_size"]
			new_cut.target_object_path = snap["cut_target"]
			snap["parent"].add_child(new_cut)
			new_cut.global_position = snap["pos"]
	
	if player and player.has_method("_show_feedback"):
		player._show_feedback("Puzzle Reset!", Color(0.4, 0.9, 1.0))
