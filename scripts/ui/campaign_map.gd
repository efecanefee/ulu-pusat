extends Control
## Turnuva haritası (Aşama 8): Başbuğluk Toyu'nun 7 turnuvası × 4 maç + final.
## Kazanılan maçlar işaretli, sıradaki parlıyor. Altta sıradaki rakibin bilgisi.
## Tuşlar: Enter savaş · P teçhizat · T antrenman · Esc ana menü

const Campaign := preload("res://scripts/progression/campaign.gd")
const TribeRules := preload("res://scripts/combat/tribe_rules.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const Equipment := preload("res://scripts/equipment/equipment.gd")
const TribeData := preload("res://scripts/progression/tribe_data.gd")
const UiStyle := preload("res://scripts/ui/ui_style.gd")
const TamgaArt := preload("res://scripts/ui/tamga_art.gd")

const TRAINING_SCENE := "res://scenes/main/training.tscn"
const EQUIPMENT_SCENE := "res://scenes/main/equipment.tscn"
const COL_W := 205.0
const COL_GAP := 14.0
const CELL_H := 92.0
const TOP := 200.0

var _grid: Control
var _info: RichTextLabel
var _time: float = 0.0
var _order: Array = []
var _t: int = 0
var _m: int = 0


func _ready() -> void:
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", "bozkir")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	Campaign.in_match = false
	Campaign.from_map = false
	if not Campaign.is_active():
		get_tree().change_scene_to_file.call_deferred(Campaign.MENU_SCENE)
		return
	_order = Campaign.tournament_order()
	_t = Campaign.get_t()
	_m = Campaign.get_m()
	_build()
	_update_info()


func _fight() -> void:
	if Campaign.is_finished():
		get_tree().change_scene_to_file(Campaign.MENU_SCENE)
		return
	Campaign.in_match = true
	_sfx("go", -4.0, 1.0)
	if _t >= Campaign.TOURNAMENTS:
		Campaign.story_id = "before_final"
		Campaign.story_next = Campaign.MATCH_SCENE
		get_tree().change_scene_to_file(Campaign.STORY_SCENE)
	else:
		get_tree().change_scene_to_file(Campaign.MATCH_SCENE)


func _open(scene: String) -> void:
	Campaign.from_map = true
	get_tree().change_scene_to_file(scene)


func _unhandled_input(event: InputEvent) -> void:
	if Campaign.input_blocked():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_ENTER, KEY_KP_ENTER:
			_fight()
		KEY_P:
			_open(EQUIPMENT_SCENE)
		KEY_T:
			_open(TRAINING_SCENE)
		KEY_ESCAPE:
			get_tree().change_scene_to_file(Campaign.MENU_SCENE)


func _process(delta: float) -> void:
	_time += delta
	if _grid:
		_grid.queue_redraw()
	if get_child_count() > 0:
		(get_child(0) as CanvasItem).queue_redraw()


func _update_info() -> void:
	if Campaign.is_finished():
		_info.text = "[b]%s[/b]\n%s" % [tr("Destan tamamlandı."), tr("Yedi boyun tamgası Pusat'ın üzerinde. Ana menüden yeni bir destan başlatabilirsin.")]
		return
	var m: Dictionary = Campaign.current_match()
	var t := "[b][font_size=31]%s[/font_size][/b]\n" % m["title"]
	var goal: String = tr("İlk [b]%d[/b] puan kazanır") % m["points"]
	if int(m.get("rounds", 0)) > 0:
		goal = tr("3 raunt, raunt [b]%d[/b] puan") % m["points"]
	t += tr("Rakip: [b]%s[/b]   ·   Tarzı: %s") % [m["name"], m["style_text"]] + "   ·   " + goal + "\n"
	if str(m.get("habit", "")) != "" and Campaign.HABITS.has(str(m.get("tribe_id", ""))):
		var hb: Array = Campaign.HABITS[str(m["tribe_id"])]
		t += tr("Huyu: [b]%s[/b] — %s") % [tr(str(hb[1])), tr(str(hb[2]))] + "\n"
	if m.has("arena"):
		t += tr("Arena: %s") % m["arena"] + "\n"
		var rule: String = TribeRules.for_tribe(str(m.get("tribe_id", "")))
		if rule != "":
			t += "[color=#e8c890]%s:[/color] %s\n" % [tr(TribeRules.title(rule)), tr(TribeRules.text(rule))]
	if m["kind"] == "champion":
		var reward: String = Campaign.reward_for(str(m["tribe_id"]))
		var item = Equipment.get_by_id(reward)
		var tribe := Tribes.get_by_id(str(m["tribe_id"]))
		t += "[color=#ffd36b]%s[/color]\n" % (tr("Yenersen: %s tamgası + %s") % [tr(tribe.display_name), tr(item.display_name) if item else tr("teçhizat")])
	elif m["kind"] == "final":
		t += "[color=#ff8a6b]%s[/color]\n" % tr("Ulu Zırh: hafif vuruşlar puan getirmez. Kara Tolun 15 puandan sonra kara dumana bürünür ve daha saldırgan olur.")
	else:
		t += tr("Öncü maçları teçhizat vermez; şampiyona giden yoldur.") + "\n"
	t += tr("Tamgalar: %d / 7") % Campaign.get_beaten().size()
	_info.text = t


# ---------------------------------------------------------------- arayüz

func _build() -> void:
	# 2.1: arkada sıradaki turnuvanın diyarı (karartılmış, yavaşça yaklaşan); her boy bir sütun:
	# tepede tamga madalyonu, altında dört maç bir yol üstünde düğüm olarak (şampiyon büyük).
	var bg := Control.new()
	bg.size = Vector2(1920, 1080)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(func() -> void:
		bg.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.03, 0.025, 0.02))
		var id: String = "kut" if _t >= Campaign.TOURNAMENTS else str(_order[mini(_t, _order.size() - 1)])
		var tex: Texture2D = UiStyle.arena_thumb(id, Vector2(1920, 1080))
		if tex:
			var z: float = 1.04 + 0.02 * sin(_time * 0.1)
			var sz := Vector2(1920, 1080) * z
			bg.draw_texture_rect(tex, Rect2((Vector2(1920, 1080) - sz) * 0.5, sz), false, Color(0.42, 0.4, 0.39))
		var d0 := Color(0.02, 0.012, 0.008, 0.85)
		var d1 := Color(0.02, 0.012, 0.008, 0.0)
		bg.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 200), Vector2(0, 200)]),
			PackedColorArray([d0, d0, d1, d1]))
		bg.draw_polygon(PackedVector2Array([Vector2(0, 640), Vector2(1920, 640), Vector2(1920, 1080), Vector2(0, 1080)]),
			PackedColorArray([d1, d1, d0, d0])))
	add_child(bg)
	set_process(true)

	var title := Label.new()
	title.text = tr("BAŞBUĞLUK TOYU")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 34)
	title.size = Vector2(1920, 80)
	UiStyle.title(title, 60)
	add_child(title)
	UiStyle.divider(self, 960.0, 108.0, 520.0)
	var tribe := Tribes.get_by_id(Campaign.player_tribe_id())
	var sub := Label.new()
	sub.text = tr("Kayra · %s adına · Önce kendi boyun, sonra diğer altı boy, en sonda Kara Tolun") % (tr(tribe.display_name) if tribe else "")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 136)
	sub.size = Vector2(1920, 34)
	sub.add_theme_font_size_override("font_size", 22)
	sub.modulate = Color(0.8, 0.8, 0.85)
	add_child(sub)

	_grid = Control.new()
	_grid.position = Vector2.ZERO
	_grid.size = Vector2(1920, 700)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.draw.connect(_draw_grid)
	add_child(_grid)

	UiStyle.panel(self, Vector2(160, 700), Vector2(1600, 240))
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.position = Vector2(232, 722)
	_info.size = Vector2(1100, 210)
	_info.scroll_active = false
	_info.add_theme_font_size_override("normal_font_size", 24)
	_info.add_theme_font_size_override("bold_font_size", 25)
	_info.add_theme_constant_override("line_separation", 2)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_info)
	# Sağda sıradaki maçın arenası (küçük resim, altın çerçeve).
	var pic := Control.new()
	pic.position = Vector2(1364, 734)
	pic.size = Vector2(326, 184)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, pic.size)
		var id: String = "kut" if _t >= Campaign.TOURNAMENTS else str(_order[mini(_t, _order.size() - 1)])
		pic.draw_rect(r, Color(0.05, 0.04, 0.03))
		var th: Texture2D = UiStyle.arena_thumb(id, r.size)
		if th:
			pic.draw_texture_rect(th, r, false, Color(0.9, 0.9, 0.9))
		pic.draw_rect(r, Color(0.85, 0.66, 0.32, 0.9), false, 2.0))
	add_child(pic)

	var row := UiStyle.button_row(self, [
		[tr("Ana menü  (Esc)"), func() -> void: get_tree().change_scene_to_file(Campaign.MENU_SCENE)],
		[tr("Teçhizat  (P)"), _open.bind(EQUIPMENT_SCENE)],
		[tr("Antrenman  (T)"), _open.bind(TRAINING_SCENE)],
		[tr("Savaş  (Enter)") if not Campaign.is_finished() else tr("Ana menü"), _fight],
	], 968.0, 360.0, 28.0, 66.0, 26)
	row[3].grab_focus.call_deferred()


