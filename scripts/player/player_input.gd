class_name PlayerInput
extends RefCounted

## Thin wrapper over Input for gameplay actions.
## While `locked` is true (e.g. the form wheel is open) movement and action
## inputs read as neutral, so WASD can steer the wheel without moving the hero.

static var locked: bool = false

static func get_axis(neg: StringName, pos: StringName) -> float:
	return 0.0 if locked else Input.get_axis(neg, pos)

static func get_vector(l: StringName, r: StringName, u: StringName, d: StringName) -> Vector2:
	return Vector2.ZERO if locked else Input.get_vector(l, r, u, d)

static func is_action_pressed(action: StringName) -> bool:
	return false if locked else Input.is_action_pressed(action)

static func is_action_just_pressed(action: StringName) -> bool:
	return false if locked else Input.is_action_just_pressed(action)

static func is_action_just_released(action: StringName) -> bool:
	# Releases are always passed through so held states (dive aim, jump cut) never get stuck.
	return Input.is_action_just_released(action)
