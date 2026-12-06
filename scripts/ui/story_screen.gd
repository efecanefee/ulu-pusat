extends Control
## Hikâye ekranı (Aşama 8): ozanın anlattığı sayfalar. Metinler story_data.gd'de.
## Gösterilecek sahne Campaign.story_id, bittikten sonra açılacak sahne Campaign.story_next.
## Final zaferinden sonra iki son arasında seçim sorulur.
## Tuşlar: Enter / Space / sol tık sonraki sayfa · Esc sahneyi atla

const Campaign := preload("res://scripts/progression/campaign.gd")
const StoryData := preload("res://scripts/progression/story_data.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")

var _pages: Array = []
var _page: int = 0
var _title: Label
var _body: Label
var _hint: Label
var _choice_box: VBoxContainer
var _choosing: bool = false
var _time: float = 0.0
var _backdrop: Control
var _ending_shown: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	_build()
	_load_scene(Campaign.story_id)


func _load_scene(id: String) -> void:
	_pages = StoryData.SCENES.get(id, [])
	_page = 0
	if _pages.is_empty():
		_finish()
		return
	_show_page()


func _show_page() -> void:
	var p: Array = _pages[_page]
	var tribe := Tribes.get_by_id(Campaign.player_tribe_id())
	var boy: String = tribe.display_name if tribe else "Göktürkler"
	_title.text = str(p[0])
	_body.text = str(p[1]).replace("{boy}", boy)
	_hint.text = "Devam  (Enter · Space · tık)      Atla  (Esc)      %d / %d" % [_page + 1, _pages.size()]
	_body.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_body, "modulate:a", 1.0, 0.4)
	_sfx("beep", -16.0, 0.9)


func _next() -> void:
	if _choosing:
		return
	_page += 1
	if _page < _pages.size():
		_show_page()
	else:
		_finish()


func _finish() -> void:
	if Campaign.story_id == StoryData.CHOICE_AFTER and not _ending_shown:
		_show_choice()
		return
	if _ending_shown:
		get_tree().change_scene_to_file(Campaign.MENU_SCENE)
		return
	var next: String = Campaign.story_next if Campaign.story_next != "" else Campaign.MAP_SCENE
	get_tree().change_scene_to_file(next)


func _show_choice() -> void:
	_choosing = true
	_title.text = "Güç mü, sevgi mi?"
	_body.text = "Kayra'nın elinde birleşmiş Ulu Pusat. Karar senin."
	_hint.text = ""
	_choice_box.visible = true
	(_choice_box.get_child(0) as Button).grab_focus()


func _choose(ending_id: String) -> void:
	Campaign.set_ending("A" if ending_id == "ending_a" else "B")
	_choosing = false
	_choice_box.visible = false
	_ending_shown = true
	_backdrop.set_meta("dark", ending_id == "ending_b")
	_load_scene(ending_id)


func _unhandled_input(event: InputEvent) -> void:
	if _choosing:
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		match key.physical_keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_next()
			KEY_ESCAPE:
				_page = _pages.size()
				_finish()
		return
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_next()


func _process(delta: float) -> void:
	_time += delta
	_backdrop.queue_redraw()


# ---------------------------------------------------------------- arayüz

func _build() -> void:
	_backdrop = Control.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.draw.connect(_draw_backdrop)
	add_child(_backdrop)

	var panel := ColorRect.new()
	panel.color = Color(0, 0, 0, 0.55)
	panel.position = Vector2(260, 180)
	panel.size = Vector2(1400, 640)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)

	_title = _label(Vector2(300, 210), Vector2(1320, 80), 54)
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	_body = _label(Vector2(300, 310), Vector2(1320, 480), 30)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = _label(Vector2(300, 840), Vector2(1320, 40), 20)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.modulate = Color(0.75, 0.75, 0.8)

	_choice_box = VBoxContainer.new()
	_choice_box.position = Vector2(560, 560)
	_choice_box.add_theme_constant_override("separation", 20)
	_choice_box.visible = false
	add_child(_choice_box)
	for c in StoryData.CHOICES:
		var b := Button.new()
		b.text = str(c[0])
		b.custom_minimum_size = Vector2(800, 80)
		b.add_theme_font_size_override("font_size", 32)
		b.pressed.connect(_choose.bind(str(c[1])))
		_choice_box.add_child(b)


func _label(pos: Vector2, sz: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Basit bozkır: gece göğü, ay, tepeler, uzakta obalar. Çizimler Aşama 9'da gelecek.
func _draw_backdrop() -> void:
	var dark: bool = bool(_backdrop.get_meta("dark", false))
	var sky_top := Color(0.05, 0.06, 0.12) if not dark else Color(0.06, 0.02, 0.03)
	var sky_low := Color(0.18, 0.16, 0.26) if not dark else Color(0.25, 0.06, 0.05)
	var n: int = 24
	for i in n:
		var c: Color = sky_top.lerp(sky_low, float(i) / float(n - 1))
		_backdrop.draw_rect(Rect2(0, i * 45.0, 1920, 46), c)
	_backdrop.draw_circle(Vector2(1580, 170), 70, Color(0.95, 0.92, 0.8, 0.9) if not dark else Color(0.8, 0.2, 0.15, 0.9))
	for i in 40:
		var sx: float = fmod(i * 397.0, 1920.0)
		var sy: float = fmod(i * 173.0, 500.0)
		var a: float = 0.4 + 0.4 * sin(_time * 1.5 + i)
		_backdrop.draw_circle(Vector2(sx, sy), 1.8, Color(1, 1, 1, a))
	var far := PackedVector2Array([Vector2(0, 860)])
	var near := PackedVector2Array([Vector2(0, 950)])
	for x in range(0, 1921, 80):
		far.append(Vector2(x, 840 - 50 * sin(x * 0.004) - 20 * sin(x * 0.011)))
		near.append(Vector2(x, 930 - 30 * sin(x * 0.006 + 1.0)))
	far.append(Vector2(1920, 1080))
	far.append(Vector2(0, 1080))
	near.append(Vector2(1920, 1080))
	near.append(Vector2(0, 1080))
	_backdrop.draw_colored_polygon(far, Color(0.1, 0.1, 0.14))
	_backdrop.draw_colored_polygon(near, Color(0.06, 0.06, 0.08))
	for k in 3:  # obalar (çadırlar)
		var base := Vector2(300 + k * 110, 905 - k * 6)
		_backdrop.draw_colored_polygon(PackedVector2Array([base + Vector2(-40, 0), base + Vector2(0, -50), base + Vector2(40, 0)]),
			Color(0.14, 0.12, 0.12))


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)
