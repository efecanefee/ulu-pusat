extends Node2D
## Savaşçının üstünde kısa konuşma balonu (maç konuşmaları). SpeechBubble.say(fighter, metin, sn).
## Gerçek zamanla söner (ağır çekimden etkilenmez).

const WIDTH := 360.0
const FONT_SIZE := 21
const PAD := 12.0

var fighter: Node2D
var text: String = ""
var _left: float = 0.0
var _total: float = 1.0
var _last_ms: int = 0
var _lines: PackedStringArray = []


static func say(f: Node2D, msg: String, secs: float = 3.2) -> void:
	if f == null or msg == "":
		return
	var b: Node2D = f.get_node_or_null("SpeechBubble")
	if b == null:
		b = (load("res://scripts/ui/speech_bubble.gd") as GDScript).new()
		b.name = "SpeechBubble"
		f.add_child(b)
	b.call("show_text", f, msg, secs)


func show_text(f: Node2D, msg: String, secs: float) -> void:
	fighter = f
	text = msg
	_left = secs
	_total = secs
	_last_ms = Time.get_ticks_msec()
	top_level = true
	z_index = 45
	_lines = _wrap(msg)
	visible = true
	queue_redraw()


func _wrap(msg: String) -> PackedStringArray:
	var font: Font = ThemeDB.fallback_font
	var out: PackedStringArray = []
	var cur: String = ""
	for w in msg.split(" "):
		var trial: String = w if cur == "" else cur + " " + w
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > WIDTH - PAD * 2.0 and cur != "":
			out.append(cur)
			cur = w
		else:
			cur = trial
	if cur != "":
		out.append(cur)
	return out


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var dt: float = (now - _last_ms) / 1000.0
	_last_ms = now
	if _left <= 0.0:
		visible = false
		return
	_left -= dt
	if fighter and is_instance_valid(fighter):
		global_position = fighter.global_position + Vector2(0, -228)  # ad etiketi ve "!" uyarısıyla arada boşluk kalsın
	queue_redraw()


func _draw() -> void:
	if _left <= 0.0 or _lines.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var a: float = clampf(minf(_left, _total - _left) * 4.0, 0.0, 1.0)
	var lh: float = FONT_SIZE + 6.0
	var h: float = lh * _lines.size() + PAD * 2.0 - 6.0
	var w: float = 0.0
	for l in _lines:
		w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
	w += PAD * 2.0
	var r := Rect2(-w * 0.5, -h, w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.97, 0.93, 0.84, 0.94 * a)
	sb.border_color = Color(0.25, 0.16, 0.08, a)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	draw_style_box(sb, r)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(0, 16)]), Color(0.97, 0.93, 0.84, 0.94 * a))
	var y: float = r.position.y + PAD + FONT_SIZE - 4.0
	for l in _lines:
		var lw: float = font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		draw_string(font, Vector2(-lw * 0.5, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0.15, 0.09, 0.04, a))
		y += lh
