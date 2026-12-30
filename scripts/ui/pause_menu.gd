extends CanvasLayer
## Esc ile açılan duraklatma menüsü. Oyun durur (get_tree().paused), menü çalışmaya devam eder.
## Düğmeler: Devam · Yeniden başla · (diğer moda geç) · Çık.
## Kullanım: var menu := PauseMenu.new(); menu.alt_scene_path = "..."; add_child(menu);
##           menu.restart_requested.connect(yeniden_baslat_fonksiyonu)

const UiStyle := preload("res://scripts/ui/ui_style.gd")

signal restart_requested
signal opened
signal closed

## Diğer moda geçiş düğmesi (boşsa gösterilmez).
var alt_scene_path: String = ""
var alt_scene_label: String = ""
var title_text: String = "DURAKLATILDI"
## Kavim seçim ekranı (boşsa düğme gösterilmez).
var tribe_scene_path: String = "res://scenes/main/tribe_select.tscn"
var equipment_scene_path: String = "res://scenes/main/equipment.tscn"
var menu_scene_path: String = "res://scenes/main/main_menu.tscn"

## Bölüme özel düğmeler: [[yazı, eylem], ...]. Doluysa "Yeniden başla" yerine bunlar çıkar.
var items: Array = []

var _root: Control
var _first_button: Button


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false


func is_open() -> bool:
	return _root.visible


func open() -> void:
	if is_open():
		return
	_root.visible = true
	get_tree().paused = true
	_first_button.grab_focus()
	_sfx("beep", -10.0, 0.8)
	opened.emit()


func close() -> void:
	if not is_open():
		return
	_root.visible = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var joy := event as InputEventJoypadButton
	var esc: bool = key != null and key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE
	var start: bool = joy != null and joy.pressed and joy.button_index == JOY_BUTTON_START
	if get_node_or_null("SettingsPanel") != null:
		return  # ayarlar açıkken Esc onu kapatır
	if esc or start:
		if is_open():
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# 2.1: maç arkada hafifçe kararır; soldan deri bir şerit kayarak gelir, üstünde başlık ve
	# kutusuz menü satırları (ana menüyle aynı dil).
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.01, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var band := Control.new()
	band.position = Vector2(0, 0)
	band.size = Vector2(640, 1080)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.draw.connect(func() -> void:
		UiStyle.draw_leather(band, Rect2(0, 0, 600, 1080), 0.96)
		var d0 := Color(0, 0, 0, 0.0)
		var d1 := Color(0, 0, 0, 0.55)
		band.draw_polygon(PackedVector2Array([Vector2(300, 0), Vector2(600, 0), Vector2(600, 1080), Vector2(300, 1080)]),
			PackedColorArray([d0, d1, d1, d0]))
		band.draw_polygon(PackedVector2Array([Vector2(600, 0), Vector2(640, 0), Vector2(640, 1080), Vector2(600, 1080)]),
			PackedColorArray([Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.6)]))
		var g := Color(0.93, 0.76, 0.42)
		band.draw_line(Vector2(598, 0), Vector2(598, 1080), Color(g, 0.85), 3.0)
		band.draw_line(Vector2(590, 0), Vector2(590, 1080), Color(g, 0.3), 1.0)
		for y in [120.0, 540.0, 960.0]:
			band.draw_colored_polygon(PackedVector2Array([Vector2(598, y - 12), Vector2(608, y), Vector2(598, y + 12), Vector2(588, y)]), g))
	_root.add_child(band)
	band.position.x = -640.0
	var tw := create_tween()
	tw.tween_property(band, "position:x", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var box := VBoxContainer.new()
	box.position = Vector2(70, 0)
	box.size = Vector2(500, 1080)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	band.add_child(box)

	var title := Label.new()
	title.text = title_text
	UiStyle.title(title, 50)
	box.add_child(title)
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(440, 30)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func() -> void:
		var g := Color(0.93, 0.76, 0.42)
		rule.draw_polygon(PackedVector2Array([Vector2(0, 14), Vector2(420, 14), Vector2(420, 15.5), Vector2(0, 15.5)]),
			PackedColorArray([Color(g, 0.85), Color(g, 0.0), Color(g, 0.0), Color(g, 0.85)]))
		rule.draw_colored_polygon(PackedVector2Array([Vector2(0, 8), Vector2(7, 14.75), Vector2(0, 21.5), Vector2(-7, 14.75)]), g))
	box.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	box.add_child(gap)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	var holder := MarginContainer.new()
	holder.add_theme_constant_override("margin_left", -40)
	holder.add_child(lines)
	box.add_child(holder)
	box = lines

	_first_button = _button(box, "Devam  (Esc)", close)
	for it in items:
		_button(box, str(it[0]), it[1])
	if items.is_empty():
		_button(box, "Yeniden başla", func() -> void:
			close()
			restart_requested.emit())
	if alt_scene_path != "":
		_button(box, alt_scene_label, func() -> void: _change_scene(alt_scene_path))
	if tribe_scene_path != "":
		_button(box, "Kavim değiştir", func() -> void: _change_scene(tribe_scene_path))
	if equipment_scene_path != "":
		_button(box, "Teçhizat", func() -> void: _change_scene(equipment_scene_path))
	_button(box, "Ayarlar", _open_settings)
	if menu_scene_path != "":
		_button(box, "Ana menü", func() -> void: _change_scene(menu_scene_path))
	_button(box, "Oyundan çık", func() -> void: get_tree().quit())


func _open_settings() -> void:
	var panel: CanvasLayer = load("res://scripts/ui/settings_panel.gd").new()
	panel.name = "SettingsPanel"
	add_child(panel)
	panel.connect("closed", func() -> void: _first_button.grab_focus())


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(520, 56)
	UiStyle.menu_button(b, 27)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _change_scene(path: String) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(path)


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)
