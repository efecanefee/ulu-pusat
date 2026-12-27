extends Control
## Teçhizat ekranı: üç yuvaya (zırh, kabza, miğfer) teçhizat kuşan.
## "Pusat" yalnızca efsanevi kılıçtır (Bilge İnal'in armağanı); ödüllerin adı "teçhizat" (Efecan, 2026-12-06).
## Seçim user://progress.cfg dosyasına yazılır; maç ve antrenman oradan okur.
## Yenilenmiş görünüm (Efecan geri bildirimi): solda boyalı savaşçı giydikleriyle, ortada yuva sekmeleri ve
## teçhizat kartları (açılmamış olanlar "?" gizli kart), sağda seçilenin ayrıntısı ve değer çubukları.
## Tuşlar: Esc geri · Enter maça/haritaya · T antrenman · 1/2/3 ya da Q/E yuva değiştir

const UiStyle := preload("res://scripts/ui/ui_style.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const Equipment := preload("res://scripts/equipment/equipment.gd")
const EquipmentData := preload("res://scripts/equipment/equipment_data.gd")
const FighterStats := preload("res://scripts/equipment/fighter_stats.gd")
const GearAbilities := preload("res://scripts/equipment/gear_abilities.gd")
const FighterArt := preload("res://scripts/ui/fighter_art.gd")
const FighterSprites := preload("res://scripts/character/fighter_sprites.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")

const MATCH_SCENE := "res://scenes/main/match.tscn"
const TRAINING_SCENE := "res://scenes/main/training.tscn"
const TRIBE_SCENE := "res://scenes/main/tribe_select.tscn"
const STAT_ROWS := [
	["power", "İtme gücü"], ["resist", "Savrulma direnci"], ["sturdy", "Savunma sağlamlığı"],
	["air", "Hava kontrolü"], ["move", "Hareket hızı"], ["recover", "Doğrulma hızı"],
	["guard_speed", "Savunmaya geçiş"], ["swing", "Savuruş hızı"], ["charge", "Güç biriktirme süresi"],
	["reach", "Menzil"], ["mass", "Kütle"],
]
## Düşük olması iyi olan değerler.
const LOWER_IS_BETTER := ["charge", "mass"]

const GOLD := Color(0.95, 0.78, 0.42)
const GOLD_DIM := Color(0.85, 0.66, 0.32, 0.8)
const INK := Color(0.05, 0.035, 0.025)
const GOOD := Color(0.56, 0.88, 0.56)
const BAD := Color(1.0, 0.56, 0.48)

const LEFT := Rect2(90, 170, 560, 780)
const MID_X := 690.0
const RIGHT := Rect2(1390, 170, 440, 780)
const CARD := Vector2(330, 150)

var _tribe: Resource
var _equipped: Array = []
var _slot: int = 0
var _hover: EquipmentData
var _tabs: Array[Button] = []
var _cards_root: Control
var _preview: Control
var _detail: Control
var _count_label: Label
var _time: float = 0.0
var _font: Font


func _ready() -> void:
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", "bozkir")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	_tribe = Tribes.get_selected()
	_equipped = Equipment.get_equipped_items()
	_font = ThemeDB.fallback_font
	if get_theme_default_font():
		_font = get_theme_default_font()
	_build()
	_select_slot(0)


# ----------------------------------------------------------------------------- girdi

func _unhandled_input(event: InputEvent) -> void:
	if Campaign.input_blocked():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_ESCAPE:
			get_tree().change_scene_to_file(_back_scene())
		KEY_ENTER, KEY_KP_ENTER:
			get_tree().change_scene_to_file(_fight_scene())
		KEY_T:
			get_tree().change_scene_to_file(TRAINING_SCENE)
		KEY_1:
			_select_slot(0)
		KEY_2:
			_select_slot(1)
		KEY_3:
			_select_slot(2)
		KEY_Q:
			_select_slot((_slot + 2) % 3)
		KEY_E:
			_select_slot((_slot + 1) % 3)


func _process(delta: float) -> void:
	_time += delta
	_preview.queue_redraw()
	for c in _cards_root.get_children():
		(c as Control).queue_redraw()  # gizli kartların "?" işareti nabız gibi atar


func _equip(item: EquipmentData) -> void:
	if not Equipment.is_unlocked(item.id):
		_sfx("beep", -14.0, 0.6)
		return
	Equipment.equip(item)
	_equipped[int(item.slot)] = item
	_sfx("beep", -12.0, 1.2)
	_redraw_all()


func _select_slot(slot: int) -> void:
	_slot = slot
	_hover = null
	for i in _tabs.size():
		_tabs[i].button_pressed = i == slot
	_build_cards()
	_redraw_all()


func _redraw_all() -> void:
	for c in _cards_root.get_children():
		(c as Control).queue_redraw()
	_detail.queue_redraw()
	_preview.queue_redraw()


## Ayrıntıda gösterilen teçhizat: üstüne gelinen ya da bu yuvada kuşanılan.
func _focus() -> EquipmentData:
	return _hover if _hover else _equipped[_slot]


# ----------------------------------------------------------------------------- kurulum

func _build() -> void:
	UiStyle.screen_bg(self, 0.7)
	# Ortada sıcak, loş ışık (çadır içi ocak ışığı gibi); kenarlar karanlık.
	var glow := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.45)
	gt.fill_to = Vector2(0.5, 1.15)
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.32, 0.12, 0.28))
	g.set_color(1, Color(0, 0, 0, 0.55))
	gt.gradient = g
	gt.width = 256
	gt.height = 144
	glow.texture = gt
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	var title := _label(tr("TEÇHİZAT"), Vector2(LEFT.position.x, 46), Vector2(900, 80), 58)
	title.add_theme_color_override("font_color", GOLD)
	UiStyle.outline(title)
	UiStyle.divider(self, LEFT.position.x + 200.0, 108.0, 400.0)
	var sub := _label(tr("Boyun: %s") % tr(str(_tribe.get("display_name"))) + "   ·   " \
		+ tr("Kılıcın her zaman Pusat'tır. Teçhizat, Destan'da o boyun şampiyonunu yenince açılır."),
		Vector2(LEFT.position.x + 4, 132), Vector2(1700, 32), 20)
	sub.modulate = Color(0.85, 0.83, 0.8)

	# Sol: savaşçı önizlemesi (arena resmi önünde).
	UiStyle.ornate_panel(self, LEFT.position, LEFT.size, 0.0)
	_preview = Control.new()
	_preview.position = LEFT.position
	_preview.size = LEFT.size
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.clip_contents = true
	_preview.draw.connect(_draw_preview)
	add_child(_preview)
	UiStyle.front_frame(self, LEFT.position, LEFT.size)

	# Orta: yuva sekmeleri + kartlar.
	for slot in 3:
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.text = "%d  %s" % [slot + 1, tr(Equipment.SLOT_NAMES[slot])]
		b.position = Vector2(MID_X + slot * (CARD.x * 2.0 + 20.0) / 3.0, LEFT.position.y)
		b.size = Vector2((CARD.x * 2.0 + 20.0) / 3.0 - 10.0, 62)
		b.add_theme_font_size_override("font_size", 26)
		UiStyle.ornate_button(b)
		b.pressed.connect(_select_slot.bind(slot))
		add_child(b)
		_tabs.append(b)
	_cards_root = Control.new()
	_cards_root.position = Vector2(MID_X, LEFT.position.y + 84)
	_cards_root.size = Vector2(CARD.x * 2.0 + 20.0, 640)
	add_child(_cards_root)
	# "2 / 3 açıldı": sekmelerin üstünde, sağa yaslı (boşlukta yüzmesin).
	_count_label = _label("", Vector2(MID_X, LEFT.position.y - 36), Vector2(CARD.x * 2.0 + 20.0, 30), 19)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count_label.modulate = Color(0.85, 0.8, 0.7)

	# Sağ: ayrıntı ve değerler.
	UiStyle.ornate_panel(self, RIGHT.position, RIGHT.size, 0.95)
	_detail = Control.new()
	_detail.position = RIGHT.position
	_detail.size = RIGHT.size
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.draw.connect(_draw_detail)
	add_child(_detail)

	var row: Array[Button] = UiStyle.button_row(self, [
		[tr("Geri  (Esc)"), func() -> void: get_tree().change_scene_to_file(_back_scene())],
		[tr("Antrenmana başla  (T)"), func() -> void: get_tree().change_scene_to_file(TRAINING_SCENE)],
		[tr("Turnuva haritası  (Enter)") if Campaign.from_map else tr("Maça başla  (Enter)"),
			func() -> void: get_tree().change_scene_to_file(_fight_scene())],
	], 975.0, 420.0)
	for b in row:
		UiStyle.ornate_button(b)


