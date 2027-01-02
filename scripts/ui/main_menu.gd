extends Control
## Ana menü (Aşama 8): oyunun açılış ekranı.
##   Destan     : Başbuğluk Toyu (hikâye + 29 maç). Kayıt varsa "Devam et", ayrıca "Yeni destan".
##   Serbest maç: kavim seç, rastgele rakiple tek maç.
##   Antrenman  · Teçhizat · Çık

const WorldLoader := preload("res://scripts/world/world_loader.gd")
const Opening := preload("res://scripts/world/opening/opening.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const UiStyle := preload("res://scripts/ui/ui_style.gd")

const TRAINING_SCENE := "res://scenes/main/training.tscn"
const EQUIPMENT_SCENE := "res://scenes/main/equipment.tscn"

var _confirm_new: bool = false
var _new_button: Button
var _quit_button: Button
var _first: Button
var _time: float = 0.0
var _bg: Control


func _ready() -> void:
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", "bozkir")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	Campaign.in_match = false
	Campaign.choosing_tribe = false
	Campaign.from_map = false
	_build()
	_first.grab_focus()


func _build() -> void:
	# 2.1: anahtar resim bütün ekranı kaplar (yavaşça yaklaşır, fareyle hafif derinlik), üstünde
	# dolaşan ışık ve yükselen kıvılcımlar. Menü solda, resmin sakin tarafında; kutusuz satırlar.
	_glow = _radial()
	_bg = Control.new()
	_bg.size = Vector2(1920, 1080)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.draw.connect(_draw_bg)
	add_child(_bg)
	for i in 70:
		_embers.append(_ember(true))

	var stack := VBoxContainer.new()
	stack.position = Vector2(160, 0)
	stack.size = Vector2(760, 1080)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 4)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)

	if ResourceLoader.exists("res://assets/ui/logo.png"):
		var logo := TextureRect.new()
		logo.texture = load("res://assets/ui/logo.png")
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		logo.size = Vector2(600, 176)
		logo.position = Vector2(-42, 0)  # resmin kendi kenar boşluğu: harfler alt satırlarla hizalansın
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(600, 176)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(logo)
		stack.add_child(holder)
	else:
		var title := Label.new()
		title.text = "ULU PUSAT"
		UiStyle.title(title, 110)
		stack.add_child(title)
	var sub := Label.new()
	sub.text = tr("Başbuğluk Toyu")
	UiStyle.title(sub, 30, Color(0.92, 0.88, 0.8))
	sub.add_theme_constant_override("outline_size", 8)
	stack.add_child(sub)
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(560, 26)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func() -> void:
		var g := Color(0.93, 0.76, 0.42)
		rule.draw_polygon(PackedVector2Array([Vector2(0, 12), Vector2(520, 12), Vector2(520, 13.5), Vector2(0, 13.5)]),
			PackedColorArray([Color(g, 0.85), Color(g, 0.0), Color(g, 0.0), Color(g, 0.85)]))
		rule.draw_colored_polygon(PackedVector2Array([Vector2(0, 6), Vector2(7, 12.75), Vector2(0, 19.5), Vector2(-7, 12.75)]), g))
	stack.add_child(rule)
	var status := Label.new()
	status.add_theme_font_size_override("font_size", 21)
	status.add_theme_color_override("font_color", Color(0.9, 0.84, 0.7))
	status.add_theme_constant_override("outline_size", 6)
	status.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	stack.add_child(status)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 18)
	stack.add_child(spacer)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var box_holder := MarginContainer.new()
	box_holder.add_theme_constant_override("margin_left", -40)
	box_holder.add_child(box)
	stack.add_child(box_holder)

	var active: bool = Campaign.is_active() and not Campaign.is_finished()
	if active:
		var m: Dictionary = Campaign.current_match()
		_first = _button(box, "Destana devam et", _continue)
		status.text = tr("Sıradaki: %s · %s") % [tr(str(m["title"])), str(m["name"])]
		_new_button = _button(box, "Yeni destan", _new_campaign)
	else:
		_first = _button(box, "Destan" if not Campaign.is_finished() else "Yeni destan", _new_campaign)
		if Campaign.is_finished():
			status.text = tr("Destanı bitirdin (%s).") % tr({"A": "Destan Sonu", "B": "Karanlık Son", "C": "Gizli Son"}.get(Campaign.get_ending(), "Destan Sonu"))
	status.visible = status.text != ""
	_button(box, "Serbest maç", func() -> void: get_tree().change_scene_to_file(Campaign.TRIBE_SCENE))
	_button(box, "Antrenman", func() -> void: get_tree().change_scene_to_file(TRAINING_SCENE))
	_button(box, "3D yolculuk (deneme)", func() -> void: WorldLoader.open(get_tree(), "res://scenes/world/caravan_road.tscn", "Yola çıkılıyor"))
	_button(box, "Hun ordugâhı (deneme)", func() -> void: WorldLoader.open(get_tree(), "res://scenes/world/hun_visit.tscn", "Ordugâha varılıyor"))
	if Opening.wanted() and Opening.saved() > 0:              # yarıda kalan açılış
		_button(box, "3D açılışa devam et", _open_opening.bind(Opening.saved()))
	_button(box, "Teçhizat", func() -> void: get_tree().change_scene_to_file(EQUIPMENT_SCENE))
	_button(box, "Başarımlar", _open_achievements)
	_button(box, "Ayarlar", _open_settings)
	_quit_button = _button(box, "Oyundan çık", func() -> void:
		print("[ULU] Çıkış: Oyundan çık düğmesi")
		get_tree().quit())
	var ver := Label.new()
	ver.text = "v" + str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	ver.position = Vector2(1780, 1040)
	ver.size = Vector2(120, 24)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.add_theme_font_size_override("font_size", 16)
	ver.modulate = Color(0.85, 0.8, 0.7, 0.6)
	add_child(ver)


