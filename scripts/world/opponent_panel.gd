class_name OpponentPanel
extends GamePopup

## Who to play with. A star marks those already beaten; everyone is open from the start.

signal chosen(id: String)

const NAMES := {"villager": "Townsman", "carpenter": "Carpenter", "trainer": "Old Warrior", "bear_man": "Bear Man", "daughter": "Warrior's Daughter"}
const ABOUT := {
	"arm": {"villager": "Weak, but tries hard", "carpenter": "Slow and heavy, never gets tired", "trainer": "Cunning: his jerk may be a trick", "bear_man": "Two of them against you"},
	"axe": {"villager": "Hits the target. Sometimes", "carpenter": "Knows axes better than people", "daughter": "Doesn't miss"},
}

static func open(host: Node, title: String, ids: Array, beaten: int) -> OpponentPanel:
	var p := OpponentPanel.new()
	p.set_meta("title", title)
	p.set_meta("ids", ids)
	p.set_meta("beaten", beaten)
	host.add_child(p)
	return p

func _ready() -> void:
	build_frame(get_meta("title"), 300)
	var about: Dictionary = ABOUT["arm" if get_meta("title") == "Arm wrestling" else "axe"]
	var first: Button = null
	var i := 0
	for id in get_meta("ids"):
		i += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		var pic := TextureRect.new()
		pic.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/portraits/%s.png" % id)
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(pic)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		row.add_child(col)
		var won: bool = i <= int(get_meta("beaten"))
		var n := label(tr(NAMES[id]) + ("  *" if won else ""), 11, Color("ffd873") if won else UIStyle.CREAM)
		n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		col.add_child(n)
		col.add_child(label(about[id], 8, Color("c8b8a0")))
		var b := button("Play", func():
			chosen.emit(id)
			queue_free())
		b.custom_minimum_size = Vector2(56, 16)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		if first == null:
			first = b
	var no := button("Not now", queue_free)
	no.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(no)
	first.grab_focus.call_deferred()
