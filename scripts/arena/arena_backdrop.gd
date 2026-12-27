extends Node2D
## Aşama 9: boylara özel arena arka planı (yalnızca görüntü, çarpışma yok).
## Tema = boy id'si (gokturk, uygur, hun, kipcak, pecenek, karluk, selcuklu), "kut" (final) ya da "oba" (antrenman).
## Kullanım: ArenaBackdrop.attach($Arena, "uygur")
## Arena 1920x1080; trambolin y≈820, duvarlar x 120-160 ve 1760-1800.

const DrumFrame := preload("res://scripts/arena/drum_frame.gd")
const ArenaAmbience := preload("res://scripts/arena/arena_ambience.gd")
const FLOOR_Y := 840.0
const W := 1920.0
const H := 1080.0

var theme: String = "oba"
var _t: float = 0.0


static func attach(arena: Node, theme_id: String) -> Node2D:
	if arena == null:
		return null
	var b: Node2D = load("res://scripts/arena/arena_backdrop.gd").new()
	b.name = "Backdrop"
	b.theme = theme_id
	var deco: Node = arena.get_node_or_null("Decorations")
	(deco if deco else arena).add_child(b)
	# Üç trambolin tek bir dev davul gibi görünsün.
	DrumFrame.attach(arena)
	# 2.0: havadaki parçacıklar, savaşçı gölgeleri, ön plan sisi ve ışık huzmeleri.
	ArenaAmbience.attach(arena, theme_id)
	# Duvar ve tavan görselleri temaya uyan koyu ahşap/taş rengine döner.
	var wall_col: Color = b.call("wall_color")
	# Boyalı resim varsa düz renkli duvar şeritleri gizlenir; sınırı arka plan koyu kenarlarla gösterir.
	if b.call("_picture_for_theme") != null:
		wall_col = Color(0, 0, 0, 0)
	for n in ["ArenaBounds/LeftWallVisual", "ArenaBounds/RightWallVisual", "ArenaBounds/CeilingVisual"]:
		var cr := arena.get_node_or_null(n) as ColorRect
		if cr:
			cr.color = wall_col
	return b


func wall_color() -> Color:
	match theme:
		"uygur", "selcuklu":
			return Color(0.42, 0.28, 0.2)
		"karluk", "kipcak", "gokturk":
			return Color(0.32, 0.31, 0.3)
		"kut":
			return Color(0.35, 0.2, 0.15)
		_:
			return Color(0.33, 0.23, 0.15)


const PARALLAX_PAD := 30.0
const PARALLAX_K := 0.06
var _parallax: Vector2 = Vector2.ZERO


func _process(delta: float) -> void:
	_t += delta
	var cam: Camera2D = get_viewport().get_camera_2d() if get_viewport() else null
	if cam:
		var off: Vector2 = (cam.get_screen_center_position() - Vector2(W, H) * 0.5) * PARALLAX_K
		_parallax = off.clamp(Vector2.ONE * -PARALLAX_PAD, Vector2.ONE * PARALLAX_PAD)
	queue_redraw()


## Boyalı arka plan: res://assets/arena/<tema>.png varsa kod çizimi yerine o gösterilir (zemin resmin alt beşte biri).
var _picture: Texture2D
var _picture_checked: bool = false


func _picture_for_theme() -> Texture2D:
	if not _picture_checked:
		_picture_checked = true
		for ext in ["png", "jpg"]:
			var path := "res://assets/arena/%s.%s" % [theme, ext]
			if ResourceLoader.exists(path):
				_picture = load(path) as Texture2D
				break
	return _picture


