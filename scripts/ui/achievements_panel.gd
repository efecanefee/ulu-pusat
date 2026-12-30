extends CanvasLayer
## Başarımlar ve istatistikler penceresi (ana menüden açılır). Esc ya da "Geri" ile kapanır.

signal closed

const Achievements := preload("res://scripts/progression/achievements.gd")
const UiStyle := preload("res://scripts/ui/ui_style.gd")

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
	panel.position = Vector2(230, 60)
	panel.size = Vector2(1460, 960)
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
	UiStyle.title(title, 44)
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
	# 2.1: üçlü kart ızgarası; her kartta mühür madalyonu (açılınca altın ve parlak, kilitliyken sönük).
	var list := GridContainer.new()
	list.columns = 3
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("h_separation", 14)
	list.add_theme_constant_override("v_separation", 14)
	scroll.add_child(list)
	for a in Achievements.LIST:
		list.add_child(_row(str(a[1]), str(a[2]), Achievements.is_unlocked(str(a[0]))))

	_back = Button.new()
	_back.text = "Geri"
	_back.custom_minimum_size = Vector2(300, 60)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.add_theme_font_size_override("font_size", 26)
	UiStyle.ornate_button(_back)
	_back.pressed.connect(_close)
	box.add_child(_back)


func _row(name_text: String, desc: String, done: bool) -> Control:
	var card := Control.new()
	card.custom_minimum_size = Vector2(400, 118)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not done:
		card.self_modulate = Color(0.62, 0.6, 0.58)  # kilitli: çerçeve sönük (yazılar okunur kalır)
	card.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, card.size)
		UiStyle.draw_leather(card, r.grow(-6), 0.95 if done else 0.7, Color.WHITE if done else Color(0.6, 0.6, 0.62))
		card.draw_style_box(UiStyle.frame_box("frame_card_on" if done else "frame_card", 32.0), r)
		var c := Vector2(58, card.size.y * 0.5)
		var gold := Color(0.95, 0.78, 0.42)
		card.draw_circle(c, 33.0, Color(0, 0, 0, 0.6))
		card.draw_circle(c, 29.0, Color(0.36, 0.24, 0.08) if done else Color(0.13, 0.12, 0.12))
		card.draw_arc(c, 29.0, 0.0, TAU, 40, gold if done else Color(0.45, 0.43, 0.4), 2.5, true)
		card.draw_arc(c, 23.0, 0.0, TAU, 40, Color(gold, 0.45) if done else Color(0.3, 0.3, 0.3), 1.2, true)
		# Sekiz köşeli yıldız (başarı mührü).
		var pts := PackedVector2Array()
		for k in 16:
			var a: float = k * TAU / 16.0 - PI * 0.5
			pts.append(c + Vector2.from_angle(a) * (15.0 if k % 2 == 0 else 7.0))
		card.draw_colored_polygon(pts, Color(1.0, 0.88, 0.55) if done else Color(0.32, 0.31, 0.3))
		if not done:
			card.draw_circle(c, 4.0, Color(0.13, 0.12, 0.12)))
	var v := VBoxContainer.new()
	v.position = Vector2(104, 18)
	v.size = Vector2(270, 90)
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	card.resized.connect(func() -> void: v.size = Vector2(card.size.x - 120, card.size.y - 30))
	var n := Label.new()
	n.text = tr(name_text)
	if UiStyle.title_font():
		n.add_theme_font_override("font", UiStyle.title_font())
	n.add_theme_font_size_override("font_size", 21)
	n.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5) if done else Color(0.62, 0.6, 0.58))
	v.add_child(n)
	var d := Label.new()
	d.text = tr(desc)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(250, 0)
	d.add_theme_font_size_override("font_size", 17)
	d.modulate = Color(0.92, 0.9, 0.86) if done else Color(0.6, 0.6, 0.6)
	v.add_child(d)
	return card


func _close() -> void:
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()
