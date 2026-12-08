extends Control
## Kavim seçim ekranı (GDD §3.1, Aşama 6). Oyunun açılış ekranı.
## Boylar kart olarak dizilir; birine tıklayınca altta değerleri, tarihte ve oyunda kim
## olduğu görünür. Seçim user://progress.cfg dosyasına kaydedilir; maç ve antrenman oradan okur.
## Tuşlar: ←/→ (A/D) kavim değiştir · Enter maça başla · T antrenmana başla · P teçhizat · Esc çık

const Tribes := preload("res://scripts/progression/tribes.gd")
const TribeData := preload("res://scripts/progression/tribe_data.gd")
const FighterArt := preload("res://scripts/ui/fighter_art.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")
const UiStyle := preload("res://scripts/ui/ui_style.gd")

const MATCH_SCENE := "res://scenes/main/match.tscn"
const TRAINING_SCENE := "res://scenes/main/training.tscn"
const EQUIPMENT_SCENE := "res://scenes/main/equipment.tscn"
const STAT_NAMES := ["Güç (itme)", "Denge (savrulma direnci)", "Hava kontrolü", "Savunma"]

var _index: int = 0
var _cards: Array[Button] = []
var _name_label: Label
var _tag_label: Label
var _history_label: Label
var _ingame_label: Label
var _stat_bars: Array[ProgressBar] = []
var _stat_values: Array[Label] = []
var _preview: Control
var _time: float = 0.0


func _ready() -> void:
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", "bozkir")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Engine.time_scale = 1.0
	get_tree().paused = false
	_build()
	var current: TribeData = Tribes.get_selected()
	for i in Tribes.ALL.size():
		if (Tribes.ALL[i] as TribeData).id == current.id:
			_index = i
	_select(_index)


func _tribe(i: int) -> TribeData:
	return Tribes.ALL[i] as TribeData


func _select(i: int) -> void:
	_index = wrapi(i, 0, Tribes.ALL.size())
	var t := _tribe(_index)
	for k in _cards.size():
		_cards[k].button_pressed = k == _index
		_cards[k].queue_redraw()
	_name_label.text = tr(t.display_name) + ("   · " + tr("Önerilen") if t.recommended else "")
	_name_label.add_theme_color_override("font_color", t.accent_color.lightened(0.2))
	_tag_label.text = tr(t.tagline)
	_history_label.text = tr("Tarihte:") + " " + tr(t.history)
	_ingame_label.text = tr("Oyunda:") + " " + tr(t.in_game)
	var vals: Array[int] = [t.power, t.balance, t.air_control, t.defense]
	for k in 4:
		_stat_bars[k].value = vals[k]
		var diff: int = vals[k] - 100
		_stat_values[k].text = "%d  (%s%d)" % [vals[k], "+" if diff >= 0 else "", diff]
		_stat_values[k].add_theme_color_override("font_color",
			Color(0.55, 0.9, 0.55) if diff > 0 else (Color(1.0, 0.55, 0.45) if diff < 0 else Color.WHITE))
	_preview.queue_redraw()
	_sfx("beep", -14.0, 1.4)


func _start(scene: String) -> void:
	if Campaign.choosing_tribe:
		if scene == MATCH_SCENE:
			_swear()
		return
	Tribes.save_selected(_tribe(_index).id)
	_sfx("go", -4.0, 1.0)
	get_tree().change_scene_to_file(scene)


func _unhandled_input(event: InputEvent) -> void:
	if Campaign.input_blocked():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_LEFT, KEY_A:
			_select(_index - 1)
		KEY_RIGHT, KEY_D:
			_select(_index + 1)
		KEY_ENTER, KEY_KP_ENTER:
			_start(MATCH_SCENE)
		KEY_T:
			_start(TRAINING_SCENE)
		KEY_P:
			_start(EQUIPMENT_SCENE)
		KEY_ESCAPE:
			Campaign.choosing_tribe = false
			get_tree().change_scene_to_file(Campaign.MENU_SCENE)


func _process(delta: float) -> void:
	_time += delta
	_preview.queue_redraw()


# ---------------------------------------------------------------- arayüz kurulumu

