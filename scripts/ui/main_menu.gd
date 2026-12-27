extends Control
## Ana menü (Aşama 8): oyunun açılış ekranı.
##   Destan     : Başbuğluk Toyu (hikâye + 29 maç). Kayıt varsa "Devam et", ayrıca "Yeni destan".
##   Serbest maç: kavim seç, rastgele rakiple tek maç.
##   Antrenman  · Teçhizat · Çık

const WorldLoader := preload("res://scripts/world/world_loader.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")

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
	_bg = Control.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.draw.connect(_draw_bg)
	add_child(_bg)
	_build_cover()

	# Sol sütun (kapak resminin solu): logo, alt başlık, durum yazısı ve düğmeler tek bir dikey kutuda,
	# sütunun ortasında. Hiçbir şey üst üste binmez; çözünürlük değişse de tuval 1920x1080 kalır.
	var column := CenterContainer.new()
	column.position = Vector2.ZERO
	column.size = Vector2(_menu_w(), 1080)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 6)
	column.add_child(stack)

	if ResourceLoader.exists("res://assets/ui/logo.png"):
		var logo := TextureRect.new()
		logo.texture = load("res://assets/ui/logo.png")
		logo.custom_minimum_size = Vector2(720, 212)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(logo)
	else:
		var title := Label.new()
		title.text = "ULU PUSAT"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 120)
		title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
		title.add_theme_constant_override("outline_size", 16)
		title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		stack.add_child(title)
	var sub := Label.new()
	sub.text = "Başbuğluk Toyu"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 32)
	sub.add_theme_color_override("font_color", Color(0.9, 0.86, 0.78))
	sub.add_theme_constant_override("outline_size", 8)
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	stack.add_child(sub)
	# Süs çizgisi: alt başlık ile düğmeler arasında.
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.86, 0.68, 0.3, 0.6)
	var rule_box := CenterContainer.new()
	rule.custom_minimum_size = Vector2(320, 2)
	rule_box.add_child(rule)
	stack.add_child(rule_box)
	var status := Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 20)
	status.add_theme_color_override("font_color", Color(0.82, 0.8, 0.7))
	status.add_theme_constant_override("outline_size", 6)
	status.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	stack.add_child(status)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 14)
	stack.add_child(spacer)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var box_center := CenterContainer.new()
	box_center.add_child(box)
	stack.add_child(box_center)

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
	_button(box, "Teçhizat", func() -> void: get_tree().change_scene_to_file(EQUIPMENT_SCENE))
	_button(box, "Başarımlar", _open_achievements)
	_button(box, "Ayarlar", _open_settings)
	_quit_button = _button(box, "Oyundan çık", func() -> void:
		print("[ULU] Çıkış: Oyundan çık düğmesi")
		get_tree().quit())
	var ver := Label.new()
	ver.text = "v" + str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	ver.position = Vector2(24, 1036)
	ver.add_theme_font_size_override("font_size", 18)
	ver.modulate = Color(0.75, 0.72, 0.65, 0.7)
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


## Kapak resmi (Figma kitap kapağı): bulanık hâli tüm ekran, net hâli sağda dikey. Yoksa eski çizim kalır.
const COVER := "res://assets/ui/kapak.jpg"
const COVER_BG := "res://assets/ui/kapak_bg.jpg"
const COVER_W := 720.0
var _has_cover: bool = false


func _menu_w() -> float:
	return 1920.0 - COVER_W if _has_cover else 1920.0


func _build_cover() -> void:
	if not (ResourceLoader.exists(COVER) and ResourceLoader.exists(COVER_BG)):
		return
	_has_cover = true
	var bg := TextureRect.new()
	bg.texture = load(COVER_BG) as Texture2D
	bg.position = Vector2.ZERO
	bg.size = Vector2(1920, 1080)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var art := TextureRect.new()
	art.texture = load(COVER) as Texture2D
	art.position = Vector2(1920.0 - COVER_W, 0)
	art.size = Vector2(COVER_W, 1080)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	# Resmin sol kenarı arka plana yumuşakça karışır (keskin dikiş olmasın): saydamlık maskesi.
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float fade = 0.42;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float a = smoothstep(0.0, fade, UV.x);
	c.a *= a * a * (3.0 - 2.0 * a);
	COLOR = c * COLOR;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	art.material = mat
	art.position = Vector2(1920.0 - COVER_W - 160.0, 0)
	art.size = Vector2(COVER_W + 160.0, 1080)
	# Bulanık arka plan daha koyu ve sade (lekeler kirli görünmesin), kenarlarda hafif karartma.
	bg.modulate = Color(0.5, 0.46, 0.43)
	var vg := Gradient.new()
	vg.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	vg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.15), Color(0, 0, 0, 0.6)])
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.35, 0.45)
	vt.fill_to = Vector2(1.05, 1.0)
	vt.width = 256
	vt.height = 144
	var vignette := TextureRect.new()
	vignette.texture = vt
	vignette.size = Vector2(1920, 1080)
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)
	move_child(vignette, art.get_index())
	var tw := create_tween().set_loops()
	tw.tween_property(art, "modulate", Color(1.06, 1.02, 0.96), 3.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(art, "modulate", Color(1, 1, 1), 3.0).set_trans(Tween.TRANS_SINE)


func _continue() -> void:
	get_tree().change_scene_to_file(Campaign.MAP_SCENE)


## Yeni destan: kayıt varsa önce onay ister (ikinci basış).
func _new_campaign() -> void:
	if Campaign.is_active() and not Campaign.is_finished() and not _confirm_new:
		_confirm_new = true
		_new_button.text = "Emin misin? İlerleme silinir (tekrar bas)"
		return
	Campaign.story_id = "intro"
	Campaign.story_next = Campaign.TRIBE_SCENE
	Campaign.choosing_tribe = true
	get_tree().change_scene_to_file(Campaign.STORY_SCENE)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(460, 60)
	b.add_theme_font_size_override("font_size", 28)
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
	if not _has_cover:
		_bg.queue_redraw()


func _draw_bg() -> void:
	if _has_cover:
		return
	_bg.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.06, 0.07, 0.1))
	# Dev kam davulu (arena) silüeti.
	var c := Vector2(960, 1250)
	_bg.draw_circle(c, 620, Color(0.12, 0.1, 0.09))
	_bg.draw_arc(c, 620, PI, TAU, 64, Color(0.75, 0.6, 0.3, 0.6), 6.0)
	_bg.draw_arc(c, 560, PI, TAU, 64, Color(0.75, 0.6, 0.3, 0.25), 3.0)
	for i in 30:
		var x: float = fmod(i * 311.0, 1920.0)
		var y: float = fmod(i * 157.0 + _time * 12.0, 1080.0)
		_bg.draw_circle(Vector2(x, 1080.0 - y), 2.0, Color(1.0, 0.7, 0.3, 0.35))
