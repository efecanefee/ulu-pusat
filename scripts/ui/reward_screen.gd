extends Control
## Ödül ekranı (Destan): şampiyon yenilince kazanılanlar tek tek görünür.
##   1 Yeni tamga Pusat'ın bıçağına oturur (kazanılan öteki tamgalarla yan yana, 7 yuva).
##   2 Şampiyonun armağanı Kayra'nın üstünde ve yanında büyük görünür; ne işe yaradığı yazar.
##   3 Boya verilen sözün (seçimin) dövüşteki etkisi tek satır.
## Enter: kuşan ve yola çık · Esc: kuşanmadan yola çık. Akış: road_trip.gd

const RoadTrip := preload("res://scripts/progression/road_trip.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const TribeChoices := preload("res://scripts/progression/tribe_choices.gd")
const Equipment := preload("res://scripts/equipment/equipment.gd")
const EquipmentData := preload("res://scripts/equipment/equipment_data.gd")
const Abilities := preload("res://scripts/equipment/gear_abilities.gd")
const FighterArt := preload("res://scripts/ui/fighter_art.gd")
const FighterSprites := preload("res://scripts/character/fighter_sprites.gd")
const SwordPaint := preload("res://scripts/combat/sword_paint.gd")
const TamgaArt := preload("res://scripts/ui/tamga_art.gd")
const UiStyle := preload("res://scripts/ui/ui_style.gd")

const GOLD := Color(0.95, 0.78, 0.44)
const PAPER := Color(0.95, 0.91, 0.83)
const GOOD := Color(0.62, 0.86, 0.52)
const BAD := Color(0.93, 0.50, 0.42)
const STAMP_AT := 1.0              # tamganın bıçağa vurduğu an (sn)
const GEAR_AT := 2.0               # armağanın belirdiği an
const TEXT_AT := 2.7
const BUTTONS_AT := 3.5
const BLADE := Vector2(610, 268)   # balçağın yeri
const BLADE_LEN := 900.0

var _t: float = 0.0
var _item: EquipmentData
var _tribe: Resource               # yenilen boy
var _mine: Resource                # oyuncunun boyu
var _beaten: Array = []
var _paint: Control
var _sparks: Array = []
var _stamped: bool = false
var _shown: bool = false
var _leaving: bool = false
var _row: Array[Button] = []
var _shake: float = 0.0
var _soft: GradientTexture2D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().paused = false
	Engine.time_scale = 1.0
	if RoadTrip.from_id == "":                       # ekran tek başına açıldı: örnek ödül
		RoadTrip.from_id = "pecenek"
		RoadTrip.to_id = "uygur"
		RoadTrip.reward = Campaign.reward_for("pecenek")
		RoadTrip.t = 1
	_rng.seed = 4
	_soft = GradientTexture2D.new()
	_soft.width = 256
	_soft.height = 256
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
	_soft.gradient = g
	_tribe = Tribes.get_by_id(RoadTrip.from_id)
	_mine = Tribes.get_by_id(Campaign.player_tribe_id())
	_item = Equipment.get_by_id(RoadTrip.reward)
	_beaten = Campaign.get_beaten()
	if not RoadTrip.from_id in _beaten:
		_beaten.append(RoadTrip.from_id)
	_paint = Control.new()
	_paint.size = Vector2(1920, 1080)
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.draw.connect(_draw_all)
	add_child(_paint)
	var wearing: bool = _item != null and Equipment.get_equipped(int(_item.slot)) == _item
	var items: Array = [[tr("Yola çık  (Enter)"), _leave.bind(false)]]
	if _item and not wearing:
		items = [[tr("Kuşan ve yola çık  (Enter)"), _leave.bind(true)], [tr("Yola çık  (Esc)"), _leave.bind(false)]]
	_row = UiStyle.button_row(self, items, 978.0, 460.0, 30.0, 70.0, 26)
	for b: Button in _row:
		b.modulate.a = 0.0
		b.disabled = true
	Campaign.block_input(get_tree(), 0.5)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play_music", "bozkir")


func _process(delta: float) -> void:
	_t += delta
	_shake = maxf(0.0, _shake - delta * 3.0)
	if _t >= STAMP_AT and not _stamped:
		_stamped = true
		_shake = 1.0
		_sfx("knockdown", -2.0, 0.8)
		_sfx("clash", -8.0, 0.75)
		var c: Vector2 = _slot(_beaten.size() - 1)
		for i in 46:
			var v := Vector2.from_angle(_rng.randf_range(-PI, 0.0) + _rng.randf_range(-0.3, 0.3)) * _rng.randf_range(120.0, 620.0)
			_sparks.append([c, v, _rng.randf_range(0.5, 1.3), _rng.randf_range(1.5, 3.5)])
	if _t >= GEAR_AT and _t - delta < GEAR_AT:
		_sfx("charge_full", -8.0, 0.9)
	for s: Array in _sparks:
		s[0] += s[1] * delta
		s[1] = s[1] * (1.0 - 1.6 * delta) + Vector2(0, 520.0 * delta)
		s[2] -= delta
	_sparks = _sparks.filter(func(s: Array) -> bool: return s[2] > 0.0)
	if _t >= BUTTONS_AT and not _shown:
		_shown = true
		for b: Button in _row:
			b.disabled = false
			create_tween().tween_property(b, "modulate:a", 1.0, 0.35)
		_row[0].grab_focus()
	_paint.position = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 7.0 * _shake
	_paint.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if Campaign.input_blocked() or event.is_echo() or not event.is_pressed():
		return
	var key := event as InputEventKey
	if key == null:
		return
	if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE] and not _shown:
		get_viewport().set_input_as_handled()
		_t = maxf(_t, STAMP_AT if _t < STAMP_AT else BUTTONS_AT)     # bekletmeden göster
	elif key.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_leave(false)
	elif key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_leave(_row.size() > 1)


