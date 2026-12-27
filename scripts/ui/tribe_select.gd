extends Control
## Kavim seçim ekranı (GDD §3.1, Aşama 6; 2.1'de baştan kuruldu).
## Seçili boy bütün ekranı kaplar: kendi diyarının resmi (yavaş yaklaşma, fareyle hafif derinlik,
## boyuna göre toz / kar / kıvılcım / sis), önde büyük ve kendine has duruşta savaşçısı, arkasında
## rüzgârda dalgalanan boy sancağı ve tamgası. Solda adı, değerleri, tarihte ve oyunda kim olduğu.
## Altta yedi tamga madalyonu: tıklayınca ya da ←/→ ile boy değişir (resim yumuşakça geçer).
## Seçim user://progress.cfg dosyasına kaydedilir; maç ve antrenman oradan okur.
## Tuşlar: ←/→ (A/D) kavim değiştir · Enter maça başla · T antrenmana başla · P teçhizat · Esc geri

const TribeMove := preload("res://scripts/combat/tribe_move.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const TribeData := preload("res://scripts/progression/tribe_data.gd")
const FighterArt := preload("res://scripts/ui/fighter_art.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")
const UiStyle := preload("res://scripts/ui/ui_style.gd")
const TamgaArt := preload("res://scripts/ui/tamga_art.gd")

const MATCH_SCENE := "res://scenes/main/match.tscn"
const TRAINING_SCENE := "res://scenes/main/training.tscn"
const EQUIPMENT_SCENE := "res://scenes/main/equipment.tscn"
const STAT_NAMES := ["Güç (itme)", "Denge (savrulma direnci)", "Hava kontrolü", "Savunma"]
const GOLD := Color(0.93, 0.76, 0.42)
const INK := Color(0.03, 0.02, 0.015)
const FADE := 0.5

## Boy başına: duruş (FighterArt.MENU_POSES), hava (toz/kar...), ışığın yeri, ışık rengi.
const LOOK := {
	"gokturk": {"pose": 0, "fx": "ember", "sun": Vector2(1500, 300), "light": Color(1.0, 0.72, 0.4)},
	"uygur": {"pose": 4, "fx": "lantern", "sun": Vector2(1400, 380), "light": Color(1.0, 0.6, 0.3)},
	"kipcak": {"pose": 1, "fx": "seed", "sun": Vector2(1200, 220), "light": Color(0.85, 0.9, 0.8)},
	"hun": {"pose": 3, "fx": "dust", "sun": Vector2(1350, 260), "light": Color(1.0, 0.82, 0.55)},
	"pecenek": {"pose": 3, "fx": "mist", "sun": Vector2(1100, 300), "light": Color(0.95, 0.9, 0.75)},
	"karluk": {"pose": 2, "fx": "snow", "sun": Vector2(1300, 200), "light": Color(0.75, 0.85, 1.0)},
	"selcuklu": {"pose": 4, "fx": "gold", "sun": Vector2(1250, 260), "light": Color(1.0, 0.85, 0.55)},
}

var _index: int = 0
var _prev: int = -1
var _fade: float = 1.0
var _time: float = 0.0
var _parallax := Vector2.ZERO
var _motes: Array = []   # [pos, vel, size, phase]

var _shade: Control
var _stage: Control      # arka plan, ışık, sancak, hava
var _hero: Control       # savaşçı (ayrı düğüm: kayarak ve belirerek gelir)
var _info: Control       # sol sütun (değişince yumuşakça yenilenir)
var _crest: Control
var _stats: Control
var _name_label: Label
var _tag_label: Label
var _chips: Label
var _history_label: Label
var _ingame_label: Label
var _strip: Array[Button] = []
var _title_font: Font
var _glow: Texture2D


func _ready() -> void:
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", "bozkir")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Engine.time_scale = 1.0
	get_tree().paused = false
	_title_font = load("res://assets/fonts/Cinzel.ttf") if ResourceLoader.exists("res://assets/fonts/Cinzel.ttf") else null
	_glow = _radial()
	_build()
	var current: TribeData = Tribes.get_selected()
	for i in Tribes.ALL.size():
		if (Tribes.ALL[i] as TribeData).id == current.id:
			_index = i
	_select(_index, true)


func _tribe(i: int) -> TribeData:
	return Tribes.ALL[i] as TribeData


func _look(t: TribeData) -> Dictionary:
	return LOOK.get(t.id, LOOK["gokturk"])


func _select(i: int, instant: bool = false) -> void:
	var ni: int = wrapi(i, 0, Tribes.ALL.size())
	if ni != _index or instant:
		_prev = -1 if instant else _index
		_fade = 1.0 if instant else 0.0
	_index = ni
	var t := _tribe(_index)
	_name_label.text = tr(t.display_name)
	_name_label.add_theme_color_override("font_color", t.accent_color.lightened(0.35))
	_tag_label.text = tr(t.tagline)
	var chips: String = UiStyle.upper(tr(t.playstyle))
	if t.recommended:
		chips += "   ·   " + UiStyle.upper(tr("Önerilen"))
	_chips.text = chips
	_history_label.text = tr(t.history)
	_ingame_label.text = tr(t.in_game)
	var mk: String = TribeMove.kind_for(t.id)
	if mk != "":
		_ingame_label.text += "\n" + tr("Boy hareketi (E)") + ": " + tr(TribeMove.move_name(mk)) + ". " + tr(TribeMove.move_text(mk))
	_spawn_motes()
	for b in _strip:
		b.queue_redraw()
	_stats.queue_redraw()
	if not instant:
		# Sol sütun ve savaşçı yeniden belirir.
		_info.modulate.a = 0.0
		_info.position.x = -14.0
		_hero.modulate.a = 0.0
		_hero.position.x = 70.0
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_info, "modulate:a", 1.0, 0.35)
		tw.tween_property(_info, "position:x", 0.0, 0.35)
		tw.tween_property(_hero, "modulate:a", 1.0, 0.45).set_delay(0.08)
		tw.tween_property(_hero, "position:x", 0.0, 0.5).set_delay(0.08)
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
	_fade = minf(_fade + delta / FADE, 1.0)
	var vp: Vector2 = get_viewport_rect().size
	var m: Vector2 = get_viewport().get_mouse_position() / maxf(vp.x, 1.0) * Vector2(1920, 1920)
	var want: Vector2 = ((m - Vector2(960, 540)) / Vector2(960, 540)).clamp(Vector2(-1, -1), Vector2(1, 1))
	_parallax = _parallax.lerp(want, clampf(delta * 2.0, 0.0, 1.0))
	_step_motes(delta)
	_stage.queue_redraw()
	_hero.queue_redraw()
	_crest.queue_redraw()