func _draw() -> void:
	var pic := _picture_for_theme()
	if pic:
		if material == null:
			material = _calm_material()
		# Derinlik: resim kameradan biraz geride kalır (biraz büyük çizilir, kenarlar görünmez).
		draw_texture_rect(pic, Rect2(Vector2(-PARALLAX_PAD, -PARALLAX_PAD) + _parallax, Vector2(W, H) + Vector2.ONE * PARALLAX_PAD * 2.0), false)
		_vignette()
		_arena_edges()
		return
	match theme:
		"gokturk":
			_sky([Color(0.16, 0.12, 0.25), Color(0.85, 0.5, 0.3)])
			_sun(Vector2(1400, 560), 90, Color(1.0, 0.7, 0.4, 0.8))
			_ridge(620, 90, 0.003, Color(0.28, 0.2, 0.25))
			_ridge(700, 50, 0.006, Color(0.2, 0.15, 0.17))
			for i in 5:  # yazıt taşları
				_stele(Vector2(330 + i * 300 + (i % 2) * 40, FLOOR_Y - 20), 1.0 + 0.25 * (i % 3))
			_banner(Vector2(240, FLOOR_Y - 20), Color(0.92, 0.76, 0.3), true)
			_banner(Vector2(1680, FLOOR_Y - 20), Color(0.92, 0.76, 0.3), true)
			_ground(Color(0.3, 0.26, 0.2))
		"uygur":
			_sky([Color(0.05, 0.05, 0.14), Color(0.25, 0.15, 0.3)])
			_stars()
			_city_wall(Color(0.45, 0.3, 0.22), Color(0.12, 0.08, 0.07))
			for i in 9:
				_lantern(Vector2(260 + i * 175, 330 + 40 * sin(i * 1.7)), i)
			_palm(Vector2(230, FLOOR_Y))
			_palm(Vector2(1700, FLOOR_Y))
			_ground(Color(0.48, 0.36, 0.24))
		"hun":
			_sky([Color(0.45, 0.55, 0.7), Color(0.9, 0.78, 0.55)])
			_ridge(650, 60, 0.004, Color(0.6, 0.52, 0.42))
			for i in 9:
				_tent(Vector2(220 + i * 190, 700 + (i % 2) * 14), 0.8 + 0.2 * (i % 3), Color(0.75, 0.62, 0.45))
			for i in 4:
				_horse(Vector2(330 + i * 380, 778), 0.9 + 0.1 * (i % 2), i % 2 == 0)
			_dust_haze(Color(0.9, 0.78, 0.55, 0.12))
			_ground(Color(0.55, 0.45, 0.3))
		"kipcak":
			_sky([Color(0.4, 0.45, 0.52), Color(0.72, 0.74, 0.72)])
			_ridge(560, 110, 0.0025, Color(0.42, 0.5, 0.42))
			_ridge(690, 50, 0.005, Color(0.34, 0.44, 0.32))
			for i in 4:  # taş heykeller (balbal)
				_balbal(Vector2(380 + i * 380, 790 - (i % 2) * 30), 1.0 + 0.2 * (i % 2))
			_grass(Color(0.3, 0.42, 0.28))
			_ground(Color(0.3, 0.38, 0.26))
		"pecenek":
			_sky([Color(0.5, 0.6, 0.68), Color(0.82, 0.85, 0.82)])
			_ridge(600, 70, 0.003, Color(0.5, 0.58, 0.55))
			_water()
			for i in 14:
				_reed(Vector2(180 + i * 115 + 30 * sin(i), FLOOR_Y + 30), i)
			_mist_band(700, Color(1, 1, 1, 0.14))
		"karluk":
			_sky([Color(0.35, 0.45, 0.62), Color(0.75, 0.8, 0.85)])
			_mountains()
			_fort_wall(Color(0.45, 0.43, 0.4))
			_banner(Vector2(260, 600), Color(0.82, 0.84, 0.88), false)
			_banner(Vector2(1660, 600), Color(0.82, 0.84, 0.88), false)
			_ground(Color(0.4, 0.38, 0.35))
		"selcuklu":
			_sky([Color(0.3, 0.5, 0.75), Color(0.95, 0.85, 0.65)])
			_arcade()
			_banner(Vector2(250, FLOOR_Y - 20), Color(0.2, 0.74, 0.64), true)
			_banner(Vector2(1670, FLOOR_Y - 20), Color(0.2, 0.74, 0.64), true)
			_ground(Color(0.62, 0.5, 0.36))
		"kut":
			_sky([Color(0.12, 0.06, 0.12), Color(0.8, 0.4, 0.25)])
			_sun(Vector2(960, 700), 200, Color(1.0, 0.6, 0.35, 0.35))
			_clouds_below()
			for i in 7:
				_banner(Vector2(260 + i * 233, 640 + (i % 2) * 20), Color.from_hsv(float(i) / 7.0, 0.5, 0.75), true)
			_drum_floor()
		_:
			_sky([Color(0.06, 0.07, 0.14), Color(0.2, 0.2, 0.32)])
			_stars()
			_ridge(640, 70, 0.004, Color(0.12, 0.12, 0.18))
			for i in 3:
				_tent(Vector2(400 + i * 560, 740), 1.0, Color(0.6, 0.55, 0.48))
			_ground(Color(0.16, 0.15, 0.17))
	_vignette()