func _leave(wear: bool) -> void:
	if _leaving or not _shown:
		return
	_leaving = true
	if wear and _item:
		Equipment.equip(_item)
		_sfx("parry", -6.0, 0.9)
	RoadTrip.after_reward(get_tree())


# ------------------------------------------------------------------ çizim

## "Peçenekler" -> "Peçenek"
func _one(many: String) -> String:
	return many.trim_suffix("ler").trim_suffix("lar")


## Yumuşak ışık lekesi.
func _glow(c: Vector2, radius: Vector2, col: Color) -> void:
	_paint.draw_texture_rect(_soft, Rect2(c - radius, radius * 2.0), false, col)

## Bıçaktaki i. tamga yuvası.
func _slot(i: int) -> Vector2:
	return BLADE + Vector2(92.0 + i * 112.0, 0.0)


func _in(from: float, time: float = 0.5) -> float:
	return smoothstep(0.0, 1.0, clampf((_t - from) / time, 0.0, 1.0))


func _text(f: Font, text: String, p: Vector2, size: int, col: Color, ink: int = 6) -> void:
	_paint.draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink, Color(0.03, 0.02, 0.01, 0.85 * col.a))
	_paint.draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _mid(f: Font, text: String, x: float, y: float, size: int, col: Color, ink: int = 6) -> void:
	_text(f, text, Vector2(x - f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5, y), size, col, ink)


## Yazıyı genişliğe göre böler, son satırın altını döndürür.
func _block(f: Font, text: String, p: Vector2, width: float, size: int, col: Color) -> float:
	var line: String = ""
	var y: float = p.y
	for w: String in text.split(" "):
		var next: String = w if line == "" else line + " " + w
		if f.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			_text(f, line, Vector2(p.x, y), size, col)
			y += size * 1.34
			line = w
		else:
			line = next
	_text(f, line, Vector2(p.x, y), size, col)
	return y + size * 1.34


func _draw_all() -> void:
	var big: Font = UiStyle.title_font()
	var f: Font = _paint.get_theme_default_font()
	# Arkada yenilen boyun arenası.
	_paint.draw_rect(Rect2(-20, -20, 1960, 1120), Color(0.03, 0.022, 0.018))
	var tex: Texture2D = UiStyle.arena_thumb(RoadTrip.from_id, Vector2(1920, 1080))
	if tex:
		var z: float = 1.03 + 0.02 * minf(_t * 0.1, 1.0)
		var sz := Vector2(1920, 1080) * z
		_paint.draw_texture_rect(tex, Rect2((Vector2(1920, 1080) - sz) * 0.5, sz), false, Color(0.40, 0.37, 0.36))
	var dk := Color(0.02, 0.012, 0.008, 0.90)
	_paint.draw_polygon(PackedVector2Array([Vector2(-20, -20), Vector2(1940, -20), Vector2(1940, 420), Vector2(-20, 420)]), PackedColorArray([dk, dk, Color(dk, 0.25), Color(dk, 0.25)]))
	_paint.draw_polygon(PackedVector2Array([Vector2(-20, 420), Vector2(1940, 420), Vector2(1940, 1100), Vector2(-20, 1100)]), PackedColorArray([Color(dk, 0.25), Color(dk, 0.25), dk, dk]))
	var a0: float = _in(0.0)
	_mid(big, UiStyle.upper(tr("%s yenildi") % tr(str(Campaign.INFO[RoadTrip.from_id]["champion"]))), 960, 92, 56, Color(GOLD, a0), 9)
	_mid(f, tr("%s tamgası Pusat'a işlendi  ·  %d / 7") % [_one(tr(str(_tribe.get("display_name")))), _beaten.size()], 960, 140, 27, Color(PAPER, _in(STAMP_AT, 0.4)))
	_blade(a0)
	if _item:
		_kayra(_in(GEAR_AT - 0.4, 0.6))
		_gear(big, f)
	for s: Array in _sparks:
		var k: float = clampf(s[2], 0.0, 1.0)
		_paint.draw_line(s[0], s[0] - s[1] * 0.022, Color(1.0, 0.62 + 0.3 * k, 0.25, k), s[3], true)