# ---------------------------------------------------------------- arayüz kurulumu

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.01)
	bg.size = Vector2(1920, 1080)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_stage = _layer(_draw_stage)
	_hero = _layer(_draw_hero)
	_shade = _layer(_draw_shade)

	_info = Control.new()
	_info.size = Vector2(1920, 1080)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_info)

	var head := _label(_info, tr("YEMİN EDECEĞİN BOYU SEÇ") if Campaign.choosing_tribe else tr("KAVMİNİ SEÇ"),
		Vector2(112, 56), Vector2(900, 44), 30, _title_font)
	head.add_theme_color_override("font_color", GOLD)
	head.add_theme_constant_override("outline_size", 6)
	head.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	var sub := _label(_info, tr("Başbuğluk Toyu'nda bu boyun adına yemin edeceksin. Farklar küçüktür; hiçbir boy diğerlerinden üstün değildir."),
		Vector2(112, 102), Vector2(760, 60), 19)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.modulate = Color(0.82, 0.78, 0.72)

	_crest = _layer(_draw_crest, _info)
	_name_label = _label(_info, "", Vector2(236, 176), Vector2(900, 100), 76, _title_font)
	_name_label.add_theme_constant_override("outline_size", 10)
	_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_chips = _label(_info, "", Vector2(240, 270), Vector2(700, 30), 18, _title_font)
	_chips.add_theme_color_override("font_color", GOLD)
	_tag_label = _label(_info, "", Vector2(112, 318), Vector2(760, 70), 25)
	_tag_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tag_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))

	_stats = _layer(_draw_stats, _info)
	for k in 4:
		var l := _label(_info, tr(STAT_NAMES[k]), Vector2(112, 402 + k * 44), Vector2(330, 32), 21)
		l.modulate = Color(0.9, 0.87, 0.8)

	var info := VBoxContainer.new()
	info.position = Vector2(112, 600)
	info.size = Vector2(720, 290)
	info.add_theme_constant_override("separation", 6)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(info)
	_heading(info, tr("TARİHTE"))
	_history_label = _wrap(info, 20, Color(0.9, 0.88, 0.84))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 10)
	info.add_child(sp)
	_heading(info, tr("OYUNDA"))
	_ingame_label = _wrap(info, 20, Color(0.93, 0.86, 0.66))

	# Alt şerit: yedi tamga madalyonu.
	var n: int = Tribes.ALL.size()
	for i in n:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.set_meta("no_fx", true)
		b.position = Vector2(96 + i * 104, 926)
		b.size = Vector2(96, 120)
		b.tooltip_text = tr(_tribe(i).display_name)
		b.pressed.connect(_select.bind(i))
		b.mouse_entered.connect(b.queue_redraw)
		b.mouse_exited.connect(b.queue_redraw)
		b.draw.connect(_draw_medal.bind(b, i))
		add_child(b)
		_strip.append(b)
	var hint := _label(self, "◂  A / D  ▸", Vector2(96, 896), Vector2(104 * n - 8, 26), 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(0.75, 0.7, 0.6, 0.8)

	var note := _label(self, tr("Değerler yalnızca oyun dengesi içindir; tarihteki gerçek savaş gücünü göstermez. Puanlar (1 / 2) her boyda aynıdır."),
		Vector2(900, 1044), Vector2(960, 26), 15)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.modulate = Color(0.7, 0.66, 0.6, 0.85)

	var items: Array = []
	if Campaign.choosing_tribe:
		items = [
			[tr("Ana menü  (Esc)"), func() -> void:
				Campaign.choosing_tribe = false
				get_tree().change_scene_to_file(Campaign.MENU_SCENE)],
			[tr("Yemin et  (Enter)"), _swear],
		]
	else:
		items = [
			[tr("Teçhizat  (P)"), func() -> void: _start(EQUIPMENT_SCENE)],
			[tr("Antrenman  (T)"), func() -> void: _start(TRAINING_SCENE)],
			[tr("Maça başla  (Enter)"), func() -> void: _start(MATCH_SCENE)],
		]
	var bw: float = 330.0
	var x: float = 1860.0 - items.size() * bw - (items.size() - 1) * 18.0
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.position = Vector2(x, 958)
		b.size = Vector2(bw, 72)
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(it[1])
		UiStyle.ornate_button(b)
		add_child(b)
		x += bw + 18.0
	# Son düğme (maça başla / yemin et) öne çıkar.
	var last: Button = get_child(get_child_count() - 1) as Button
	if last:
		last.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
		last.grab_focus.call_deferred()


func _layer(fn: Callable, parent: Control = self) -> Control:
	var c := Control.new()
	c.size = Vector2(1920, 1080)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(fn)
	parent.add_child(c)
	return c


func _heading(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 17)
	if _title_font:
		l.add_theme_font_override("font", _title_font)
	l.add_theme_color_override("font_color", GOLD)
	parent.add_child(l)


func _label(parent: Control, text: String, pos: Vector2, size_px: Vector2, font_size: int, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size_px
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	if font:
		l.add_theme_font_override("font", font)
	parent.add_child(l)
	return l


func _wrap(parent: Control, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(720, 0)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_constant_override("line_spacing", 2)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	parent.add_child(l)
	return l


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


# ---------------------------------------------------------------- çizim

## Diyarın resmi: ekranı kaplar, yavaşça yaklaşır, fareyle çok hafif kayar; boy değişince eskisinin
## üstünde yenisi belirir.
func _draw_bg(i: int, alpha: float) -> void:
	var t := _tribe(i)
	# Küçültülmüş kopya (büyük resmi doğrudan çizmek bazı kartlarda düz gri görünüyor; UiStyle.cover_thumb).
	var tex: Texture2D = UiStyle.cover_thumb(UiStyle.arena_texture(t.id), Vector2(2048, 1152))
	var z: float = 1.08 + 0.025 * sin(_time * 0.12)
	var sz := Vector2(1920, 1080) * z
	var off: Vector2 = (Vector2(1920, 1080) - sz) * 0.5 - _parallax * Vector2(26, 14)
	if tex:
		_stage.draw_texture_rect(tex, Rect2(off, sz), false, Color(0.86, 0.84, 0.82, alpha))
	else:
		_stage.draw_rect(Rect2(Vector2.ZERO, Vector2(1920, 1080)), Color(t.body_color.darkened(0.7), alpha))


func _draw_stage() -> void:
	if _prev >= 0 and _fade < 1.0:
		_draw_bg(_prev, 1.0)
	_draw_bg(_index, _ease(_fade))
	var t := _tribe(_index)
	var lk: Dictionary = _look(t)
	# Yavaşça dolaşan ışık (güneş / fener / kar ışığı).
	var sun: Vector2 = (lk["sun"] as Vector2) + Vector2(sin(_time * 0.21) * 40.0, cos(_time * 0.17) * 18.0) - _parallax * 10.0
	var lc: Color = lk["light"]
	var pulse: float = 0.85 + 0.15 * sin(_time * 0.9)
	_stage.draw_texture_rect(_glow, Rect2(sun - Vector2(700, 700), Vector2(1400, 1400)), false, Color(lc, 0.16 * pulse))
	_stage.draw_texture_rect(_glow, Rect2(sun - Vector2(260, 260), Vector2(520, 520)), false, Color(lc, 0.12 * pulse))
	_draw_banner(t)
	_draw_motes(lk)


## Okunurluk için kararma: solda metnin arkası, altta şerit, üstte başlık.
func _draw_shade() -> void:
	var s: CanvasItem = _shade
	var d0 := Color(0.02, 0.012, 0.008, 0.9)
	var d1 := Color(0.02, 0.012, 0.008, 0.0)
	s.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1180, 0), Vector2(1180, 1080), Vector2(0, 1080)]),
		PackedColorArray([d0, d1, d1, d0]))
	s.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(640, 0), Vector2(640, 1080), Vector2(0, 1080)]),
		PackedColorArray([Color(d0, 0.5), Color(d0, 0.0), Color(d0, 0.0), Color(d0, 0.5)]))
	s.draw_polygon(PackedVector2Array([Vector2(0, 820), Vector2(1920, 820), Vector2(1920, 1080), Vector2(0, 1080)]),
		PackedColorArray([d1, d1, Color(d0, 0.95), Color(d0, 0.95)]))
	# İnce altın çizgi şeridin üstünde.
	s.draw_line(Vector2(80, 900), Vector2(1840, 900), Color(GOLD, 0.25), 1.0)