# ---------------------------------------------------------------- parçalar

func _sky(cols: Array) -> void:
	var n := 24
	for i in n:
		var y := H * float(i) / n
		draw_rect(Rect2(0, y, W, H / n + 1), Color(cols[0]).lerp(cols[1], pow(float(i) / (n - 1), 0.8)))


func _stars() -> void:
	for i in 70:
		var p := Vector2(fmod(i * 397.0, W), fmod(i * 173.0, 520.0))
		draw_circle(p, 1.4 + (i % 3) * 0.5, Color(1, 1, 1, 0.3 + 0.3 * sin(_t * 1.3 + i)))


func _sun(p: Vector2, r: float, c: Color) -> void:
	for k in 4:
		draw_circle(p, r * (1.0 + k * 0.5), Color(c.r, c.g, c.b, c.a * 0.25 / (k + 1)))
	draw_circle(p, r, c)


func _ridge(y: float, amp: float, freq: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for x in range(0, int(W) + 41, 40):
		pts.append(Vector2(x, y - amp * (0.5 + 0.5 * sin(x * freq + y))) - Vector2(0, amp * 0.3 * sin(x * freq * 3.1)))
	pts.append(Vector2(W, H))
	pts.append(Vector2(0, H))
	draw_colored_polygon(pts, col)


func _ground(col: Color) -> void:
	draw_rect(Rect2(0, FLOOR_Y, W, H - FLOOR_Y), col)
	draw_rect(Rect2(0, FLOOR_Y, W, 6), col.lightened(0.15))
	for i in 40:
		var x := fmod(i * 223.0, W)
		draw_line(Vector2(x, FLOOR_Y + 20 + (i % 5) * 40), Vector2(x + 30, FLOOR_Y + 20 + (i % 5) * 40), col.darkened(0.2), 2.0)


## Boyalı resmi biraz soluk ve koyu gösterir: savaşçılar arka plandan ayrışsın.
## Boyalı arka plan sakinleştirilir (savaşçılar öne çıksın) ve 2.0'da canlandırılır:
## yavaş kayan bulut gölgeleri, üst kısımda rüzgâr/sıcak titreşimi, temaya göre titreyen sıcak ışık havuzu.
const CALM_SHADER := """
shader_type canvas_item;
uniform float saturation = 0.62;
uniform float brightness = 0.66;
uniform float cloud_amount = 0.12;
uniform vec2 wind = vec2(0.015, 0.0);
uniform float shimmer = 0.0012;
uniform vec4 light_color = vec4(1.0, 0.75, 0.45, 0.0);
uniform vec2 light_pos = vec2(0.5, 0.35);
uniform float light_radius = 0.4;
uniform float flicker = 0.0;
varying vec2 wp;
varying vec4 vcol;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	wp = VERTEX / vec2(1920.0, 1080.0);
	vcol = COLOR;
}
void fragment() {
	vec2 uv = UV;
	float top = 1.0 - smoothstep(0.2, 0.62, wp.y);
	uv.x += sin(wp.y * 46.0 + TIME * 1.4) * shimmer * top;
	vec4 c = texture(TEXTURE, uv) * vcol;
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(vec3(g), c.rgb, saturation) * brightness;
	vec2 q = wp * vec2(2.6, 1.6) + TIME * wind;
	float n = noise(q) * 0.65 + noise(q * 2.3 + 7.0) * 0.35;
	c.rgb *= 1.0 - cloud_amount * smoothstep(0.42, 0.78, n);
	float d = distance(wp * vec2(1.78, 1.0), light_pos * vec2(1.78, 1.0));
	float fl = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 7.3) * noise(vec2(TIME * 3.0, 1.0)));
	c.rgb += light_color.rgb * light_color.a * fl * (1.0 - smoothstep(0.0, light_radius, d)) * (0.6 + 0.4 * c.rgb);
	COLOR = c;
}
"""

## Temaya göre canlılık: [rüzgâr (bulut kayması), bulut gölgesi, titreşim, ışık rengi (a = güç), ışık yeri, yarıçap, titreme].
const THEME_FX := {
	"gokturk": [Vector2(0.03, 0.0), 0.16, 0.0018, Color(1.0, 0.85, 0.6, 0.10), Vector2(0.75, 0.2), 0.5, 0.0],
	"pecenek": [Vector2(0.02, 0.004), 0.12, 0.0014, Color(0.7, 0.85, 1.0, 0.08), Vector2(0.5, 0.25), 0.5, 0.0],
	"uygur": [Vector2(0.01, 0.0), 0.06, 0.0008, Color(1.0, 0.7, 0.35, 0.18), Vector2(0.5, 0.45), 0.42, 0.35],
	"kipcak": [Vector2(0.035, 0.0), 0.18, 0.002, Color(1.0, 0.8, 0.55, 0.08), Vector2(0.25, 0.25), 0.5, 0.0],
	"hun": [Vector2(0.02, 0.0), 0.12, 0.0025, Color(1.0, 0.55, 0.25, 0.16), Vector2(0.5, 0.62), 0.45, 0.4],
	"karluk": [Vector2(0.025, 0.006), 0.14, 0.0006, Color(0.75, 0.85, 1.0, 0.08), Vector2(0.5, 0.2), 0.5, 0.0],
	"selcuklu": [Vector2(0.012, 0.0), 0.08, 0.0024, Color(1.0, 0.78, 0.45, 0.14), Vector2(0.5, 0.3), 0.5, 0.15],
	"kut": [Vector2(0.018, -0.004), 0.2, 0.0016, Color(0.9, 0.3, 0.2, 0.16), Vector2(0.5, 0.55), 0.5, 0.5],
	"oba": [Vector2(0.01, 0.0), 0.08, 0.0006, Color(1.0, 0.6, 0.3, 0.16), Vector2(0.5, 0.7), 0.4, 0.45],
}


func _calm_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = CALM_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	var fx: Array = THEME_FX.get(theme, THEME_FX["oba"])
	m.set_shader_parameter("wind", fx[0])
	m.set_shader_parameter("cloud_amount", fx[1])
	m.set_shader_parameter("shimmer", fx[2])
	m.set_shader_parameter("light_color", fx[3])
	m.set_shader_parameter("light_pos", fx[4])
	m.set_shader_parameter("light_radius", fx[5])
	m.set_shader_parameter("flicker", fx[6])
	return m


## Arena sınırları: duvarların dışı koyu, iç kenarda ince sıcak çizgi.
func _arena_edges() -> void:
	var dark := Color(0.02, 0.015, 0.01, 0.75)
	draw_rect(Rect2(0, 0, 160, H), dark)
	draw_rect(Rect2(1760, 0, 160, H), dark)
	draw_rect(Rect2(160, 0, 1600, 20), dark)
	for k in 6:  # içe doğru yumuşak geçiş
		var a: float = 0.32 * (1.0 - k / 6.0)
		draw_rect(Rect2(160 + k * 8, 20, 8, H - 20), Color(0.02, 0.015, 0.01, a))
		draw_rect(Rect2(1752 - k * 8, 20, 8, H - 20), Color(0.02, 0.015, 0.01, a))
	var line := Color(0.95, 0.78, 0.45, 0.4)
	draw_line(Vector2(160, 20), Vector2(160, H), line, 2.0)
	draw_line(Vector2(1760, 20), Vector2(1760, H), line, 2.0)
	draw_line(Vector2(160, 20), Vector2(1760, 20), line, 2.0)


func _vignette() -> void:
	for k in 8:
		var a := 0.22 * pow(1.0 - k / 8.0, 2.0)
		draw_rect(Rect2(k * 22.0 + 11.0, k * 22.0 + 11.0, W - k * 44.0 - 22.0, H - k * 44.0 - 22.0),
			Color(0, 0, 0.02, a), false, 22.0)


func _stele(base: Vector2, s: float) -> void:
	var w := 46.0 * s
	var h := 150.0 * s
	var c := Color(0.45, 0.42, 0.4)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.5, 0), base + Vector2(-w * 0.5, -h),
		base + Vector2(0, -h - 22 * s), base + Vector2(w * 0.5, -h), base + Vector2(w * 0.5, 0)]), c)
	draw_rect(Rect2(base.x + w * 0.15, base.y - h, w * 0.35, h), c.darkened(0.2))
	for r in 6:  # runik yazı izleri
		draw_line(base + Vector2(-w * 0.3, -h + 20 * s + r * 20 * s), base + Vector2(-w * 0.3 + 8 * s, -h + 30 * s + r * 20 * s),
			c.darkened(0.45), 2.0)
		draw_line(base + Vector2(-w * 0.05, -h + 18 * s + r * 20 * s), base + Vector2(-w * 0.05, -h + 32 * s + r * 20 * s),
			c.darkened(0.45), 2.0)


