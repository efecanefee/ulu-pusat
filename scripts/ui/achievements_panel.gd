extends CanvasLayer
## Başarımlar ve istatistikler penceresi (ana menüden açılır). Esc ya da "Geri" ile kapanır.

signal closed

const Achievements := preload("res://scripts/progression/achievements.gd")

var _back: Button


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_back.grab_focus()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(360, 70)
	panel.size = Vector2(1200, 940)
	root.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)

	var title := Label.new()
	title.text = "%s  (%d / %d)" % [tr("BAŞARIMLAR"), Achievements.unlocked_count(), Achievements.LIST.size()]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	box.add_child(title)

	# İstatistikler tek satırda.
	var parts: PackedStringArray = []
	for st in Achievements.STATS:
		parts.append("%s: %d" % [tr(str(st[1])), Achievements.get_stat(str(st[0]))])
	var stats := Label.new()
	stats.text = "   ·   ".join(parts)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.add_theme_font_size_override("font_size", 21)
	stats.modulate = Color(0.85, 0.85, 0.9)
	box.add_child(stats)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 660)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for a in Achievements.LIST:
		list.add_child(_row(str(a[1]), str(a[2]), Achievements.is_unlocked(str(a[0]))))

	_back = Button.new()
	_back.text = "Geri"
	_back.custom_minimum_size = Vector2(300, 60)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.add_theme_font_size_override("font_size", 28)
	_back.pressed.connect(_close)
	box.add_child(_back)


func _row(name_text: String, desc: String, done: bool) -> Control:
	var row := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.11, 0.06, 0.9) if done else Color(0.08, 0.08, 0.09, 0.8)
	sb.border_color = Color(0.95, 0.75, 0.35) if done else Color(0.3, 0.3, 0.33)
	sb.border_width_left = 4
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	row.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	row.add_child(v)
	var n := Label.new()
	n.text = ("✓  " if done else "○  ") + tr(name_text)
	n.add_theme_font_size_override("font_size", 26)
	n.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5) if done else Color(0.6, 0.6, 0.64))
	v.add_child(n)
	var d := Label.new()
	d.text = tr(desc)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 19)
	d.modulate = Color(0.9, 0.9, 0.9) if done else Color(0.6, 0.6, 0.62)
	v.add_child(d)
	return row


func _close() -> void:
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()