## Boy sancağı: savaşçının arkasında, direğe asılı, rüzgârda dalgalanan kumaş; ortada tamga.
func _draw_banner(t: TribeData) -> void:
	var px: float = 1560.0 - _parallax.x * 16.0
	var top: float = 150.0 - _parallax.y * 8.0
	var w: float = 190.0
	var h: float = 520.0
	var ink := Color(0.03, 0.02, 0.015, 0.85)
	# Direk ve tepesinde tepelik.
	_stage.draw_line(Vector2(px - 12, top - 40), Vector2(px - 12, 940), ink, 9.0)
	_stage.draw_line(Vector2(px - 12, top - 40), Vector2(px - 12, 940), Color(0.36, 0.24, 0.13), 5.0)
	_stage.draw_line(Vector2(px - 40, top - 4), Vector2(px + w + 30, top - 4), ink, 8.0)
	_stage.draw_line(Vector2(px - 40, top - 4), Vector2(px + w + 30, top - 4), Color(0.45, 0.31, 0.16), 4.0)
	_stage.draw_colored_polygon(PackedVector2Array([Vector2(px - 12, top - 78), Vector2(px - 2, top - 44), Vector2(px - 22, top - 44)]), GOLD)
	# Kumaş: dikey şeritler, her biri rüzgârla biraz yana kayar; alt kenar kırlangıç kuyruğu.
	var cols: int = 10
	var rows: int = 14
	var base: Color = t.body_color.darkened(0.25)
	var pts: Array = []
	for r in rows + 1:
		var row: Array = []
		var v: float = float(r) / rows
		for c in cols + 1:
			var u: float = float(c) / cols
			var wave: float = sin(_time * 1.7 + v * 3.2 + u * 1.3) * 10.0 * v + sin(_time * 0.6 + u * 2.0) * 3.0 * v
			var yy: float = top + v * h
			if r == rows:
				yy -= 30.0 * (1.0 - absf(u - 0.5) * 2.0)  # kırlangıç kuyruğu: orta yukarı çekik
			row.append(Vector2(px + u * w + wave, yy + sin(_time * 1.3 + u * 3.0) * 3.0 * v))
		pts.append(row)
	var lits: Array = []
	for r in rows + 1:
		var lr: Array = []
		for c in cols + 1:
			var l: float = 0.82 + 0.25 * sin(_time * 1.7 + float(r) / rows * 3.2 + float(c) / cols * 1.3 + 0.9)
			var lc: Color = base * Color(l, l, l)
			lc.a = 0.97
			lr.append(lc)
		lits.append(lr)
	var no_uv := PackedVector2Array()
	for r in rows:
		for c in cols:
			_stage.draw_primitive(PackedVector2Array([pts[r][c], pts[r][c + 1], pts[r + 1][c + 1]]),
				PackedColorArray([lits[r][c], lits[r][c + 1], lits[r + 1][c + 1]]), no_uv)
			_stage.draw_primitive(PackedVector2Array([pts[r][c], pts[r + 1][c + 1], pts[r + 1][c]]),
				PackedColorArray([lits[r][c], lits[r + 1][c + 1], lits[r + 1][c]]), no_uv)
	# Altın kenar şeritleri.
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var bottom := PackedVector2Array()
	for r in rows + 1:
		left.append(pts[r][0] + Vector2(10, 0))
		right.append(pts[r][cols] - Vector2(10, 0))
	for c in cols + 1:
		bottom.append(pts[rows][c] - Vector2(0, 12))
	for line in [left, right, bottom]:
		_stage.draw_polyline(line, Color(t.accent_color, 0.9), 4.0, true)
	var outline := PackedVector2Array()
	for c in cols + 1:
		outline.append(pts[0][c])
	for r in range(1, rows + 1):
		outline.append(pts[r][cols])
	for c in range(cols - 1, -1, -1):
		outline.append(pts[rows][c])
	for r in range(rows - 1, -1, -1):
		outline.append(pts[r][0])
	_stage.draw_polyline(outline, ink, 2.5, true)
	# Tamga: kumaşın ortasında, kumaşla birlikte dalgalanır.
	var mid: Vector2 = pts[5][cols / 2]
	_stage.draw_circle(mid, 62.0, Color(0, 0, 0, 0.18))
	_stage.draw_arc(mid, 58.0, 0.0, TAU, 48, Color(t.accent_color, 0.85), 3.0, true)
	_stage.draw_set_transform(mid, sin(_time * 1.7 + 1.6) * 0.04, Vector2.ONE * 3.0)
	TamgaArt.draw(_stage, Vector2.ZERO, t.id, Color(t.accent_color.lightened(0.25), 0.95), 3.2)
	_stage.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_hero() -> void:
	var t := _tribe(_index)
	var lk: Dictionary = _look(t)
	var feet := Vector2(1270, 870) - _parallax * Vector2(8, 4)
	# Zemin gölgesi ve ayak altında ışık.
	# Yumuşak kenarlı gölge (ışık dokusunun siyah hâli, yassı).
	_hero.draw_texture_rect(_glow, Rect2(feet - Vector2(230, 34), Vector2(460, 68)), false, Color(0, 0, 0, 0.75))
	var breath: float = sin(_time * 1.8) * 3.0
	var sc: float = 3.7
	# draw_figure: merkez, ayakların 40*VIS birim yukarısı.
	var center: Vector2 = feet - Vector2(0, 40.0 * FighterArt.VIS_SCALE * sc) + Vector2(0, breath * 0.3)
	FighterArt.draw_figure(_hero, center, sc, int(t.headgear), t.accent_color, t.body_color, 0, 0, t.id, -1, int(lk["pose"]))
	# Arkadan gelen ışığın kenar parıltısı.
	var lc: Color = lk["light"]
	_hero.draw_texture_rect(_glow, Rect2(center + Vector2(-260, -420), Vector2(520, 700)), false, Color(lc, 0.05))


