extends Control
## Teçhizat ekranı (Aşama 7): üç yuvaya (zırh, kabza, miğfer) teçhizat kuşan.
## "Pusat" yalnızca efsanevi kılıçtır (Bilge İnal'in armağanı); ödüllerin adı "teçhizat" (Efecan, 2026-12-06).
## Seçim user://progress.cfg dosyasına yazılır; maç ve antrenman oradan okur.
## Her teçhizat bir şeyi artırır, bir şeyi aynı ölçüde azaltır; boy + teçhizat toplamı ±%25'i geçmez.
## Tuşlar: Esc geri (kavim seçimi) · Enter maça başla · T antrenmana başla

const UiStyle := preload("res://scripts/ui/ui_style.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const Equipment := preload("res://scripts/equipment/equipment.gd")
const EquipmentData := preload("res://scripts/equipment/equipment_data.gd")
const FighterStats := preload("res://scripts/equipment/fighter_stats.gd")
const FighterArt := preload("res://scripts/ui/fighter_art.gd")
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

var _tribe: Resource
var _equipped: Array = []
var _focus: EquipmentData
var _buttons: Dictionary = {}  # id -> Button
var _preview: Control
var _detail_name: Label
var _detail_desc: Label
var _detail_fx: Label
var _stats_label: RichTextLabel
var _time: float = 0.0


func _ready() -> void:
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", "bozkir")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	_tribe = Tribes.get_selected()
	_equipped = Equipment.get_equipped_items()
	_build()
	_focus = _equipped[0]
	_refresh()


func _equip(item: EquipmentData) -> void:
	if not Equipment.is_unlocked(item.id):
		return
	Equipment.equip(item)
	_equipped[int(item.slot)] = item
	_focus = item
	_sfx("beep", -12.0, 1.2)
	_refresh()


func _refresh() -> void:
	for id in _buttons:
		var b: Button = _buttons[id]
		b.button_pressed = false
		for e in _equipped:
			if e and e.id == id:
				b.button_pressed = true
	if _focus:
		_detail_name.text = "%s   (%s)" % [_focus.display_name, _focus.weight]
		_detail_desc.text = _focus.description
		var fx: PackedStringArray = []
		for e in _focus.get_effects():
			var v: int = e[1]
			var note: String = "  (kısa = iyi)" if e[2] == "charge_time" else ""
			fx.append("%s  %s%d%%%s" % [e[0], "+" if v > 0 else "", v, note])
		_detail_fx.text = "\n".join(fx) if not fx.is_empty() else "Nötr: hiçbir değeri değiştirmez."
	var s: Dictionary = FighterStats.compute(_tribe, _equipped, 0)
	var t := "[b]Toplam (boy + teçhizat)[/b]   100 = nötr, sınır 75–125\n"
	for row in STAT_ROWS:
		var v: int = s[row[0]]
		var col := "white"
		var better: bool = v > 100 if row[0] not in ["charge", "mass"] else v < 100
		if v != 100:
			col = "#8fe08f" if better else "#ff8f7a"
		var cap: String = "  (sınırda)" if v == FighterStats.MIN_PCT or v == FighterStats.MAX_PCT else ""
		t += "%s: [color=%s]%d[/color]%s\n" % [row[1], col, v, cap]
	_stats_label.text = t
	_preview.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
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


func _process(delta: float) -> void:
	_time += delta
	_preview.queue_redraw()


func _build() -> void:
	UiStyle.screen_bg(self)
	var title := _label("TEÇHİZAT", Vector2(0, 30), Vector2(1920, 80), 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _label("Boyun: %s · Her teçhizat bir şeyi artırır, bir şeyi aynı ölçüde azaltır. Puanlar (1 / 2) değişmez." % _tribe.get("display_name"),
		Vector2(0, 108), Vector2(1920, 30), 21)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(0.8, 0.8, 0.85)
	var proto := _label("Test: bütün teçhizat açık (equipment.gd PROTOTYPE_ALL_UNLOCKED)." if Equipment.PROTOTYPE_ALL_UNLOCKED \
		else "Kılıcın her zaman Pusat'tır. Teçhizat, Destan'da o boyun şampiyonunu yenince açılır.",
		Vector2(0, 140), Vector2(1920, 28), 18)
	proto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	proto.modulate = Color(1.0, 0.85, 0.4)

	_preview = Control.new()
	_preview.position = Vector2(120, 190)
	_preview.size = Vector2(360, 460)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.draw.connect(_draw_preview)
	add_child(_preview)

	for slot in 3:
		var x: float = 520.0 + slot * 440.0
		var head := _label(Equipment.SLOT_NAMES[slot], Vector2(x, 190), Vector2(400, 44), 34)
		head.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
		var y: float = 244.0
		for e in Equipment.items_for_slot(slot):
			var item: EquipmentData = e
			var b := Button.new()
			b.toggle_mode = true
			b.focus_mode = Control.FOCUS_NONE
			b.position = Vector2(x, y)
			b.size = Vector2(400, 62)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size", 21)
			var locked: bool = not Equipment.is_unlocked(item.id)
			b.text = "  %s  · %s%s" % [item.display_name, item.weight, "  (kilitli)" if locked else ""]
			b.disabled = locked
			b.pressed.connect(_equip.bind(item))
			b.mouse_entered.connect(func() -> void:
				_focus = item
				_refresh())
			add_child(b)
			_buttons[item.id] = b
			y += 72.0

	_detail_name = _label("", Vector2(520, 560), Vector2(860, 40), 28)
	_detail_desc = _label("", Vector2(520, 602), Vector2(860, 90), 19)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_fx = _label("", Vector2(520, 700), Vector2(860, 170), 21)

	_stats_label = RichTextLabel.new()
	_stats_label.bbcode_enabled = true
	_stats_label.position = Vector2(1400, 560)
	_stats_label.size = Vector2(440, 360)
	_stats_label.add_theme_font_size_override("normal_font_size", 19)
	_stats_label.add_theme_font_size_override("bold_font_size", 20)
	_stats_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stats_label)

	var back := _button("Geri  (Esc)", Vector2(360, 970))
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(_back_scene()))
	var train := _button("Antrenmana başla  (T)", Vector2(770, 970))
	train.pressed.connect(func() -> void: get_tree().change_scene_to_file(TRAINING_SCENE))
	var fight := _button("Turnuva haritası  (Enter)" if Campaign.from_map else "Maça başla  (Enter)", Vector2(1180, 970))
	fight.pressed.connect(func() -> void: get_tree().change_scene_to_file(_fight_scene()))


## Destan haritasından gelindiyse geri ve ileri haritaya döner.
func _back_scene() -> String:
	return Campaign.MAP_SCENE if Campaign.from_map else TRIBE_SCENE


func _fight_scene() -> String:
	return Campaign.MAP_SCENE if Campaign.from_map else MATCH_SCENE


func _draw_preview() -> void:
	var hg: int = int(_tribe.get("headgear"))
	var armor: int = 0
	var hilt: int = 0
	for e in _equipped:
		if e == null:
			continue
		match int(e.slot):
			0:
				armor = e.style
			1:
				hilt = e.style
			2:
				if e.style >= 0:
					hg = e.style
	var bob: float = sin(_time * 3.0) * 5.0
	FighterArt.draw_figure(_preview, Vector2(180, 290 + bob), 2.8, hg, _tribe.get("accent_color"),
		_tribe.get("body_color"), armor, hilt)


func _label(text: String, pos: Vector2, size_px: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size_px
	l.add_theme_font_size_override("font_size", font_size)
	add_child(l)
	return l


func _button(text: String, pos: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(380, 70)
	b.add_theme_font_size_override("font_size", 28)
	add_child(b)
	return b


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)
