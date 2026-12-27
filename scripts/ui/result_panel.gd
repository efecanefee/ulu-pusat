extends Control
## Maç sonu penceresi: büyük başlık (kazandın / kaybettin), ödül satırları, skor ve tıklanabilir düğmeler.
## Klavye kısayolları (R, Enter, M) maç yöneticisinde çalışmaya devam eder; düğmeler fareyle ve kolla da seçilir.
## Kullanım: var rp := ResultPanel.new(); ui.add_child(rp); rp.show_result(...); rp.hide_result()

const UiStyle := preload("res://scripts/ui/ui_style.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")
## Maç bitince kısa süre tuşlar yok sayılır: vururken basılan Boşluk/Enter düğmeye basmasın.
const INPUT_GRACE := 1.6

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

	# 2.1: kutu yerine ekranı boydan boya geçen koyu bir kuşak; üstte ve altta altın çizgi, başlığın
	# arkasında kazanınca altın, kaybedince kızıl ışık. Başlık hafifçe büyükten küçülerek oturur.
	var col: Color = WIN_COLOR if won else LOSE_COLOR
	var band := Control.new()
	band.size = vs
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.draw.connect(func() -> void:
		var y0: float = vs.y * 0.5 - 250.0
		var y1: float = vs.y * 0.5 + 250.0
		var dk := Color(0.02, 0.012, 0.008, 0.9)
		var cl := Color(0.02, 0.012, 0.008, 0.0)
		band.draw_polygon(PackedVector2Array([Vector2(0, y0 - 60), Vector2(vs.x, y0 - 60), Vector2(vs.x, y0), Vector2(0, y0)]),
			PackedColorArray([cl, cl, dk, dk]))
		band.draw_rect(Rect2(0, y0, vs.x, y1 - y0), dk)
		band.draw_polygon(PackedVector2Array([Vector2(0, y1), Vector2(vs.x, y1), Vector2(vs.x, y1 + 60), Vector2(0, y1 + 60)]),
			PackedColorArray([dk, dk, cl, cl]))
		var cx: float = vs.x * 0.5
		for y in [y0, y1]:
			band.draw_polygon(PackedVector2Array([Vector2(cx - 700, y), Vector2(cx, y), Vector2(cx, y + 2), Vector2(cx - 700, y + 2)]),
				PackedColorArray([Color(col, 0.0), Color(col, 0.9), Color(col, 0.9), Color(col, 0.0)]))
			band.draw_polygon(PackedVector2Array([Vector2(cx, y), Vector2(cx + 700, y), Vector2(cx + 700, y + 2), Vector2(cx, y + 2)]),
				PackedColorArray([Color(col, 0.9), Color(col, 0.0), Color(col, 0.0), Color(col, 0.9)]))
			band.draw_colored_polygon(PackedVector2Array([Vector2(cx, y - 9), Vector2(cx + 9, y + 1), Vector2(cx, y + 11), Vector2(cx - 9, y + 1)]), col)
		# Başlığın arkasındaki ışık.
		for i in 8:
			var r: float = 520.0 - i * 55.0
			band.draw_set_transform(Vector2(cx, y0 + 120), 0.0, Vector2(1.0, 0.32))
			band.draw_circle(Vector2.ZERO, r, Color(col, 0.025))
		band.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	add_child(band)
	var center := CenterContainer.new()
	center.size = vs
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_panel.custom_minimum_size = Vector2(1100, 0)
	center.add_child(_panel)
	var margin := MarginContainer.new()
	_panel.add_child(margin)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	margin.add_child(_box)

	var t := _label(title, 84, col)
	UiStyle.title(t, 84, col)
	t.add_theme_constant_override("outline_size", 12)
	if score_text != "":
		var s := _label(score_text, 44, Color(0.96, 0.92, 0.84))
		UiStyle.title(s, 44, Color(0.96, 0.92, 0.84))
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
		b.add_theme_font_size_override("font_size", 25)
		UiStyle.ornate_button(b)
		# Uzun seçenek yazıları çerçevenin süslerine binmesin: genişlik yazıya göre büyür.
		var tw_: float = b.get_theme_font("font").get_string_size(b.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
		b.custom_minimum_size.x = maxf(380.0, tw_ + 110.0)
		b.pressed.connect(it[1])
		row.add_child(b)
		if first == null:
			first = b
	visible = true
	Campaign.block_input(get_tree(), INPUT_GRACE)
	# Yumuşak beliriş (ağır çekimden etkilenmez).
	modulate.a = 0.0
	_panel.pivot_offset = _panel.size * 0.5
	var tw := create_tween().set_ignore_time_scale(true).set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.3)
	t.pivot_offset = Vector2(550, 50)
	t.scale = Vector2.ONE * 1.25
	tw.tween_property(t, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if first:
		_arm_focus(first, INPUT_GRACE)


## Tuşlar bırakılmadan düğme seçilmez: vuruş tuşuna peş peşe basan oyuncu sonucu kaçırmasın.
## Bekleme bittiğinde son QUIET sn içinde tuşa basılmışsa biraz daha beklenir.
const QUIET := 0.6
var _last_press_ms: int = 0


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed():
		_last_press_ms = Time.get_ticks_msec()


func _arm_focus(fb: Button, wait: float) -> void:
	get_tree().create_timer(wait, true, false, true).timeout.connect(func() -> void:
		if not (is_instance_valid(fb) and fb.is_inside_tree() and visible):
			return
		var since: float = (Time.get_ticks_msec() - _last_press_ms) / 1000.0
		if since < QUIET:
			Campaign.block_input(get_tree(), QUIET - since + 0.05)
			_arm_focus(fb, QUIET - since + 0.05)
			return
		fb.grab_focus())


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