func _build_cards() -> void:
	for c in _cards_root.get_children():
		c.queue_free()
	var items: Array = Equipment.items_for_slot(_slot)
	var open := 0
	for i in items.size():
		var item: EquipmentData = items[i]
		var unlocked: bool = Equipment.is_unlocked(item.id)
		if unlocked:
			open += 1
		var card := Control.new()
		card.position = Vector2((i % 2) * (CARD.x + 20.0), floori(i / 2.0) * (CARD.y + 18.0))
		card.size = CARD
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
		card.draw.connect(_draw_card.bind(card, item, unlocked))
		card.mouse_entered.connect(func() -> void:
			_hover = item
			_redraw_all())
		card.mouse_exited.connect(func() -> void:
			if _hover == item:
				_hover = null
				_redraw_all())
		card.gui_input.connect(func(ev: InputEvent) -> void:
			var mb := ev as InputEventMouseButton
			if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_equip(item))
		_cards_root.add_child(card)
	_count_label.text = tr("%d / %d açıldı") % [open, items.size()] if open < items.size() \
		else tr("Bu yuvadaki bütün teçhizat açıldı")


# ----------------------------------------------------------------------------- çizim

func _draw_card(card: Control, item: EquipmentData, unlocked: bool) -> void:
	var r := Rect2(Vector2.ZERO, CARD)
	var equipped: bool = _equipped[_slot] != null and _equipped[_slot].id == item.id
	var hovered: bool = _hover == item
	# Deri kart, altın çerçeve; kuşanılan parlak çerçeveli, gizli olan soluk.
	var sh := StyleBoxFlat.new()
	sh.bg_color = Color(0, 0, 0, 0)
	sh.shadow_color = Color(0, 0, 0, 0.55)
	sh.shadow_size = 10
	card.draw_style_box(sh, r.grow(-4))
	var lt: Color = Color(1.25, 1.1, 0.95) if equipped else (Color(1.05, 1.0, 0.95) if hovered else Color(0.85, 0.85, 0.85))
	if not unlocked:
		lt = Color(0.45, 0.45, 0.47)
	UiStyle.draw_leather(card, r.grow(-4), 1.0, lt)
	var fr: StyleBox = UiStyle.frame_box("frame_card_on" if equipped else "frame_card", 32.0)
	card.draw_style_box(fr, r)
	if not unlocked:
		card.draw_rect(r.grow(-4), Color(0.05, 0.05, 0.06, 0.35))
	var icon_r := Rect2(16, 16, 118, 118)
	var ib := StyleBoxFlat.new()
	ib.set_corner_radius_all(6)
	ib.bg_color = Color(0, 0, 0, 0.42)
	ib.border_color = Color(0.55, 0.42, 0.22, 0.55)
	ib.set_border_width_all(1)
	card.draw_style_box(ib, icon_r)
	if unlocked:
		_draw_icon(card, item, icon_r)
		_text(card, tr(item.display_name), Vector2(150, 30), 20, Color(0.96, 0.93, 0.86), CARD.x - 160.0, 2)
		_badge(card, tr(item.weight), Vector2(150, 96), _weight_color(item.weight))
		if equipped:
			_badge(card, tr("Kuşanıldı"), Vector2(150 + 90, 96), GOLD)
	else:
		# Gizli kart: ne olduğu görünmez, kazanılacağı belli.
		var pulse: float = 0.6 + 0.25 * sin(Time.get_ticks_msec() / 400.0)
		card.draw_string(_font, Vector2(48, 106), "?", HORIZONTAL_ALIGNMENT_CENTER, 54, 76,
			Color(0.95, 0.8, 0.45, pulse))
		_text(card, tr("Gizli teçhizat"), Vector2(150, 34), 21, Color(0.9, 0.85, 0.75), CARD.x - 160.0, 1)
		var who: String = _tribe_name(item.tribe_id)
		_text(card, tr("%s şampiyonunu yen, armağanı senin olsun.") % who, Vector2(150, 62), 16,
			Color(0.7, 0.68, 0.64), CARD.x - 160.0, 3)


