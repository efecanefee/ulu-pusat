extends Control
## Maç sonu penceresi: büyük başlık (kazandın / kaybettin), ödül satırları, skor ve tıklanabilir düğmeler.
## Klavye kısayolları (R, Enter, M) maç yöneticisinde çalışmaya devam eder; düğmeler fareyle ve kolla da seçilir.
## Kullanım: var rp := ResultPanel.new(); ui.add_child(rp); rp.show_result(...); rp.hide_result()

const UiStyle := preload("res://scripts/ui/ui_style.gd")

const WIN_COLOR := Color(1.0, 0.85, 0.4)
const LOSE_COLOR := Color(1.0, 0.5, 0.42)

var _dim: ColorRect
var _panel: PanelContainer
var _box: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


## lines: başlığın altındaki satırlar (ödül vb.); buttons: [[yazı, Callable], ...] (ilki seçili gelir).
func show_result(title: String, won: bool, lines: Array, score_text: String, buttons: Array) -> void:
	for c in get_children():
		c.queue_free()
	# Tam ekranı kapla (CanvasLayer altında çapa her zaman güvenilir değil; boyutu açıkça ver).
	var vs: Vector2 = get_viewport_rect().size
	position = Vector2.ZERO
	size = vs
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.015, 0.01, 0.55)
	_dim.size = vs
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	var center := CenterContainer.new()
	center.size = vs
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	var sb: StyleBox = UiStyle.panel_box(0.9)
	if sb is StyleBoxFlat:
		(sb as StyleBoxFlat).border_color = (WIN_COLOR if won else LOSE_COLOR).darkened(0.15)
		(sb as StyleBoxFlat).set_border_width_all(3)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.custom_minimum_size = Vector2(980, 0)
	center.add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 60)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 40)
	_panel.add_child(margin)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 14)
	margin.add_child(_box)

	var t := _label(title, 76, WIN_COLOR if won else LOSE_COLOR)
	UiStyle.outline(t, 8)
	if score_text != "":
		var s := _label(score_text, 40, Color(0.96, 0.92, 0.84))
		UiStyle.outline(s, 5)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.85, 0.66, 0.32, 0.45)
	_box.add_child(rule)
	for line in lines:
		var l := _label(str(line), 30, Color(1.0, 0.86, 0.55))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(860, 0)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	_box.add_child(gap)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	_box.add_child(row)
	var first: Button = null
	for it in buttons:
		var b := Button.new()
		b.text = str(it[0])
		b.custom_minimum_size = Vector2(380, 70)
		b.add_theme_font_size_override("font_size", 27)
		b.pressed.connect(it[1])
		row.add_child(b)
		if first == null:
			first = b
	visible = true
	# Yumuşak beliriş (ağır çekimden etkilenmez).
	modulate.a = 0.0
	_panel.pivot_offset = _panel.size * 0.5
	var tw := create_tween().set_ignore_time_scale(true).set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.3)
	if first:
		var fb: Button = first
		(func() -> void:
			if is_instance_valid(fb) and fb.is_inside_tree():
				fb.grab_focus()).call_deferred()


func hide_result() -> void:
	visible = false
	for c in get_children():
		c.queue_free()


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	_box.add_child(l)
	return l