## Solda adın yanındaki büyük tamga madalyonu.
func _draw_crest() -> void:
	var t := _tribe(_index)
	var c := Vector2(160, 228)
	_crest.draw_circle(c, 56.0, Color(0, 0, 0, 0.55))
	_crest.draw_circle(c, 50.0, t.body_color.darkened(0.55))
	_crest.draw_arc(c, 50.0, 0.0, TAU, 64, GOLD, 3.5, true)
	_crest.draw_arc(c, 43.0, 0.0, TAU, 64, Color(GOLD, 0.45), 1.5, true)
	for k in 8:
		var a: float = k * TAU / 8.0 + _time * 0.05
		var p: Vector2 = c + Vector2.from_angle(a) * 50.0
		_crest.draw_colored_polygon(PackedVector2Array([p + Vector2.from_angle(a) * 6.0, p + Vector2.from_angle(a + PI * 0.5) * 3.0,
			p - Vector2.from_angle(a) * 3.0, p - Vector2.from_angle(a + PI * 0.5) * 3.0]), GOLD)
	_crest.draw_set_transform(c, 0.0, Vector2.ONE * 2.1)
	TamgaArt.draw(_crest, Vector2.ZERO, t.id, Color(1.0, 0.9, 0.62), 3.0)
	_crest.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Ad ile değerler arasında ince süs çizgisi.
	_crest.draw_line(Vector2(240, 304), Vector2(760, 304), Color(GOLD, 0.35), 1.0)