func _draw_icon(ci: CanvasItem, item: EquipmentData, r: Rect2) -> void:
	var c: Vector2 = r.get_center()
	# Boyalı teçhizat resmi varsa simge olarak o gösterilir (en-boy oranı korunur, kutuya sığar).
	var painted: Texture2D = null
	var sp: Dictionary = FighterSprites.get_set(str(_tribe.get("id")))
	if int(item.slot) == 0:
		painted = FighterSprites.armor_tex(int(item.style), "torso")
		if painted == null and not sp.is_empty():
			painted = sp["torso"]  # Oba zırhı: boyun kendi kıyafeti
	elif int(item.slot) == 2:
		painted = FighterSprites.helmet_tex(int(item.style))
		if painted == null and int(item.style) < 0 and not sp.is_empty():
			painted = sp["head"]  # Oba başlığı: boyun kendi başlığı
	elif int(item.slot) == 1:
		# Kabza: menüdeki çelik kılıç, çapraz.
		ci.draw_set_transform(c + Vector2(-30, 34), 0.0, Vector2.ONE * 1.55)
		FighterArt.draw_menu_sword(ci, Vector2(8, -6), Vector2(0.62, -0.78), 48.0, int(item.style))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if painted:
		var ts := Vector2(painted.get_width(), painted.get_height())
		var k: float = minf((r.size.x - 8.0) / ts.x, (r.size.y - 8.0) / ts.y)
		ci.draw_texture_rect(painted, Rect2(c - ts * k * 0.5, ts * k), false)
		return
	match int(item.slot):
		0:
			ci.draw_set_transform(c + Vector2(0, 8), 0.0, Vector2.ONE * 2.6)
			if item.style > 0:
				FighterSprites._draw_cuirass(ci, 32.0, item.style)
			else:
				# Oba zırhı: keçe kaftan.
				var felt := PackedVector2Array([Vector2(-12, -16), Vector2(12, -16), Vector2(14, 14), Vector2(-14, 14)])
				FighterSprites._poly(ci, felt, Color(0.5, 0.42, 0.32))
				ci.draw_line(Vector2(0, -16), Vector2(0, 14), Color(0.3, 0.24, 0.17), 1.2)
				ci.draw_line(Vector2(-13, 4), Vector2(13, 4), Color(0.62, 0.3, 0.2), 2.0)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		1:
			ci.draw_set_transform(c, -0.75, Vector2.ONE * 2.4)
			var blade := Color(0.85, 0.87, 0.92)
			ci.draw_line(Vector2(0, -6), Vector2(0, -24), blade, 3.0)
			var guard := Color(0.82, 0.66, 0.3) if item.style != 2 else Color(0.6, 0.6, 0.66)
			var gw: float = 10.0 if item.style == 2 else (6.0 if item.style == 1 else 8.0)
			ci.draw_line(Vector2(-gw, -6), Vector2(gw, -6), guard, 3.0)
			var grip := Color(0.4, 0.26, 0.15) if item.style != 1 else Color(0.3, 0.5, 0.42)
			ci.draw_line(Vector2(0, -5), Vector2(0, 10 if item.style != 1 else 8), grip, 3.4)
			ci.draw_circle(Vector2(0, 12), 4.0 if item.style == 2 else 2.6, guard)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		2:
			ci.draw_set_transform(c + Vector2(0, 14), 0.0, Vector2.ONE * 3.0)
			if item.style >= 0:
				FighterSprites._draw_helmet(ci, Vector2.ZERO, 13.0, item.style)
			else:
				# Oba başlığı: keçe börk.
				var cap := PackedVector2Array()
				for i in 9:
					var a: float = PI + i * (PI / 8.0)
					cap.append(Vector2(cos(a) * 13.0, sin(a) * 15.0))
				FighterSprites._poly(ci, cap, Color(0.55, 0.4, 0.28))
				ci.draw_line(Vector2(-13, 0), Vector2(13, 0), Color(0.35, 0.25, 0.17), 3.0)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_preview() -> void:
	var ci: Control = _preview
	var r := Rect2(Vector2.ZERO, LEFT.size)
	var tex: Texture2D = UiStyle.arena_texture(str(_tribe.get("id")))
	if tex:
		UiStyle.draw_thumb(ci, tex, r.grow(-3), Color(0.5, 0.5, 0.55, 0.92))
	# Altta yumuşak geçişli koyu zemin: savaşçı öne çıksın, parça adları okunsun.
	for i in 24:
		var gy: float = r.size.y - 240.0 + i * 10.0
		ci.draw_rect(Rect2(3, gy, r.size.x - 6, 10.0), Color(0.02, 0.015, 0.01, 0.8 * float(i + 1) / 24.0))
	var armor: int = 0
	var hilt: int = 0
	var helmet: int = -1
	var hg: int = int(_tribe.get("headgear"))
	var shown: Array = _equipped.duplicate()
	if _hover and Equipment.is_unlocked(_hover.id):
		shown[int(_hover.slot)] = _hover  # üstüne gelince denenmiş hâli görünür
	for e in shown:
		if e == null:
			continue
		match int(e.slot):
			0:
				armor = e.style
			1:
				hilt = e.style
			2:
				if e.style >= 0:
					helmet = e.style
					hg = e.style
	var bob: float = sin(_time * 2.2) * 4.0
	# Uzun miğfer (kurt başı) çerçeveden taşmasın: savaşçı biraz küçülür ve aşağı iner.
	var tall: bool = helmet == 7
	var fs: float = 3.5 if tall else 4.0
	var fy: float = 418.0 if tall else 388.0
	# Ayak altında yumuşak gölge (savaşçı havada durmasın).
	var foot_y: float = fy + 40.0 * fs - 6.0
	for i in 6:
		var k: float = 1.0 - float(i) / 6.0
		ci.draw_set_transform(Vector2(r.size.x * 0.47, foot_y), 0.0, Vector2(1.0, 0.22))
		ci.draw_circle(Vector2.ZERO, (40.0 + i * 16.0) * fs / 4.0, Color(0, 0, 0, 0.1 * k))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	FighterArt.draw_figure(ci, Vector2(r.size.x * 0.47, fy + bob), fs, hg, _tribe.get("accent_color"),
		_tribe.get("body_color"), armor, hilt, str(_tribe.get("id")), helmet)
	# Kuşanılan üç parça.
	for i in 3:
		var e: EquipmentData = shown[i]
		var y: float = r.size.y - 180 + i * 52
		_text(ci, tr(Equipment.SLOT_NAMES[i]).to_upper(), Vector2(44, y + 16), 14, GOLD_DIM, 200, 1)
		_text(ci, tr(e.display_name) if e else "-", Vector2(44, y + 40), 21, Color(0.96, 0.93, 0.86), r.size.x - 80, 1)