func _banner(base: Vector2, col: Color, wolf: bool) -> void:
	draw_line(base, base + Vector2(0, -330), Color(0.3, 0.2, 0.12), 6.0)
	draw_circle(base + Vector2(0, -336), 8, Color(0.9, 0.78, 0.4))
	var wave := sin(_t * 2.0 + base.x) * 10.0
	var pts := PackedVector2Array()
	for i in 7:
		var k := float(i) / 6.0
		pts.append(base + Vector2(4 + k * 120, -320 + sin(_t * 3.0 + k * 4.0) * 8 * k))
	for i in range(6, -1, -1):
		var k := float(i) / 6.0
		pts.append(base + Vector2(4 + k * 110, -240 + sin(_t * 3.0 + k * 4.0) * 8 * k + wave * k * 0.3))
	draw_colored_polygon(pts, col)
	if wolf:  # sancakta basit kurt başı
		var c := base + Vector2(50, -280)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-16, 10), c + Vector2(-10, -14), c + Vector2(-4, -4),
			c + Vector2(6, -14), c + Vector2(20, 4), c + Vector2(4, 14)]), col.darkened(0.5))
	for i in 5:  # tuğ kılları
		draw_line(base + Vector2(0, -326), base + Vector2(-14 + i * 7, -270 + wave * 0.4), Color(0.15, 0.1, 0.08), 2.0)


