class_name BuildPanel
extends GamePopup

## The carpenter asks what to build: two pictures, what it gives, what it costs.

signal chosen(id: String)

static func open(host: Node, ids: Array) -> BuildPanel:
	var p := BuildPanel.new()
	p.set_meta("ids", ids)
	host.add_child(p)
	return p

func _ready() -> void:
	build_frame("What do we build?", 400)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var first: Button = null
	for id in get_meta("ids"):
		var spec: Dictionary = BuildingSite.PLANS[id]
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(178, 0)
		row.add_child(col)
		var pic := TextureRect.new()
		pic.texture = CampProps.SpriteLoaderClass.load_texture_safe("res://assets/sprites/objects/%s_2.png" % id)
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.custom_minimum_size = Vector2(178, 112)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		col.add_child(pic)
		for l in [[spec["name"], 11, Color("ffd873")], [spec["about"], 8, UIStyle.CREAM]]:
			var t := label(l[0], l[1], l[2])
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(t)
		var cost := label(tr("Three days: %d stone, %d wood") % [spec["stone"], spec["wood"]], 8, Color("c8d4b0"))
		cost.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(cost)
		var b := button("Build this", func():
			chosen.emit(id)
			queue_free())
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(80, 16)
		col.add_child(b)
		if first == null:
			first = b
	var no := button("Not now", queue_free)
	no.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(no)
	first.grab_focus.call_deferred()