func _build() -> void:
	UiStyle.screen_bg(self)

	var title := _label(tr("YEMİN EDECEĞİN BOYU SEÇ") if Campaign.choosing_tribe else "KAVMİNİ SEÇ", Vector2(0, 40), Vector2(1920, 80), 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _label("Başbuğluk Toyu'nda bu boyun adına yemin edeceksin. Farklar küçüktür; hiçbir boy diğerlerinden üstün değildir.",
		Vector2(0, 122), Vector2(1920, 34), 22)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(0.8, 0.8, 0.85)

	# Kartlar.
	var n: int = Tribes.ALL.size()
	var gap: float = 20.0
	var card_w: float = minf(260.0, (1760.0 - gap * (n - 1)) / n)
	var x0: float = (1920.0 - (card_w * n + gap * (n - 1))) * 0.5
	for i in n:
		var t := _tribe(i)
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(x0 + i * (card_w + gap), 180)
		b.size = Vector2(card_w, 320)
		b.pressed.connect(_select.bind(i))
		b.draw.connect(_draw_card.bind(b, i))
		add_child(b)
		_cards.append(b)
		var nl := Label.new()
		nl.text = t.display_name
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.position = Vector2(0, 236)
		nl.size = Vector2(card_w, 40)
		nl.add_theme_font_size_override("font_size", 28)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nl)
		var pl := Label.new()
		pl.text = tr(t.playstyle)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.position = Vector2(0, 274)
		pl.size = Vector2(card_w, 30)
		pl.add_theme_font_size_override("font_size", 20)
		pl.modulate = Color(0.8, 0.8, 0.85)
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pl)

	# Ayrıntı paneli.
	UiStyle.panel(self, Vector2(160, 530), Vector2(1600, 390))

	_preview = Control.new()
	_preview.position = Vector2(180, 550)
	_preview.size = Vector2(260, 350)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.draw.connect(_draw_preview)
	add_child(_preview)

	_name_label = _label("", Vector2(470, 545), Vector2(700, 60), 46)
	_tag_label = _label("", Vector2(470, 605), Vector2(700, 34), 22)
	for k in 4:
		var y: float = 660.0 + k * 58.0
		_label(STAT_NAMES[k], Vector2(470, y), Vector2(320, 34), 22)
		var bar := ProgressBar.new()
		bar.min_value = 75
		bar.max_value = 125
		bar.show_percentage = false
		bar.position = Vector2(790, y + 8)
		bar.size = Vector2(260, 18)
		UiStyle.style_bar(bar)
		add_child(bar)
		_stat_bars.append(bar)
		_stat_values.append(_label("", Vector2(1062, y), Vector2(140, 34), 22))
	# Tarihte / Oyunda: alt alta, aralarında sabit boşluk (yazı uzunluğu ne olursa olsun).
	var info := VBoxContainer.new()
	info.position = Vector2(1220, 556)
	info.size = Vector2(516, 350)
	info.add_theme_constant_override("separation", 18)
	add_child(info)
	_history_label = _wrap_label(info, 20)
	_ingame_label = _wrap_label(info, 20)
	_ingame_label.modulate = Color(0.88, 0.84, 0.68)

	var note := _label("Değerler yalnızca oyun dengesi içindir; tarihteki gerçek savaş gücünü göstermez. Puanlar (1 / 2) her boyda aynıdır.",
		Vector2(160, 925), Vector2(1600, 30), 17)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.modulate = Color(0.65, 0.65, 0.7)

	if Campaign.choosing_tribe:
		UiStyle.button_row(self, [
			[tr("Ana menü  (Esc)"), func() -> void:
				Campaign.choosing_tribe = false
				get_tree().change_scene_to_file(Campaign.MENU_SCENE)],
			[tr("Yemin et  (Enter)"), _swear],
		], 970.0, 420.0)
		return
	UiStyle.button_row(self, [
		[tr("Teçhizat  (P)"), func() -> void: _start(EQUIPMENT_SCENE)],
		[tr("Antrenmana başla  (T)"), func() -> void: _start(TRAINING_SCENE)],
		[tr("Maça başla  (Enter)"), func() -> void: _start(MATCH_SCENE)],
	], 970.0, 420.0)


func _draw_card(b: Button, i: int) -> void:
	var t := _tribe(i)
	var r := Rect2(Vector2.ZERO, b.size)
	# Kartın arkasında boyun arenası (seçili kart daha aydınlık).
	var inner := r.grow(-6)
	b.draw_rect(inner, t.body_color.darkened(0.65))
	var lit: float = 0.75 if i == _index else 0.42
	UiStyle.draw_thumb(b, UiStyle.arena_texture(t.id), inner, Color(lit, lit, lit))
	b.draw_rect(Rect2(inner.position.x, inner.end.y - 100, inner.size.x, 100), Color(0.02, 0.015, 0.01, 0.72))
	if i == _index:
		b.draw_rect(r.grow(-3), Color(1.0, 0.82, 0.42), false, 4.0)
	else:
		b.draw_rect(inner, Color(0.55, 0.42, 0.22, 0.7), false, 2.0)
	if t.recommended:
		b.draw_string(ThemeDB.fallback_font, Vector2(14, 34), b.tr("Önerilen"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
			Color(1.0, 0.85, 0.35))
	FighterArt.draw_figure(b, Vector2(b.size.x * 0.5, 150), 1.35, int(t.headgear), t.accent_color, t.body_color, 0, 0, t.id)


func _draw_preview() -> void:
	var t := _tribe(_index)
	var bob: float = sin(_time * 3.0) * 6.0
	FighterArt.draw_figure(_preview, Vector2(130, 240 + bob), 2.2, int(t.headgear), t.accent_color, t.body_color, 0, 0, t.id)


func _label(text: String, pos: Vector2, size_px: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size_px
	l.add_theme_font_size_override("font_size", font_size)
	add_child(l)
	return l


func _wrap_label(parent: Control, font_size: int) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(516, 0)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_constant_override("line_spacing", 3)
	parent.add_child(l)
	return l


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)


## Destan: boy seçildi, yemin edildi. Yeni destan başlar, sonra ilk hikâye ve harita.
func _swear() -> void:
	Campaign.choosing_tribe = false
	Campaign.start_new(_tribe(_index).id)
	Campaign.story_id = "after_tribe"
	Campaign.story_next = Campaign.MAP_SCENE
	_sfx("go", -4.0, 1.0)
	get_tree().change_scene_to_file(Campaign.STORY_SCENE)
