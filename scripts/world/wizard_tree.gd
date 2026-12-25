class_name WizardTree
extends RefCounted

## The wizard's tree: every shard of the pendant gives it three new leaves. Four branches,
## the lower leaf first. Leaves can be moved at any time.
## GameState.world.friends.tree = [ids]

const LEAVES_A_SHARD := 3
## id: [branch, height, name, what it does]
const SKILLS := {
	"croc_1": [0, 0, "Jaws", "The crocodile's bite: claw, claw, then the heavy attack with empty hands. It catches and holds an enemy."],
	"croc_2": [0, 1, "Dead grip", "The bite holds twice as long. A boss needs longer to shake you off."],
	"croc_3": [0, 2, "Throw", "Press attack while you hold: the enemy flies away and knocks down everyone he meets."],
	"turtle_1": [1, 0, "Shell", "The turtle's shell instead of arms: a block that costs little. In the air, down and attack: fall on the shell."],
	"turtle_2": [1, 1, "Spikes", "Whoever strikes the shell gets hurt."],
	"turtle_3": [1, 2, "Catapult", "Jump while you hold the block: the shell throws you up high."],
	"bear_1": [2, 0, "Old friends", "The Bear gets angry half as fast."],
	"bear_2": [2, 1, "Roar", "When you turn into the Bear, everyone near is stunned."],
	"bear_3": [2, 2, "Thick fur", "The Bear takes 40% less damage."],
	"eagle_1": [3, 0, "Wide wings", "The eagle flies longer, and wings tire you less."],
	"eagle_2": [3, 1, "Wind under the wing", "Each hit in the air gives the eagle some of its strength back."],
	"eagle_3": [3, 2, "True dive", "A dive that finishes an enemy costs no heart."],
}
const BRANCHES := ["Crocodile", "Turtle", "Bear", "Eagle"]

static func grown() -> Array:
	var f: Dictionary = GameState.world["friends"]
	if not f.get("tree") is Array:
		f["tree"] = []
	return f["tree"]

static func has(id: String) -> bool:
	return id in grown()

static func shards() -> int:
	var f: Dictionary = GameState.world["friends"]
	var n := 0
	for k in [["hunt", 4], ["blue", 4], ["raid", 4]]:
		if f.get(k[0]) is Dictionary and int(f[k[0]].get("step", 0)) >= k[1]:
			n += 1
	return n

static func free_leaves() -> int:
	return shards() * LEAVES_A_SHARD - grown().size()

static func _below(id: String) -> String:
	var p := id.split("_")
	return "" if p[1] == "1" else "%s_%d" % [p[0], int(p[1]) - 1]

static func _above(id: String) -> String:
	var p := id.split("_")
	var up := "%s_%d" % [p[0], int(p[1]) + 1]
	return up if SKILLS.has(up) else ""

static func can_grow(id: String) -> bool:
	return not has(id) and free_leaves() > 0 and (_below(id) == "" or has(_below(id)))

static func grow(id: String) -> bool:
	if not can_grow(id):
		return false
	grown().append(id)
	_parts()
	return true

## Take a leaf back, together with those above it
static func pluck(id: String) -> void:
	if not has(id):
		return
	if _above(id) != "":
		pluck(_above(id))
	grown().erase(id)
	_parts()

## The first leaves of two branches are parts of the body
static func _parts() -> void:
	for p in [["croc_1", "croc_jaws", "head"], ["turtle_1", "turtle_shell", "shell"]]:
		if has(p[0]):
			if not p[1] in GameState.body_parts:
				GameState.unlock_body_part(p[1])
			GameState.equip_body_part(p[2], p[1])
		elif p[1] in GameState.body_parts and not GameState.test_mode:
			GameState.equip_body_part(p[2], "")
			GameState.body_parts.erase(p[1])
	GameState.save_progress()