## Pusat boydan boya; kazanılan tamgalar bıçağında, yenisi üstüne iner.
func _blade(a: float) -> void:
	_glow(BLADE + Vector2(430, 0), Vector2(860, 170), Color(1.0, 0.70, 0.34, 0.24 * a * (1.0 + 1.6 * _shake)))
	var hilt: EquipmentData = Equipment.get_equipped(1)
	SwordPaint.draw(_paint, int(hilt.style) if hilt else 0, BLADE - Vector2(40.0 * (1.0 - a), 0), Vector2.RIGHT, BLADE_LEN, 1.25, Color(1, 1, 1, a))
	for i in 7:
		var c: Vector2 = _slot(i)
		var won: bool = i < _beaten.size()
		var fresh: bool = i == _beaten.size() - 1
		if fresh and _t < STAMP_AT:
			won = false
		_paint.draw_circle(c, 31.0, Color(0.03, 0.02, 0.01, 0.80 * a))
		if not won:
			_paint.draw_arc(c, 28.0, 0, TAU, 40, Color(GOLD, 0.35 * a), 2.0, true)
			continue
		_medal(c, str(_beaten[i]), 1.0, a, fresh)
	if _t < STAMP_AT and not _beaten.is_empty():                  # inen damga
		var k: float = clampf(_t / STAMP_AT, 0.0, 1.0)
		k = k * k * k
		var c: Vector2 = _slot(_beaten.size() - 1).lerp(Vector2(960, 620), 1.0 - k)
		_medal(c, str(_beaten[-1]), lerpf(5.2, 1.0, k), _in(0.1, 0.4), true)


func _medal(c: Vector2, id: String, s: float, a: float, fresh: bool) -> void:
	var tribe := Tribes.get_by_id(id)
	var glow: float = (0.5 + 0.5 * sin(_t * 3.2)) if fresh else 0.15
	_paint.draw_set_transform(c, 0.0, Vector2.ONE * s)
	_glow(Vector2.ZERO, Vector2(74, 74), Color(1.0, 0.70, 0.28, (0.15 + 0.6 * glow) * a))
	_paint.draw_circle(Vector2.ZERO, 30.0, Color(0.03, 0.02, 0.01, a))
	_paint.draw_circle(Vector2.ZERO, 27.0, Color(tribe.body_color.darkened(0.45), a))
	_paint.draw_arc(Vector2.ZERO, 27.0, 0, TAU, 44, Color(GOLD, a), 3.0, true)
	_paint.draw_set_transform(c, 0.0, Vector2.ONE * s * 1.15)
	TamgaArt.draw(_paint, Vector2.ZERO, id, Color(1.0, 0.90, 0.60, a), 3.0)
	_paint.draw_set_transform(Vector2.ZERO)


## Kayra armağanı kuşanmış: önce eski hâli, ışıkla birlikte yenisi.
func _kayra(a: float) -> void:
	var c := Vector2(470, 690)
	_glow(c, Vector2(430, 430), Color(1.0, 0.74, 0.38, 0.26 * a))
	_glow(Vector2(c.x, 940), Vector2(290, 52), Color(0, 0, 0, 0.9 * a))
	if a < 0.02:
		return
	var new_on: bool = _t >= GEAR_AT
	var armor: int = 0
	var hilt: int = 0
	var helmet: int = -1
	var hg: int = int(_mine.get("headgear"))
	for i in 3:
		var e: EquipmentData = _item if new_on and int(_item.slot) == i else Equipment.get_equipped(i)
		if e == null:
			continue
		match i:
			0:
				armor = int(e.style)
			1:
				hilt = int(e.style)
			2:
				if int(e.style) >= 0:
					helmet = int(e.style)
					hg = int(e.style)
	FighterArt.draw_figure(_paint, c + Vector2(0, 30.0 + sin(_t * 2.2) * 3.0), 4.35 if helmet != 7 else 4.0, hg, _mine.get("accent_color"),
		_mine.get("body_color"), armor, hilt, str(_mine.get("id")), helmet)
	var flash: float = clampf(1.0 - (_t - GEAR_AT) / 0.7, 0.0, 1.0) if new_on else 0.0
	_glow(c, Vector2(520, 520) * (1.25 - 0.25 * flash), Color(1.0, 0.92, 0.72, 0.95 * flash * flash))