func _draw_detail() -> void:
	var ci: Control = _detail
	var item: EquipmentData = _focus()
	var x := 56.0
	var w: float = RIGHT.size.x - 112.0
	var y := 74.0
	if item and Equipment.is_unlocked(item.id):
		y = _text(ci, tr(item.display_name), Vector2(x, y), 27, GOLD, w, 2) + 6.0
		_badge(ci, tr(item.weight), Vector2(x, y), _weight_color(item.weight))
		y += 26.0 + 30.0  # rozetin altı + bir satır boşluk (yazının taban çizgisi)
		y = _text(ci, tr(item.description), Vector2(x, y), 18, Color(0.85, 0.83, 0.8), w, 4) + 10.0
		# Özel yetenek (asıl farkı yaratan): altın başlık + tek cümle.
		if item.ability != "":
			y = _text(ci, tr("Yetenek: %s") % tr(GearAbilities.ability_name(item.ability)), Vector2(x, y), 19,
				GOLD, w, 1) + 4.0
			y = _text(ci, tr(GearAbilities.ability_text(item.ability)), Vector2(x, y), 17,
				Color(0.95, 0.9, 0.75), w, 3) + 10.0
		var fx: Array = item.get_effects()
		if fx.is_empty():
			y = _text(ci, tr("Nötr: hiçbir değeri değiştirmez."), Vector2(x, y), 18, Color(0.75, 0.75, 0.75), w, 1)
		for e in fx:
			var v: int = e[1]
			var good: bool = (v < 0) if e[2] in ["charge_time", "mass"] else (v > 0)
			_text(ci, tr(str(e[0])), Vector2(x, y), 18, Color(0.9, 0.88, 0.84), w - 70, 1)
			_text(ci, "%s%d%%" % ["+" if v > 0 else "", v], Vector2(x + w - 64, y), 18, GOOD if good else BAD, 64, 1)
			y += 22.0
	else:
		y = _text(ci, tr("Gizli teçhizat"), Vector2(x, y), 27, GOLD, w, 1) + 10.0
		y = _text(ci, tr("Destan'da bir boyun şampiyonunu yendiğinde onun armağanı burada açılır."),
			Vector2(x, y), 17, Color(0.8, 0.78, 0.74), w, 4)
	# Değer çubukları: kuşanılan hâl, üstüne gelinen parça varsa farkı.
	y = maxf(y + 16.0, 388.0)
	_text(ci, tr("Toplam (boy + teçhizat)"), Vector2(x, y), 20, GOLD, w, 1)
	y += 26.0
	var now: Dictionary = FighterStats.compute(_tribe, _equipped, 0)
	var after: Dictionary = now
	if _hover and Equipment.is_unlocked(_hover.id):
		var trial: Array = _equipped.duplicate()
		trial[int(_hover.slot)] = _hover
		after = FighterStats.compute(_tribe, trial, 0)
	var row_h: float = clampf((RIGHT.size.y - 64.0 - y) / float(STAT_ROWS.size()), 21.0, 28.0)
	var bar_x: float = x + 178.0
	var bar_w: float = w - 178.0 - 40.0
	for row in STAT_ROWS:
		var k: String = row[0]
		var v0: int = now[k]
		var v1: int = after[k]
		_text(ci, tr(str(row[1])), Vector2(x, y + 15), 17, Color(0.86, 0.84, 0.8), 176, 1)
		var bar := Rect2(bar_x, y + 1, bar_w, 15)
		var cx: float = bar.position.x + bar.size.x * 0.5
		var px := func(v: int) -> float:
			return bar.position.x + bar.size.x * clampf((v - FighterStats.MIN_PCT) / float(FighterStats.MAX_PCT - FighterStats.MIN_PCT), 0.0, 1.0)
		var better := func(v: int) -> bool:
			return v < 100 if k in LOWER_IS_BETTER else v > 100
		var col: Color = Color(0.85, 0.85, 0.85) if v1 == 100 else (GOOD if better.call(v1) else BAD)
		var a: float = minf(cx, px.call(v1))
		var b: float = maxf(cx, px.call(v1))
		UiStyle.draw_stat_bar(ci, bar, a, b, col)
		# Orta (100) işareti: küçük altın baklava.
		var dm := Vector2(cx, bar.position.y - 1.5)
		ci.draw_colored_polygon(PackedVector2Array([dm + Vector2(0, -4), dm + Vector2(3.5, 0), dm + Vector2(0, 4),
			dm + Vector2(-3.5, 0)]), GOLD)
		if v1 != v0:
			ci.draw_line(Vector2(px.call(v0), bar.position.y - 3), Vector2(px.call(v0), bar.end.y + 3), Color(1, 1, 1, 0.85), 2.0)
		_text(ci, str(v1), Vector2(bar.end.x + 8, y + 15), 17, col, 40, 1)
		y += row_h


