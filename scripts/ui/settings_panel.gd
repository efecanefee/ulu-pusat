extends CanvasLayer
## Ayarlar penceresi (ana menüden ve duraklatma menüsünden açılır, üstte durur).
## Ses (genel, müzik, efekt), görüntü (tam ekran, çözünürlük, dikey eşitleme), tuş atama.
## Kullanım: var s := SettingsPanel.new(); add_child(s); s.closed.connect(...)

signal closed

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
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(460, 90)
	panel.size = Vector2(1000, 900)
	_root.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 34)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := Label.new()
	title.text = "AYARLAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	box.add_child(title)

	var lr := _row(box, "Dil / Language")
	var lang := OptionButton.new()
	lang.custom_minimum_size = Vector2(300, 48)
	lang.add_item("Türkçe")
	lang.add_item("English")
	lang.select(1 if st and st.language == "en" else 0)
	lang.item_selected.connect(func(i: int) -> void:
		_change("language", "en" if i == 1 else "tr", false)
		var s2 = _settings()
		if s2:
			s2.apply_language())
	lr.add_child(lang)

	_section(box, "Ses")
	_first = _slider(box, "Genel ses", st.master if st else 1.0, func(v: float) -> void: _change("master", v, true))
	_slider(box, "Müzik", st.music if st else 0.8, func(v: float) -> void: _change("music", v, true))
	_slider(box, "Efektler", st.sfx if st else 0.9, func(v: float) -> void: _change("sfx", v, true))

	_section(box, "Görüntü")
	_check(box, "Tam ekran", st.fullscreen if st else false, func(on: bool) -> void: _change("fullscreen", on, false))
	var row := _row(box, "Pencere boyutu")
	_res_button = OptionButton.new()
	_res_button.custom_minimum_size = Vector2(300, 48)
	for r in (st.resolutions() if st else []):
		_res_button.add_item("%d x %d" % [r.x, r.y])
	if st:
		_res_button.select(st.resolution)
	_res_button.item_selected.connect(func(i: int) -> void: _change("resolution", i, false))
	row.add_child(_res_button)
	_check(box, "Dikey eşitleme (V-Sync)", st.vsync if st else true, func(on: bool) -> void: _change("vsync", on, false))

	_section(box, "Tuşlar  (fare: sol tık savur, sağ tık ya da Shift savun · gamepad: A zıpla, X savur, RB savun)")
	if st:
		for a in st.rebindable():
			var r := _row(box, str(a[1]))
			var b := Button.new()
			b.custom_minimum_size = Vector2(300, 46)
			b.text = st.key_name(str(a[0]))
			b.pressed.connect(_start_rebind.bind(str(a[0])))
			r.add_child(b)
			_key_buttons[str(a[0])] = b

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 24)
	box.add_child(bottom)
	var reset := Button.new()
	reset.text = "Tuşları sıfırla"
	reset.custom_minimum_size = Vector2(280, 60)
	reset.pressed.connect(_reset_keys)
	bottom.add_child(reset)
	var back := Button.new()
	back.text = "Geri (Esc)"
	back.custom_minimum_size = Vector2(280, 60)
	back.pressed.connect(_close)
	bottom.add_child(back)


func _section(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color(0.95, 0.75, 0.4))
	parent.add_child(l)


func _row(parent: Control, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(560, 0)
	l.add_theme_font_size_override("font_size", 22)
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
	s.value_changed.connect(cb)
	h.add_child(s)
	return s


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