func _draw_stats() -> void:
	var t := _tribe(_index)
	var vals: Array[int] = [t.power, t.balance, t.air_control, t.defense]
	var font: Font = get_theme_default_font()
	for k in 4:
		var y: float = 410.0 + k * 44.0
		var slot := Rect2(450, y, 260, 16)
		var v: int = vals[k]
		var inner: Rect2 = slot.grow(-2.5)
		var f: float = clampf((float(v) - 75.0) / 50.0, 0.02, 1.0)
		var col: Color = Color(0.5, 0.82, 0.45) if v > 100 else (Color(0.92, 0.45, 0.35) if v < 100 else GOLD)
		UiStyle.draw_stat_bar(_stats, slot, inner.position.x, inner.position.x + inner.size.x * f, col)
		# Ortadaki (100) işaret: altın baklava.
		var mx: float = inner.position.x + inner.size.x * 0.5
		_stats.draw_colored_polygon(PackedVector2Array([Vector2(mx, y - 4), Vector2(mx + 4, y + 8), Vector2(mx, y + 20), Vector2(mx - 4, y + 8)]),
			Color(1.0, 0.9, 0.6))
		var diff: int = v - 100
		var txt: String = "%d" % v + ("" if diff == 0 else ("  (%s%d)" % ["+" if diff > 0 else "", diff]))
		_stats.draw_string_outline(font, Vector2(728, y + 15), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 4, Color(0, 0, 0, 0.6))
		_stats.draw_string(font, Vector2(728, y + 15), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
			Color(0.65, 0.92, 0.6) if diff > 0 else (Color(1.0, 0.62, 0.52) if diff < 0 else Color(0.95, 0.92, 0.85)))


