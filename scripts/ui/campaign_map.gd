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


func _update_info() -> void:
	if Campaign.is_finished():
		_info.text = "[b]%s[/b]\n%s" % [tr("Destan tamamlandı."), tr("Yedi boyun tamgası Pusat'ın üzerinde. Ana menüden yeni bir destan başlatabilirsin.")]
		return
	var m: Dictionary = Campaign.current_match()
	var t := "[b][font_size=34]%s[/font_size][/b]\n" % m["title"]
	t += tr("Rakip: [b]%s[/b]   ·   Tarzı: %s   ·   İlk [b]%d[/b] puan kazanır") % [m["name"], m["style_text"], m["points"]] + "\n"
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
	UiStyle.screen_bg(self)

	var title := Label.new()
	title.text = "BAŞBUĞLUK TOYU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 40)
	title.size = Vector2(1920, 80)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	add_child(title)
	var tribe := Tribes.get_by_id(Campaign.player_tribe_id())
	var sub := Label.new()
	sub.text = tr("Kayra · %s adına · Önce kendi boyun, sonra diğer altı boy, en sonda Kara Tolun") % (tr(tribe.display_name) if tribe else "")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 122)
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
	_info.position = Vector2(196, 718)
	_info.size = Vector2(1150, 212)
	_info.scroll_active = false
	_info.add_theme_font_size_override("normal_font_size", 24)
	_info.add_theme_font_size_override("bold_font_size", 25)
	_info.add_theme_constant_override("line_separation", 6)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_info)
	# Sağda sıradaki maçın arenası (küçük resim, altın çerçeve).
	var pic := Control.new()
	pic.position = Vector2(1376, 718)
	pic.size = Vector2(360, 204)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, pic.size)
		var id: String = "kut" if _t >= Campaign.TOURNAMENTS else str(_order[mini(_t, _order.size() - 1)])
		pic.draw_rect(r, Color(0.05, 0.04, 0.03))
		UiStyle.draw_thumb(pic, UiStyle.arena_texture(id), r, Color(0.9, 0.9, 0.9))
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


func _draw_grid() -> void:
	var font: Font = ThemeDB.fallback_font
	var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)
	for i in Campaign.TOURNAMENTS:
		var tribe := Tribes.get_by_id(str(_order[i]))
		var x: float = _col_x(i)
		var col_rect := Rect2(x, TOP - 10, COL_W, 66 + Campaign.MATCHES_PER * (CELL_H + 8))
		var lit: float = 0.65 if i == _t else 0.4
		UiStyle.draw_thumb(_grid, UiStyle.arena_texture(tribe.id), col_rect, Color(lit, lit, lit))
		var head := Rect2(x, TOP - 10, COL_W, 56)
		_grid.draw_rect(head, Color(tribe.body_color.darkened(0.6), 0.85))
		_grid.draw_string(font, Vector2(x, TOP + 26), tr(tribe.display_name), HORIZONTAL_ALIGNMENT_CENTER, COL_W, 24,
			tribe.accent_color.lightened(0.3))
		if Campaign.get_beaten().has(tribe.id):
			var d := Vector2(x + COL_W - 22, TOP + 18)  # tamga işareti (elmas)
			_grid.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -10), d + Vector2(8, 0), d + Vector2(0, 10), d + Vector2(-8, 0)]),
				Color(1.0, 0.85, 0.4))
		for m in Campaign.MATCHES_PER:
			var info: Dictionary = Campaign.match_info(i, m)
			var r := Rect2(x, TOP + 56 + m * (CELL_H + 8), COL_W, CELL_H)
			_draw_cell(r, info, _state(i, m), pulse, font)
	# Final.
	var fx: float = _col_x(Campaign.TOURNAMENTS)
	var flit: float = 0.65 if _t >= Campaign.TOURNAMENTS else 0.4
	UiStyle.draw_thumb(_grid, UiStyle.arena_texture("kut"), Rect2(fx, TOP - 10, COL_W, 66 + Campaign.MATCHES_PER * (CELL_H + 8)),
		Color(flit, flit, flit))
	var fh := Rect2(fx, TOP - 10, COL_W, 56)
	_grid.draw_rect(fh, Color(0.25, 0.05, 0.05, 0.85))
	_grid.draw_string(font, Vector2(fx, TOP + 26), tr("Kut Arenası"), HORIZONTAL_ALIGNMENT_CENTER, COL_W, 24, Color(1.0, 0.6, 0.5))
	var fr := Rect2(fx, TOP + 56, COL_W, CELL_H * 4 + 24)
	_draw_cell(fr, Campaign.match_info(Campaign.TOURNAMENTS, 0), _state(Campaign.TOURNAMENTS, 0), pulse, font)


## 0 = kilitli, 1 = sıradaki, 2 = kazanıldı.
func _state(t: int, m: int) -> int:
	if Campaign.is_finished() or t < _t or (t == _t and m < _m):
		return 2
	if t == _t and m == _m:
		return 1
	return 0


func _draw_cell(r: Rect2, info: Dictionary, state: int, pulse: float, font: Font) -> void:
	var champ: bool = info["kind"] != "oncu"
	var base := Color(0.06, 0.06, 0.08, 0.72) if not champ else Color(0.16, 0.11, 0.05, 0.78)
	if state == 0:
		base = Color(base.darkened(0.5), 0.8)
	_grid.draw_rect(r, base)
	_grid.draw_rect(r, Color(0.85, 0.66, 0.32, 0.35 if state != 0 else 0.15), false, 1.5)
	if state == 1:
		_grid.draw_rect(r.grow(2), Color(1.0, 0.85, 0.35, 0.5 + 0.5 * pulse), false, 4.0)
	var col := Color.WHITE if state != 0 else Color(0.5, 0.5, 0.55)
	var cy: float = r.position.y + r.size.y * 0.5
	_grid.draw_string(font, Vector2(r.position.x, cy - 6), str(info["name"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, col)
	var kind: String = tr("Şampiyon") if info["kind"] == "champion" else (tr("Final") if info["kind"] == "final" else tr("Öncü"))
	_grid.draw_string(font, Vector2(r.position.x, cy + 22), "%s · %d %s" % [kind, info["points"], tr("puan")],
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, col.darkened(0.25))
	if state == 2:
		var p := r.position + Vector2(12, 16)  # tik işareti
		_grid.draw_polyline(PackedVector2Array([p, p + Vector2(6, 7), p + Vector2(18, -6)]), Color(0.5, 0.95, 0.5), 4.0)


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)
