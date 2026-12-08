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

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.01, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	# Bronz çerçeveli pencere içinde başlık ve düğmeler.
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(0.9))
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 60)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 40)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)

	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	UiStyle.outline(title, 6)
	box.add_child(title)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.85, 0.66, 0.32, 0.45)
	box.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	box.add_child(gap)

	_first_button = _button(box, "Devam  (Esc)", close)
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
	b.custom_minimum_size = Vector2(480, 66)
	b.add_theme_font_size_override("font_size", 28)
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