func _open_achievements() -> void:
	var panel: CanvasLayer = load("res://scripts/ui/achievements_panel.gd").new()
	panel.name = "AchievementsPanel"
	add_child(panel)
	panel.connect("closed", func() -> void: _first.grab_focus())


func _open_settings() -> void:
	var panel: CanvasLayer = load("res://scripts/ui/settings_panel.gd").new()
	panel.name = "SettingsPanel"
	add_child(panel)
	panel.connect("closed", func() -> void: _first.grab_focus())


const KEY_ART := "res://assets/ui/ana_menu.jpg"
const COVER_BG := "res://assets/ui/kapak_bg.jpg"
var _art: Texture2D
var _glow: Texture2D
var _embers: Array = []
var _parallax := Vector2.ZERO


func _radial() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.45))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t


func _ember(anywhere: bool) -> Array:
	var p := Vector2(randf_range(700, 1920), randf() * 1080.0 if anywhere else 1100.0)
	return [p, Vector2(randf_range(-18, 6), randf_range(-70, -30)), randf_range(1.2, 3.2), randf() * TAU]


func _continue() -> void:
	get_tree().change_scene_to_file(Campaign.MAP_SCENE)


## Yeni destan: kayıt varsa önce onay ister (ikinci basış).
func _new_campaign() -> void:
	if Campaign.is_active() and not Campaign.is_finished() and not _confirm_new:
		_confirm_new = true
		_new_button.text = "Emin misin? İlerleme silinir (tekrar bas)"
		return
	if Opening.READY and Opening.wanted():
		_open_opening(0)
		return
	Campaign.story_id = "intro"
	Campaign.story_next = Campaign.TRIBE_SCENE
	Campaign.choosing_tribe = true
	get_tree().change_scene_to_file(Campaign.STORY_SCENE)


