class_name PlayerInput
extends RefCounted

## Thin wrapper over Input for gameplay actions.
## While `locked` is true (e.g. the form wheel is open) movement and action
## inputs read as neutral, so WASD can steer the wheel without moving the hero.

static var locked: bool = false
## Somebody else moves the hero (the Bear out of control): only puppet_axis counts
static var puppet: bool = false
static var puppet_axis: float = 0.0

static func get_axis(neg: StringName, pos: StringName) -> float:
	if puppet and not locked:
		return puppet_axis if neg == &"move_left" else 0.0
	return 0.0 if locked else Input.get_axis(neg, pos)

static func get_vector(l: StringName, r: StringName, u: StringName, d: StringName) -> Vector2:
	return Vector2.ZERO if locked or puppet else Input.get_vector(l, r, u, d)

static func is_action_pressed(action: StringName) -> bool:
	return false if locked or puppet else Input.is_action_pressed(action)

static func is_action_just_pressed(action: StringName) -> bool:
	return false if locked or puppet else Input.is_action_just_pressed(action)

static func is_action_just_released(action: StringName) -> bool:
	# Releases are always passed through so held states (dive aim, jump cut) never get stuck.
	return Input.is_action_just_released(action)