func _col_x(i: int) -> float:
	var total: float = (Campaign.TOURNAMENTS + 1) * COL_W + Campaign.TOURNAMENTS * COL_GAP
	return (1920.0 - total) * 0.5 + i * (COL_W + COL_GAP)


const NODE_Y := [300.0, 400.0, 500.0, 606.0]


func _draw_grid() -> void:
	var font: Font = get_theme_default_font()
	var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)
	var gold := Color(0.93, 0.76, 0.42)
	for i in Campaign.TOURNAMENTS + 1:
		var final: bool = i == Campaign.TOURNAMENTS
		var tribe: TribeData = null if final else Tribes.get_by_id(str(_order[i]))
		var x: float = _col_x(i)
		var cx: float = x + COL_W * 0.5
		var cur: bool = i == _t
		var body: Color = Color(0.45, 0.08, 0.06) if final else tribe.body_color
		# Sütunun zemini: boyun renginde yukarıdan aşağı sönen kumaş; sıradaki sütun altın çerçeveli.
		var col_r := Rect2(x, TOP - 14, COL_W, 488)
		var top_c := Color(body.darkened(0.35), 0.55 if cur else 0.32)
		var bot_c := Color(body.darkened(0.6), 0.0)
		_grid.draw_polygon(PackedVector2Array([col_r.position, Vector2(col_r.end.x, col_r.position.y), col_r.end, Vector2(col_r.position.x, col_r.end.y)]),
			PackedColorArray([top_c, top_c, bot_c, bot_c]))
		if cur:
			_grid.draw_rect(col_r, Color(gold, 0.35 + 0.25 * pulse), false, 2.0)
		# Tepede tamga madalyonu ve ad.
		var mc := Vector2(cx, TOP + 18)
		var beaten: bool = not final and Campaign.get_beaten().has(tribe.id)
		_grid.draw_circle(mc, 30.0, Color(0, 0, 0, 0.6))
		_grid.draw_circle(mc, 26.0, body.darkened(0.5))
		_grid.draw_arc(mc, 26.0, 0.0, TAU, 40, gold if (beaten or cur) else Color(gold, 0.45), 2.5, true)
		_grid.draw_set_transform(mc, 0.0, Vector2.ONE * 1.15)
		TamgaArt.draw(_grid, Vector2.ZERO, "kara_tolun" if final else tribe.id,
			Color(1.0, 0.9, 0.6) if (beaten or cur) else Color(0.8, 0.75, 0.68, 0.7), 3.0)
		_grid.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var nm: String = tr("Kut Arenası") if final else tr(tribe.display_name)
		var ncol: Color = Color(1.0, 0.65, 0.5) if final else tribe.accent_color.lightened(0.35)
		_grid.draw_string_outline(font, Vector2(x, TOP + 74), nm, HORIZONTAL_ALIGNMENT_CENTER, COL_W, 22, 5, Color(0, 0, 0, 0.8))
		_grid.draw_string(font, Vector2(x, TOP + 74), nm, HORIZONTAL_ALIGNMENT_CENTER, COL_W, 22, ncol)
		# Yol ve düğümler.
		var n: int = 1 if final else Campaign.MATCHES_PER
		if not final:
			for m in n - 1:
				# Yol, düğümün altındaki yazının bittiği yerden sonraki düğüme gider.
				var a := Vector2(cx, NODE_Y[m] + 58)
				var b := Vector2(cx, NODE_Y[m + 1] - (26 if m + 1 == n - 1 else 18))
				var done: bool = _state(i, m + 1) != 0
				var k: float = 0.0
				while k < 1.0:
					_grid.draw_line(a.lerp(b, k), a.lerp(b, minf(k + 0.18, 1.0)), Color(gold, 0.8 if done else 0.25), 2.0)
					k += 0.34
		for m in n:
			var info: Dictionary = Campaign.match_info(i, m)
			var y: float = float(NODE_Y[3]) - 10.0 if final else float(NODE_Y[m])
			_draw_node(Vector2(cx, y), info, _state(i, m), pulse, font, x)