func _open_opening(at: int) -> void:
	Opening.start_at = at
	WorldLoader.open(get_tree(), Opening.SCENE, "Destan başlıyor")


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(560, 58)
	UiStyle.menu_button(b, 30)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if Campaign.input_blocked():
		get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
		if get_node_or_null("SettingsPanel") == null and get_node_or_null("AchievementsPanel") == null:
			# Esc oyunu hemen kapatmaz (başka ekrandan Esc'le dönen oyuncu yanlışlıkla çıkmasın):
			# "Oyundan çık" düğmesini seçer; ikinci Esc ya da Enter ile çıkılır.
			if _quit_button and _quit_button.has_focus():
				print("[ULU] Çıkış: ana menüde Esc (ikinci basış)")
				get_tree().quit()
			elif _quit_button:
				_quit_button.grab_focus()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	var vp: Vector2 = get_viewport_rect().size
	var m: Vector2 = get_viewport().get_mouse_position() / maxf(vp.x, 1.0) * 1920.0
	var want: Vector2 = ((m - Vector2(960, 540)) / Vector2(960, 540)).clamp(Vector2(-1, -1), Vector2(1, 1))
	_parallax = _parallax.lerp(want, clampf(delta * 2.0, 0.0, 1.0))
	for e in _embers:
		var p: Vector2 = e[0]
		p += (e[1] as Vector2) * delta + Vector2(sin(_time * 1.4 + e[3]) * 14.0 * delta, 0)
		e[0] = p
		if p.y < -20.0:
			var n: Array = _ember(false)
			e[0] = n[0]
			e[1] = n[1]
	_bg.queue_redraw()


func _draw_bg() -> void:
	if _art == null:
		var path: String = KEY_ART if ResourceLoader.exists(KEY_ART) else COVER_BG
		_art = UiStyle.cover_thumb(load(path) as Texture2D, Vector2(1920, 1080)) if ResourceLoader.exists(path) else null
	_bg.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.03, 0.025, 0.02))
	if _art:
		var z: float = 1.05 + 0.025 * sin(_time * 0.1)
		var sz := Vector2(1920, 1080) * z
		var off: Vector2 = (Vector2(1920, 1080) - sz) * 0.5 - _parallax * Vector2(24, 12)
		_bg.draw_texture_rect(_art, Rect2(off, sz), false, Color(0.92, 0.9, 0.88))
	# Güneşin dolaşan ışığı.
	var sun := Vector2(1440 + sin(_time * 0.2) * 30.0, 250 + cos(_time * 0.15) * 14.0) - _parallax * 14.0
	var pulse: float = 0.85 + 0.15 * sin(_time * 0.8)
	_bg.draw_texture_rect(_glow, Rect2(sun - Vector2(760, 760), Vector2(1520, 1520)), false, Color(1.0, 0.7, 0.4, 0.14 * pulse))
	_bg.draw_texture_rect(_glow, Rect2(sun - Vector2(240, 240), Vector2(480, 480)), false, Color(1.0, 0.85, 0.6, 0.12 * pulse))
	# Menünün arkası: soldan sağa açılan karartma, altta ve üstte hafif karartma.
	var d0 := Color(0.02, 0.012, 0.008, 0.92)
	var d1 := Color(0.02, 0.012, 0.008, 0.0)
	_bg.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1100, 0), Vector2(1100, 1080), Vector2(0, 1080)]),
		PackedColorArray([d0, d1, d1, d0]))
	_bg.draw_polygon(PackedVector2Array([Vector2(0, 860), Vector2(1920, 860), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([d1, d1, Color(d0, 0.7), Color(d0, 0.7)]))
	_bg.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 160), Vector2(0, 160)]),
		PackedColorArray([Color(d0, 0.45), Color(d0, 0.45), d1, d1]))
	for e in _embers:
		var p: Vector2 = (e[0] as Vector2) - _parallax * 30.0
		var tw: float = 0.6 + 0.4 * sin(_time * 3.0 + e[3])
		_bg.draw_circle(p, e[2] * 2.6, Color(1.0, 0.55, 0.2, 0.1 * tw))
		_bg.draw_circle(p, e[2] * 0.7, Color(1.0, 0.85, 0.5, 0.85 * tw))