func _city_wall(col: Color, dark: Color) -> void:
	draw_rect(Rect2(0, 470, W, FLOOR_Y - 470), col)
	for i in 24:  # mazgallar
		draw_rect(Rect2(i * 82, 440, 50, 34), col)
	for i in 6:  # kemerli kapılar
		var cx := 260 + i * 280.0
		draw_rect(Rect2(cx - 50, 600, 100, FLOOR_Y - 600), dark)
		draw_circle(Vector2(cx, 600), 50, dark)
	draw_rect(Rect2(0, 470, W, 10), col.lightened(0.15))


func _lantern(p: Vector2, i: int) -> void:
	var fl := 0.8 + 0.2 * sin(_t * 6.0 + i * 2.1)
	draw_line(p + Vector2(0, -60), p + Vector2(0, -16), Color(0.2, 0.15, 0.1), 2.0)
	draw_circle(p, 60 * fl, Color(1.0, 0.6, 0.25, 0.1))
	draw_rect(Rect2(p.x - 12, p.y - 16, 24, 32), Color(1.0, 0.65, 0.3) * fl)
	draw_rect(Rect2(p.x - 12, p.y - 16, 24, 32), Color(0.35, 0.15, 0.08), false, 2.0)


func _palm(base: Vector2) -> void:
	draw_line(base, base + Vector2(20, -300), Color(0.3, 0.2, 0.12), 14.0)
	var top := base + Vector2(20, -300)
	for i in 7:
		var a := -PI * 0.95 + i * PI * 0.3 + sin(_t + i) * 0.04
		draw_line(top, top + Vector2(cos(a), sin(a) * 0.5 + 0.3) * 120, Color(0.15, 0.3, 0.18), 8.0)