# ----------------------------------------------------------------------------- yardımcılar

## Yazı çizer, sığmazsa satırlara böler. Son satırın altındaki y'yi döndürür.
func _text(ci: CanvasItem, text: String, pos: Vector2, size: int, col: Color, width: float, max_lines: int) -> float:
	var lines: PackedStringArray = _wrap(text, size, width)
	var y: float = pos.y
	for i in mini(lines.size(), max_lines):
		var t: String = lines[i]
		if i == max_lines - 1 and lines.size() > max_lines:
			t = t.substr(0, maxi(t.length() - 1, 0)) + "…"
		ci.draw_string(_font, Vector2(pos.x, y), t, HORIZONTAL_ALIGNMENT_LEFT, width, size, col)
		y += size * 1.3
	return y


func _wrap(text: String, size: int, width: float) -> PackedStringArray:
	var out: PackedStringArray = []
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" "):
			var trial: String = word if line == "" else line + " " + word
			if _font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
				out.append(line)
				line = word
			else:
				line = trial
		out.append(line)
	return out


func _badge(ci: CanvasItem, text: String, pos: Vector2, col: Color) -> void:
	var size := 15
	var tw: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(11)
	sb.bg_color = Color(col.r, col.g, col.b, 0.18)
	sb.border_color = col
	sb.set_border_width_all(1)
	ci.draw_style_box(sb, Rect2(pos, Vector2(tw + 22, 26)))
	ci.draw_string(_font, pos + Vector2(11, 19), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _weight_color(weight: String) -> Color:
	match weight:
		"hafif":
			return Color(0.55, 0.85, 0.95)
		"ağır":
			return Color(0.95, 0.6, 0.45)
	return Color(0.85, 0.82, 0.72)


func _tribe_name(id: String) -> String:
	var t: Resource = Tribes.get_by_id(id)
	return tr(str(t.get("display_name"))) if t else id


## Destan haritasından gelindiyse geri ve ileri haritaya döner.
func _back_scene() -> String:
	return Campaign.MAP_SCENE if Campaign.from_map else TRIBE_SCENE


func _fight_scene() -> String:
	return Campaign.MAP_SCENE if Campaign.from_map else MATCH_SCENE


func _label(text: String, pos: Vector2, size_px: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size_px
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)