func _gear(big: Font, f: Font) -> void:
	var a: float = _in(GEAR_AT, 0.45)
	if a <= 0.0:
		return
	var box := Rect2(850, 392, 900, 548)
	_paint.draw_set_transform(Vector2(40.0 * (1.0 - a), 0))
	UiStyle.draw_leather(_paint, box.grow(-8), 0.93 * a)
	_paint.draw_style_box(UiStyle.frame_box("frame_panel", 64.0), box)
	var pic := Rect2(896, 438, 236, 236)
	_paint.draw_rect(pic, Color(0.03, 0.02, 0.015, 0.75 * a))
	_glow(pic.get_center(), Vector2(118, 118), Color(1.0, 0.72, 0.34, 0.34 * a))
	_icon(pic.grow(-14), a)
	_paint.draw_rect(pic, Color(GOLD, 0.9 * a), false, 2.5)
	var x: float = 1166.0
	_text(f, UiStyle.upper(tr(Equipment.SLOT_NAMES[int(_item.slot)])) + "  ·  " + tr("%s armağanı") % tr(str(Campaign.INFO[RoadTrip.from_id]["champion"])), Vector2(x, 462), 19, Color(PAPER, 0.75 * a), 4)
	var size: int = 38
	while big.get_string_size(tr(_item.display_name), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > 540.0 and size > 24:
		size -= 1
	_text(big, tr(_item.display_name), Vector2(x, 508), size, Color(GOLD, a), 7)
	var b: float = _in(TEXT_AT, 0.4)
	_text(f, tr(Abilities.ability_name(_item.ability)), Vector2(x, 562), 30, Color(1.0, 0.88, 0.58, b))
	_block(f, tr(Abilities.ability_text(_item.ability)), Vector2(x, 600), 540.0, 25, Color(PAPER, b))
	_paint.draw_line(Vector2(900, 704), Vector2(1700, 704), Color(GOLD, 0.35 * b), 1.5)
	var fx: Array = _item.get_effects()
	for i in fx.size():
		var c: float = _in(TEXT_AT + 0.15 + i * 0.09, 0.3)
		var v: int = int(fx[i][1])
		var good: bool = (v < 0) if fx[i][2] in ["charge_time", "mass"] else (v > 0)
		var p := Vector2(904 + (i % 2) * 412, 744 + int(i / 2.0) * 36)
		_text(f, tr(str(fx[i][0])), p, 24, Color(PAPER, 0.95 * c), 5)
		var t: String = "%s%d%%" % ["+" if v > 0 else "−", absi(v)]
		_text(f, t, p + Vector2(372 - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, 0), 24, Color(GOOD if good else BAD, c), 5)
	var pick: String = TribeChoices.get_choice(RoadTrip.from_id)
	if pick != "":
		var c: float = _in(TEXT_AT + 0.7, 0.4)
		_paint.draw_line(Vector2(900, 844), Vector2(1700, 844), Color(GOLD, 0.35 * c), 1.5)
		_text(f, tr("Seçimin: %s") % tr(str(TribeChoices.BY_TRIBE[RoadTrip.from_id][pick])), Vector2(904, 878), 22, Color(PAPER, 0.8 * c), 5)
		_text(f, tr(TribeChoices.effect_text(RoadTrip.from_id, pick)), Vector2(904, 910), 24, Color(1.0, 0.88, 0.58, c), 5)
	_paint.draw_set_transform(Vector2.ZERO)


func _icon(r: Rect2, a: float) -> void:
	var tex: Texture2D = null
	match int(_item.slot):
		0:
			tex = FighterSprites.armor_tex(int(_item.style), "torso")
		1:
			SwordPaint.draw(_paint, int(_item.style), r.position + Vector2(r.size.x * 0.2, r.size.y * 0.8), Vector2(0.72, -0.72), r.size.x * 0.92, 2.0, Color(1, 1, 1, a))
			return
		2:
			tex = FighterSprites.helmet_tex(int(_item.style))
	if tex:
		var ts := Vector2(tex.get_width(), tex.get_height())
		var k: float = minf(r.size.x / ts.x, r.size.y / ts.y)
		_paint.draw_texture_rect(tex, Rect2(r.get_center() - ts * k * 0.5, ts * k), false, Color(1, 1, 1, a))


func _sfx(sound: String, db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, db, pitch)