func _draw_medal(b: Button, i: int) -> void:
	var t := _tribe(i)
	var sel: bool = i == _index
	var hov: bool = b.is_hovered()
	var c := Vector2(b.size.x * 0.5, 44)
	var r: float = 38.0 if sel else (34.0 if hov else 31.0)
	if sel:
		b.draw_texture_rect(_glow, Rect2(c - Vector2(70, 70), Vector2(140, 140)), false, Color(1.0, 0.8, 0.45, 0.35))
	b.draw_circle(c, r + 4.0, Color(0, 0, 0, 0.7))
	b.draw_circle(c, r, t.body_color.darkened(0.45 if sel else 0.65))
	b.draw_arc(c, r, 0.0, TAU, 48, GOLD if sel else Color(GOLD, 0.5 if hov else 0.3), 3.0 if sel else 2.0, true)
	b.draw_set_transform(c, 0.0, Vector2.ONE * (1.45 if sel else 1.2))
	TamgaArt.draw(b, Vector2.ZERO, t.id, Color(1.0, 0.9, 0.62) if sel else Color(0.85, 0.8, 0.7, 0.75 if hov else 0.55), 3.0)
	b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var font: Font = get_theme_default_font()
	var name: String = b.tr(t.display_name)
	var fs: int = 17
	var w: float = font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var col: Color = Color(1.0, 0.9, 0.62) if sel else Color(0.82, 0.78, 0.7, 0.85 if hov else 0.6)
	b.draw_string_outline(font, Vector2(c.x - w * 0.5, 108), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.7))
	b.draw_string(font, Vector2(c.x - w * 0.5, 108), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


# ---------------------------------------------------------------- hava (toz, kar, kıvılcım...)

func _spawn_motes() -> void:
	_motes.clear()
	var fx: String = _look(_tribe(_index))["fx"]
	var n: int = {"snow": 120, "mist": 26, "seed": 50, "dust": 70, "ember": 55, "lantern": 45, "gold": 60}.get(fx, 50)
	for i in n:
		_motes.append(_new_mote(fx, true))


func _new_mote(fx: String, anywhere: bool) -> Array:
	var p := Vector2(randf() * 1920.0, randf() * 1080.0)
	var v := Vector2.ZERO
	var s: float = 2.0
	match fx:
		"snow":
			v = Vector2(randf_range(-20, 10), randf_range(40, 90))
			s = randf_range(1.5, 4.0)
			if not anywhere:
				p.y = -10.0
		"mist":
			v = Vector2(randf_range(8, 22), 0)
			s = randf_range(140, 280)
			p.y = randf_range(500, 900)
			if not anywhere:
				p.x = -300.0
		"seed":
			v = Vector2(randf_range(50, 110), randf_range(-15, 10))
			s = randf_range(1.5, 3.0)
			if not anywhere:
				p.x = -10.0
		"dust":
			v = Vector2(randf_range(30, 80), randf_range(-10, 5))
			s = randf_range(1.5, 3.5)
			if not anywhere:
				p.x = -10.0
		_:  # ember, lantern, gold: yükselen kıvılcım
			v = Vector2(randf_range(-12, 12), randf_range(-60, -25))
			s = randf_range(1.5, 3.5)
			if not anywhere:
				p.y = 1090.0
	return [p, v, s, randf() * TAU]


func _step_motes(delta: float) -> void:
	var fx: String = _look(_tribe(_index))["fx"]
	for m in _motes:
		var p: Vector2 = m[0]
		p += (m[1] as Vector2) * delta + Vector2(sin(_time * 1.3 + m[3]) * 12.0 * delta, 0)
		m[0] = p
		if p.y > 1100.0 or p.y < -20.0 or p.x > 2240.0 or p.x < -340.0:
			var nm: Array = _new_mote(fx, false)
			m[0] = nm[0]
			m[1] = nm[1]
			m[2] = nm[2]


func _draw_motes(lk: Dictionary) -> void:
	var fx: String = lk["fx"]
	var lc: Color = lk["light"]
	for m in _motes:
		var p: Vector2 = (m[0] as Vector2) - _parallax * 30.0
		var s: float = m[2]
		var tw: float = 0.6 + 0.4 * sin(_time * 3.0 + m[3])
		match fx:
			"snow":
				_stage.draw_circle(p, s, Color(1, 1, 1, 0.75 * tw))
			"mist":
				_stage.draw_texture_rect(_glow, Rect2(p - Vector2(s, s * 0.35), Vector2(s * 2.0, s * 0.7)), false,
					Color(0.9, 0.92, 0.95, 0.07))
			"seed":
				_stage.draw_line(p, p + Vector2(4, -1), Color(0.95, 0.92, 0.8, 0.7 * tw), s * 0.6)
			"dust":
				_stage.draw_circle(p, s, Color(0.85, 0.72, 0.52, 0.35 * tw))
			"gold":
				_stage.draw_circle(p, s * 2.2, Color(1.0, 0.85, 0.5, 0.08 * tw))
				_stage.draw_circle(p, s * 0.7, Color(1.0, 0.9, 0.6, 0.8 * tw))
			_:
				var ec: Color = Color(1.0, 0.55, 0.2) if fx == "lantern" else lc
				_stage.draw_circle(p, s * 2.5, Color(ec, 0.1 * tw))
				_stage.draw_circle(p, s * 0.7, Color(1.0, 0.85, 0.55, 0.85 * tw))


func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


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
