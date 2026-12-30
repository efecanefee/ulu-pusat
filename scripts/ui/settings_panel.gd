extends CanvasLayer
## Ayarlar penceresi (ana menüden ve duraklatma menüsünden açılır, üstte durur).
## Ses (genel, müzik, efekt), görüntü (tam ekran, çözünürlük, dikey eşitleme), tuş atama.
## Kullanım: var s := SettingsPanel.new(); add_child(s); s.closed.connect(...)

signal closed

const UiStyle := preload("res://scripts/ui/ui_style.gd")
const Difficulty := preload("res://scripts/managers/difficulty.gd")
const SpeechBox := preload("res://scripts/world/speech_box.gd")
const WorldQuality := preload("res://scripts/world/world_quality.gd")

var _root: Control
var _waiting_action: String = ""
var _key_buttons: Dictionary = {}
var _res_button: OptionButton
var _first: Control


func _settings():
	return get_node_or_null("/root/Settings")


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	if _first:
		_first.grab_focus()


func _build() -> void:
	var st = _settings()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	# İki sütunlu pencere: solda dil, ses ve görüntü; sağda tuşlar. 1080p ekrana rahat sığar.
	var panel := PanelContainer.new()
	panel.position = Vector2(200, 110)
	panel.size = Vector2(1520, 860)
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(0.96))
	_root.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 56)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 34)
	panel.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 18)
	margin.add_child(outer)

	var title := Label.new()
	title.text = "AYARLAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.title(title, 50)
	outer.add_child(title)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.85, 0.66, 0.32, 0.45)
	outer.add_child(rule)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 80)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(cols)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)

	_section(left, "Dil / Language")
	var lr := _row(left, "Dil")
	var lang := _option()
	lang.add_item("Türkçe")
	lang.add_item("English")
	lang.select(1 if st and st.language == "en" else 0)
	lang.item_selected.connect(func(i: int) -> void:
		_change("language", "en" if i == 1 else "tr", false)
		var s2 = _settings()
		if s2:
			s2.apply_language())
	lr.add_child(lang)
	var dr := _row(left, "Zorluk")
	var diff := _option()
	for n in Difficulty.NAMES:
		diff.add_item(tr(n))
	diff.select(clampi(int(st.difficulty) if st else Difficulty.DEFAULT, 0, Difficulty.NAMES.size() - 1))
	diff.item_selected.connect(func(i: int) -> void: _change("difficulty", i, false))
	diff.tooltip_text = tr("Kolay: vuruş rakibe kilitlenir. Normal ve Zor: vuruş baktığın yöne gider, rakipler daha uyanık.")
	dr.add_child(diff)

	_section(left, "Ses")
	_first = _slider(left, "Genel ses", st.master if st else 1.0, func(v: float) -> void: _change("master", v, true))
	_slider(left, "Müzik", st.music if st else 0.8, func(v: float) -> void: _change("music", v, true))
	_slider(left, "Efektler", st.sfx if st else 0.9, func(v: float) -> void: _change("sfx", v, true))

	_section(left, "Görüntü")
	_check(left, "Tam ekran", st.fullscreen if st else false, func(on: bool) -> void: _change("fullscreen", on, false))
	var row := _row(left, "Pencere boyutu")
	_res_button = _option()
	for r in (st.resolutions() if st else []):
		_res_button.add_item("%d x %d" % [r.x, r.y])
	if st:
		_res_button.select(st.resolution)
	_res_button.item_selected.connect(func(i: int) -> void: _change("resolution", i, false))
	row.add_child(_res_button)
	_check(left, "Dikey eşitleme (V-Sync)", st.vsync if st else true, func(on: bool) -> void: _change("vsync", on, false))

	var op := _row(left, "Açılış")
	var oq := _option()
	for n in ["3D", "Resimli"]:
		oq.add_item(tr(n))
	oq.select(1 if st and st.opening_pictures else 0)
	oq.item_selected.connect(func(i: int) -> void: _change("opening_pictures", i == 1, false))
	op.add_child(oq)

	_section(left, "3D bakış")
	_slider(left, "Bakış hızı", st.look_speed if st else 0.5, func(v: float) -> void: _change("look_speed", v, false))
	_check(left, "Dikey bakış ters", st.look_flip if st else false, func(on: bool) -> void: _change("look_flip", on, false))
	_check(left, "Basılı tutma: bir kez bas", st.hold_once if st else false, func(on: bool) -> void: _change("hold_once", on, false))

	_section(right, "Tuşlar")
	if st:
		for a in st.rebindable():
			var r := _row(right, str(a[1]))
			var b := Button.new()
			b.custom_minimum_size = Vector2(300, 50)
			b.add_theme_font_size_override("font_size", 22)
			b.text = st.key_name(str(a[0]))
			b.pressed.connect(_start_rebind.bind(str(a[0])))
			r.add_child(b)
			_key_buttons[str(a[0])] = b
	var help := Label.new()
	help.text = "Fare: sol tık savur, sağ tık savun.  Gamepad: A zıpla, X savur, RB savun, Y boy hareketi."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size = Vector2(600, 0)
	help.add_theme_font_size_override("font_size", 19)
	help.modulate = Color(0.78, 0.75, 0.7)
	right.add_child(help)

	_section(right, "3D bölümler")
	var gr := _row(right, "Görüntü kalitesi")
	var gq := _option()
	for n in WorldQuality.NAMES:
		gq.add_item(tr(n))
	gq.select(clampi(int(st.graphics) if st else WorldQuality.DEFAULT, 0, 2))
	gq.item_selected.connect(func(i: int) -> void: _change("graphics", i, false))
	gr.add_child(gq)
	var tr_row := _row(right, "Konuşma yazısı")
	var ts := _option()
	for n in SpeechBox.NAMES:
		ts.add_item(tr(n))
	ts.select(clampi(int(st.talk_size) if st else 1, 0, 2))
	ts.item_selected.connect(func(i: int) -> void: _change("talk_size", i, false))
	tr_row.add_child(ts)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 28)
	outer.add_child(bottom)
	var reset := Button.new()
	reset.text = "Tuşları sıfırla"
	reset.custom_minimum_size = Vector2(340, 64)
	reset.add_theme_font_size_override("font_size", 26)
	reset.pressed.connect(_reset_keys)
	bottom.add_child(reset)
	var back := Button.new()
	back.text = "Geri  (Esc)"
	back.custom_minimum_size = Vector2(340, 64)
	back.add_theme_font_size_override("font_size", 26)
	back.pressed.connect(_close)
	bottom.add_child(back)