func _tent(base: Vector2, s: float, col: Color) -> void:
	var w := 120 * s
	var h := 60 * s
	draw_rect(Rect2(base.x - w * 0.5, base.y - h, w, h), col)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.58, -h), base + Vector2(0, -h - 50 * s),
		base + Vector2(w * 0.58, -h)]), col.darkened(0.15))
	draw_rect(Rect2(base.x - 12 * s, base.y - 36 * s, 24 * s, 36 * s), col.darkened(0.55))
	draw_line(base + Vector2(-w * 0.5, -h * 0.55), base + Vector2(w * 0.5, -h * 0.55), Color(0.6, 0.2, 0.15, 0.7), 4 * s)


func _horse(p: Vector2, s: float, face_right: bool) -> void:
	var f := 1.0 if face_right else -1.0
	var c := Color(0.32, 0.22, 0.16)
	var b := sin(_t * 1.5 + p.x) * 2.0
	draw_rect(Rect2(p.x - 50 * s, p.y - 70 * s + b, 100 * s, 36 * s), c)
	draw_colored_polygon(PackedVector2Array([p + Vector2(f * 40 * s, -66 * s + b), p + Vector2(f * 78 * s, -104 * s + b),
		p + Vector2(f * 92 * s, -96 * s + b), p + Vector2(f * 58 * s, -50 * s + b)]), c)
	for x in [-42, -28, 30, 44]:
		draw_line(p + Vector2(x * s, -36 * s + b), p + Vector2(x * s, 0), c.darkened(0.2), 7 * s)
	draw_line(p + Vector2(-f * 50 * s, -66 * s + b), p + Vector2(-f * 70 * s, -30 * s + b), Color(0.15, 0.1, 0.06), 6 * s)


func _dust_haze(c: Color) -> void:
	for i in 6:
		var x := fmod(i * 360.0 + _t * 25.0, W + 400) - 200
		draw_circle(Vector2(x, 760 + (i % 3) * 20), 200, c)


func _balbal(base: Vector2, s: float) -> void:
	var c := Color(0.55, 0.53, 0.5)
	draw_rect(Rect2(base.x - 26 * s, base.y - 120 * s, 52 * s, 120 * s), c)
	draw_circle(base + Vector2(0, -140 * s), 28 * s, c)
	draw_line(base + Vector2(-12 * s, -146 * s), base + Vector2(-4 * s, -144 * s), c.darkened(0.5), 2.5)
	draw_line(base + Vector2(4 * s, -144 * s), base + Vector2(12 * s, -146 * s), c.darkened(0.5), 2.5)
	draw_line(base + Vector2(-10 * s, -126 * s), base + Vector2(10 * s, -126 * s), c.darkened(0.5), 2.0)
	draw_line(base + Vector2(-20 * s, -80 * s), base + Vector2(12 * s, -70 * s), c.darkened(0.35), 4.0)  # kadeh tutan kol


func _grass(col: Color) -> void:
	for i in 90:
		var x := fmod(i * 97.0, W)
		var sway := sin(_t * 1.5 + i) * 4.0
		draw_line(Vector2(x, FLOOR_Y), Vector2(x + sway, FLOOR_Y - 16 - (i % 4) * 6), col.lightened(0.1), 2.0)


func _water() -> void:
	draw_rect(Rect2(0, 760, W, H - 760), Color(0.35, 0.5, 0.6))
	for i in 18:
		var x := fmod(i * 233.0 + _t * 40.0, W + 200) - 100
		var y := 790.0 + (i % 6) * 45.0
		draw_line(Vector2(x, y), Vector2(x + 90, y), Color(0.8, 0.9, 0.95, 0.5), 2.0)


func _reed(base: Vector2, i: int) -> void:
	var sway := sin(_t * 1.2 + i) * 6.0
	for k in 3:
		draw_line(base + Vector2(k * 6, 0), base + Vector2(k * 6 + sway, -70 - k * 14), Color(0.35, 0.42, 0.25), 3.0)
	draw_rect(Rect2(base.x + 6 + sway - 3, base.y - 98, 6, 18), Color(0.4, 0.28, 0.18))


