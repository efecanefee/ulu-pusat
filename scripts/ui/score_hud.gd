extends Control
## Maç üstü puan göstergesi: iki oyuncu için boyun renginde, süslü çerçeveli puan çubukları ve
## uçta boyun damgası (tamga). Çubuk her puanda bir dilim dolar; hedef puana ulaşınca tam dolar.
## match_manager kurar: hud.left = player, hud.right = enemy, hud.combat = combat.

const _Ui := preload("res://scripts/ui/ui_style.gd")
const GOLD := Color(0.86, 0.68, 0.3)
const INK := Color(0.04, 0.03, 0.02, 0.95)
const BAR_W := 520.0
const BAR_H := 18.0
const Y := 74.0
const GAP := 130.0  # ortadaki boşluğun yarısı (puan yazısı burada)

var left: Node2D
var right: Node2D
var combat: Node
var _shown := {}  # yumuşak dolma için gösterilen değer
## Oyuncunun kazandığı tamgalar (boy kimlikleri). Doluysa sol çubuğun altında yedi küçük madalyon görünür.
var tamgas: Array = []
const TAMGA_ORDER := ["gokturk", "hun", "uygur", "kipcak", "pecenek", "karluk", "selcuklu"]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	for f in [left, right]:
		if f == null or combat == null:
			continue
		var target: float = float(combat.call("get_score", f))
		_shown[f] = move_toward(float(_shown.get(f, 0.0)), target, delta * 8.0)
	queue_redraw()


func _draw() -> void:
	if combat == null:
		return
	var goal: int = maxi(int(combat.get("knockdowns_to_win")), 1)
	# Ortada skor levhası (yazısı match_manager'daki Score etiketi).
	var plate := Rect2(960.0 - 120.0, 44.0, 240.0, 70.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 10
	draw_style_box(sb, plate.grow(-4))
	_Ui.draw_leather(self, plate.grow(-4), 0.95)
	draw_style_box(_Ui.frame_box("frame_card_on", 32.0), plate)
	draw_line(plate.position + Vector2(18, plate.size.y - 12), plate.end - Vector2(18, 12), Color(GOLD, 0.35), 1.0)
	_bar(left, 960.0 - GAP, -1.0, goal)
	_bar(right, 960.0 + GAP, 1.0, goal)
	_tamga_row()


## Pusat'ın tamgaları: kazanılanlar altın ve parlak, kalanlar sönük halka.
func _tamga_row() -> void:
	if tamgas.is_empty():
		return
	var y: float = Y + BAR_H + 26.0
	var x: float = 960.0 - GAP - BAR_W + 10.0
	for id in TAMGA_ORDER:
		var c := Vector2(x, y)
		var got: bool = tamgas.has(id)
		draw_circle(c, 13.0, INK)
		if got:
			draw_circle(c, 11.0, Color(0.32, 0.22, 0.08))
			draw_arc(c, 11.0, 0.0, TAU, 24, GOLD, 2.0)
			draw_set_transform(c, 0.0, Vector2.ONE * 0.55)
			_tamga(Vector2.ZERO, id, Color(1.0, 0.9, 0.6))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_arc(c, 10.0, 0.0, TAU, 24, Color(GOLD, 0.3), 1.5)
		x += 32.0


func _bar(f: Node2D, inner_x: float, dir: float, goal: int) -> void:
	if f == null or not is_instance_valid(f):
		return
	var outer_x: float = inner_x + dir * BAR_W
	var x0: float = minf(inner_x, outer_x)
	var r := Rect2(x0, Y, BAR_W, BAR_H)
	var acc: Color = f.get("accent_color") if f.get("accent_color") is Color else Color(0.8, 0.3, 0.2)
	# Çerçeve: koyu zemin, altın kenar, uçlarda sivri süs.
	draw_rect(r.grow(4.0), Color(INK, 0.7))
	draw_style_box(_Ui.frame_box("bar_slot", 6.0, true), r.grow(3.0))
	var k: float = clampf(float(_shown.get(f, 0.0)) / float(goal), 0.0, 1.0)
	if k > 0.0:
		var fw: float = BAR_W * k
		var fr := Rect2(inner_x - fw if dir < 0.0 else inner_x, Y, fw, BAR_H)
		var top: Color = acc.lightened(0.3)
		var bot: Color = acc.darkened(0.4)
		draw_polygon(PackedVector2Array([fr.position, Vector2(fr.end.x, fr.position.y), fr.end, Vector2(fr.position.x, fr.end.y)]),
			PackedColorArray([top, top, bot, bot]))
		draw_line(fr.position + Vector2(0, 1), Vector2(fr.end.x, fr.position.y + 1), Color(1, 1, 1, 0.35), 1.5)
		# Dolu ucun parıltısı.
		var tip_x: float = inner_x + dir * fw
		draw_circle(Vector2(tip_x, Y + BAR_H * 0.5), 6.0, Color(1.0, 0.95, 0.75, 0.5))
	# Puan dilimleri.
	var step: int = 1 if goal <= 20 else 2
	for i in range(step, goal, step):
		var x: float = inner_x + dir * BAR_W * float(i) / float(goal)
		var tall: bool = i % 5 == 0
		draw_line(Vector2(x, Y + (0.0 if tall else 5.0)), Vector2(x, Y + BAR_H), Color(0, 0, 0, 0.55), 2.0 if tall else 1.0)
	# Ortadaki uçta küçük baklava, dış uçta tamga madalyonu.
	var mid := Vector2(inner_x, Y + BAR_H * 0.5)
	draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -12), mid + Vector2(dir * 9, 0), mid + Vector2(0, 12), mid + Vector2(-dir * 9, 0)]), GOLD)
	var c := Vector2(outer_x + dir * 30.0, Y + BAR_H * 0.5)
	draw_circle(c, 27.0, INK)
	draw_circle(c, 24.0, acc.darkened(0.45))
	draw_arc(c, 24.0, 0.0, TAU, 32, GOLD, 2.5)
	draw_arc(c, 19.0, 0.0, TAU, 32, Color(GOLD, 0.45), 1.0)
	_tamga(c, str(f.get("tribe_id")), Color(1.0, 0.9, 0.62))