func _option() -> OptionButton:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(300, 50)
	o.add_theme_font_size_override("font_size", 22)
	o.get_popup().add_theme_font_size_override("font_size", 22)
	return o


func _section(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	UiStyle.title(l, 25, Color(0.95, 0.75, 0.4))
	l.add_theme_constant_override("outline_size", 4)
	if parent.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 6)
		parent.add_child(gap)
	parent.add_child(l)


func _row(parent: Control, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(300, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 23)
	h.add_child(l)
	parent.add_child(h)
	return h


func _slider(parent: Control, text: String, value: float, cb: Callable) -> Control:
	var h := _row(parent, text)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(300, 40)
	_style_slider(s)
	s.value_changed.connect(cb)
	h.add_child(s)
	return s


## Altın dolgulu kaydırıcı (varsayılan beyaz/gri yerine oyunun renkleri).
func _style_slider(s: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.03, 0.025, 0.02, 0.9)
	track.border_color = Color(0.55, 0.42, 0.22, 0.9)
	track.set_border_width_all(1)
	track.set_corner_radius_all(5)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.86, 0.68, 0.3)
	fill.set_corner_radius_all(5)
	fill.content_margin_top = 5
	fill.content_margin_bottom = 5
	var fill_hi := fill.duplicate() as StyleBoxFlat
	fill_hi.bg_color = Color(1.0, 0.82, 0.45)
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill_hi)


func _check(parent: Control, text: String, on: bool, cb: Callable) -> void:
	var h := _row(parent, text)
	var c := CheckButton.new()
	c.button_pressed = on
	c.toggled.connect(cb)
	h.add_child(c)


func _change(prop: String, value: Variant, audio: bool) -> void:
	var st = _settings()
	if st == null:
		return
	st.set(prop, value)
	if audio:
		st.apply_audio()
		var sfx := get_node_or_null("/root/Sfx")
		if sfx and prop != "music":
			sfx.call("play", "beep", -8.0, 1.0)
	else:
		st.apply_video()
	st.save_settings()


func _start_rebind(action: String) -> void:
	_waiting_action = action
	(_key_buttons[action] as Button).text = "Bir tuşa bas..."


func _reset_keys() -> void:
	var st = _settings()
	if st == null:
		return
	st.reset_keys()
	for a in _key_buttons:
		(_key_buttons[a] as Button).text = st.key_name(a)


func _close() -> void:
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if _waiting_action != "":
		var st = _settings()
		if key.physical_keycode != KEY_ESCAPE and st:
			st.rebind(_waiting_action, key.physical_keycode)
		(_key_buttons[_waiting_action] as Button).text = st.key_name(_waiting_action) if st else "-"
		_waiting_action = ""
		get_viewport().set_input_as_handled()
		return
	if key.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()