func _draw_node(c: Vector2, info: Dictionary, state: int, pulse: float, font: Font, x: float) -> void:
	var champ: bool = info["kind"] != "oncu"
	var final: bool = info["kind"] == "final"
	var r: float = 26.0 if final else (17.0 if champ else 11.0)
	var gold := Color(0.93, 0.76, 0.42)
	if state == 1:
		_grid.draw_circle(c, r + 14.0 + 4.0 * pulse, Color(1.0, 0.8, 0.4, 0.12 + 0.1 * pulse))
		_grid.draw_arc(c, r + 7.0, 0.0, TAU, 40, Color(1.0, 0.86, 0.45, 0.5 + 0.5 * pulse), 2.5, true)
	_grid.draw_circle(c, r + 3.0, Color(0, 0, 0, 0.75))
	var fill: Color = gold if state == 2 else (Color(0.55, 0.38, 0.16) if state == 1 else Color(0.16, 0.13, 0.11))
	if final:
		fill = Color(0.55, 0.1, 0.06) if state != 0 else Color(0.25, 0.06, 0.05)
	_grid.draw_circle(c, r, fill)
	_grid.draw_arc(c, r, 0.0, TAU, 32, gold if state != 0 else Color(gold, 0.35), 2.0, true)
	if champ and not final:
		# Şampiyon: düğümün üstünde küçük taç dişleri.
		for k in 3:
			var px: float = c.x - 8.0 + k * 8.0
			_grid.draw_colored_polygon(PackedVector2Array([Vector2(px - 3, c.y - r - 1), Vector2(px, c.y - r - 9), Vector2(px + 3, c.y - r - 1)]),
				gold if state != 0 else Color(gold, 0.4))
	if state == 2 and not final:
		var p := c + Vector2(-6, 0)
		_grid.draw_polyline(PackedVector2Array([p, p + Vector2(4, 5), p + Vector2(12, -5)]), Color(0.15, 0.1, 0.04), 3.0, true)
	var col := Color(0.97, 0.94, 0.86) if state != 0 else Color(0.62, 0.6, 0.58)
	var ty: float = c.y + r + 24.0
	var nm: String = str(info["name"])
	_grid.draw_string_outline(font, Vector2(x, ty), nm, HORIZONTAL_ALIGNMENT_CENTER, COL_W, 19, 4, Color(0, 0, 0, 0.85))
	_grid.draw_string(font, Vector2(x, ty), nm, HORIZONTAL_ALIGNMENT_CENTER, COL_W, 19, col)
	var kind: String = tr("Şampiyon") if info["kind"] == "champion" else (tr("Final") if final else tr("Öncü"))
	var sub: String = "%s · %d %s" % [kind, info["points"], tr("puan")]
	if int(info.get("rounds", 0)) > 0:
		sub = "%s · %s" % [kind, tr("3 raunt")]
	_grid.draw_string_outline(font, Vector2(x, ty + 19), sub, HORIZONTAL_ALIGNMENT_CENTER, COL_W, 14, 3, Color(0, 0, 0, 0.8))
	_grid.draw_string(font, Vector2(x, ty + 19), sub, HORIZONTAL_ALIGNMENT_CENTER, COL_W, 14, Color(col, 0.75))


## 0 = kilitli, 1 = sıradaki, 2 = kazanıldı.
func _state(t: int, m: int) -> int:
	if Campaign.is_finished() or t < _t or (t == _t and m < _m):
		return 2
	if t == _t and m == _m:
		return 1
	return 0


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)