func _mist_band(y: float, c: Color) -> void:
	for i in 7:
		var x := fmod(i * 330.0 + _t * 18.0, W + 400) - 200
		draw_circle(Vector2(x, y + (i % 3) * 18), 180, c)


func _mountains() -> void:
	var peaks := [[200, 260], [520, 180], [860, 230], [1200, 150], [1560, 240], [1850, 200]]
	for pk in peaks:
		var x: float = pk[0]
		var y: float = pk[1]
		draw_colored_polygon(PackedVector2Array([Vector2(x - 330, 720), Vector2(x, y), Vector2(x + 330, 720)]), Color(0.42, 0.46, 0.55))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 70, y + 70), Vector2(x, y), Vector2(x + 70, y + 70),
			Vector2(x + 25, y + 55), Vector2(x - 20, y + 75)]), Color(0.92, 0.94, 0.97))


func _fort_wall(col: Color) -> void:
	draw_rect(Rect2(0, 560, W, FLOOR_Y - 560), col)
	for r in 9:
		for k in 16:
			var off := 60.0 if r % 2 == 1 else 0.0
			draw_rect(Rect2(k * 120 + off, 560 + r * 32, 120, 32), col.darkened(0.25), false, 2.0)
	for i in 24:
		draw_rect(Rect2(i * 82, 530, 50, 32), col)
	for x in [180.0, 1740.0]:  # kuleler
		draw_rect(Rect2(x - 80, 420, 160, FLOOR_Y - 420), col.darkened(0.1))
		for i in 3:
			draw_rect(Rect2(x - 80 + i * 60, 392, 40, 30), col.darkened(0.1))


func _arcade() -> void:
	var brick := Color(0.72, 0.55, 0.38)
	draw_rect(Rect2(0, 380, W, FLOOR_Y - 380), brick)
	for i in 7:  # sivri kemerler ve firuze çini kuşağı
		var cx := 180 + i * 260.0
		var top := 520.0
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 90, FLOOR_Y), Vector2(cx - 90, top + 60), Vector2(cx - 50, top + 10),
			Vector2(cx, top - 20), Vector2(cx + 50, top + 10), Vector2(cx + 90, top + 60), Vector2(cx + 90, FLOOR_Y)]),
			Color(0.2, 0.14, 0.12))
		draw_polyline(PackedVector2Array([Vector2(cx - 100, FLOOR_Y), Vector2(cx - 100, top + 60), Vector2(cx - 55, top + 4),
			Vector2(cx, top - 32), Vector2(cx + 55, top + 4), Vector2(cx + 100, top + 60), Vector2(cx + 100, FLOOR_Y)]),
			Color(0.2, 0.62, 0.58), 8.0)
	draw_rect(Rect2(0, 400, W, 34), Color(0.2, 0.6, 0.56))
	for i in 48:
		var x := i * 40.0 + 20.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 10, 417), Vector2(x, 405), Vector2(x + 10, 417), Vector2(x, 429)]),
			Color(0.95, 0.85, 0.5))


func _clouds_below() -> void:
	for i in 12:
		var x := fmod(i * 210.0 + _t * 14.0, W + 300) - 150
		var y := 760.0 + (i % 3) * 40.0
		for k in 3:
			draw_circle(Vector2(x + k * 70, y - (k % 2) * 24), 90, Color(0.98, 0.85, 0.82, 0.55))


func _drum_floor() -> void:
	# Dev kam davulunun kenarı: trambolinin altında deri ve ahşap halka.
	draw_rect(Rect2(140, FLOOR_Y, W - 280, 120), Color(0.4, 0.24, 0.16))
	draw_rect(Rect2(140, FLOOR_Y, W - 280, 12), Color(0.85, 0.72, 0.5))
	for i in 16:
		var x := 180 + i * 105.0
		draw_line(Vector2(x, FLOOR_Y + 12), Vector2(x + 50, FLOOR_Y + 120), Color(0.75, 0.6, 0.35, 0.7), 3.0)
		draw_circle(Vector2(x, FLOOR_Y + 70), 5, Color(0.9, 0.75, 0.35))