## Boy damgaları (oyun için sadeleştirilmiş; çoğu tarihî değil, yorumdur).
func _tamga(c: Vector2, id: String, col: Color) -> void:
	var w: float = 3.0
	match id:
		"gokturk":  # dağ keçisi boynuzlu "Y"
			draw_line(c + Vector2(0, 12), c + Vector2(0, -2), col, w)
			draw_line(c + Vector2(0, -2), c + Vector2(-9, -12), col, w)
			draw_line(c + Vector2(0, -2), c + Vector2(9, -12), col, w)
			draw_line(c + Vector2(-6, 6), c + Vector2(6, 6), col, w)
		"uygur":
			draw_arc(c, 10.0, 0.0, TAU, 24, col, w)
			draw_line(c + Vector2(0, -14), c + Vector2(0, 14), col, w)
		"hun":  # yay ve ok
			draw_arc(c + Vector2(4, 0), 12.0, PI * 0.6, PI * 1.4, 16, col, w)
			draw_line(c + Vector2(-12, 0), c + Vector2(12, 0), col, w)
			draw_line(c + Vector2(12, 0), c + Vector2(6, -5), col, w)
			draw_line(c + Vector2(12, 0), c + Vector2(6, 5), col, w)
		"kipcak":  # kurt dişi
			draw_polyline(PackedVector2Array([c + Vector2(-12, -8), c + Vector2(-6, 8), c + Vector2(0, -8), c + Vector2(6, 8), c + Vector2(12, -8)]), col, w)
		"pecenek":  # şahin kanadı
			draw_line(c + Vector2(0, 12), c + Vector2(0, -12), col, w)
			draw_line(c + Vector2(0, -4), c + Vector2(-11, -11), col, w)
			draw_line(c + Vector2(0, -4), c + Vector2(11, -11), col, w)
			draw_line(c + Vector2(0, 4), c + Vector2(-8, -2), col, w)
			draw_line(c + Vector2(0, 4), c + Vector2(8, -2), col, w)
		"karluk":  # dağ
			draw_polyline(PackedVector2Array([c + Vector2(-13, 9), c + Vector2(-4, -9), c + Vector2(1, 0), c + Vector2(6, -6), c + Vector2(13, 9)]), col, w)
		"selcuklu":  # Kınık: yay üstünde iki ok
			draw_arc(c + Vector2(0, 6), 11.0, PI * 1.1, PI * 1.9, 16, col, w)
			draw_line(c + Vector2(-4, 10), c + Vector2(-4, -12), col, w)
			draw_line(c + Vector2(4, 10), c + Vector2(4, -12), col, w)
		_:  # Kara Tolun / bilinmeyen: kırık halka
			draw_arc(c, 11.0, 0.3, TAU - 0.3, 24, col, w)
			draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), col, w)
