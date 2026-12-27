extends Node2D
## 2.0 canlı arena: temaya göre havada süzülen parçacıklar (toz, kar, kıvılcım, yaprak, fener ışığı, kuş),
## savaşçıların zemindeki gölgesi, ön planda yavaş kayan sis ve ışık huzmeleri. Yalnızca görüntü, çarpışma yok.
## ArenaBackdrop.attach çağırır. Bütün değerler aşağıdaki tablolardan ayarlanır.

const W := 1920.0
const H := 1080.0
const FLOOR_Y := 822.0          # gölgenin düştüğü trambolin yüzeyi (savaşçının surface_y'si yoksa)
const SHADOW_W := 78.0
const SHADOW_ALPHA := 0.42

## Tema -> parçacık katmanları. Her katman: [tür, adet, renk, boyut, hız, ön planda mı].
## tür: dust (yavaş toz), snow (kar), ember (yükselen kıvılcım), leaf (savrulan yaprak), mote (süzülen ışık), streak (rüzgâr çizgisi)
const LAYERS := {
	"gokturk": [["streak", 14, Color(1, 0.95, 0.85, 0.16), 26.0, 520.0, false], ["leaf", 10, Color(0.75, 0.68, 0.35, 0.8), 5.0, 240.0, true],
		["dust", 30, Color(1, 0.92, 0.75, 0.22), 2.4, 40.0, false]],
	"pecenek": [["mote", 26, Color(0.8, 0.92, 1.0, 0.28), 2.2, 20.0, false], ["dust", 18, Color(0.85, 0.95, 1.0, 0.2), 3.0, 30.0, true]],
	"uygur": [["mote", 34, Color(1.0, 0.78, 0.4, 0.55), 2.6, 18.0, false], ["ember", 12, Color(1.0, 0.65, 0.3, 0.6), 2.0, 40.0, false]],
	"kipcak": [["leaf", 16, Color(0.72, 0.5, 0.25, 0.85), 5.0, 300.0, true], ["streak", 10, Color(1, 0.95, 0.85, 0.14), 30.0, 600.0, false],
		["dust", 26, Color(0.95, 0.85, 0.7, 0.22), 2.6, 60.0, false]],
	"hun": [["ember", 40, Color(1.0, 0.55, 0.2, 0.75), 2.2, 70.0, false], ["dust", 24, Color(0.9, 0.78, 0.6, 0.26), 3.0, 50.0, true]],
	"karluk": [["snow", 70, Color(1, 1, 1, 0.75), 2.8, 70.0, false], ["snow", 22, Color(1, 1, 1, 0.85), 4.5, 110.0, true]],
	"selcuklu": [["dust", 40, Color(1.0, 0.86, 0.6, 0.3), 2.6, 80.0, false], ["mote", 14, Color(1.0, 0.85, 0.5, 0.4), 2.0, 16.0, false]],
	"kut": [["ember", 46, Color(1.0, 0.35, 0.18, 0.8), 2.4, 90.0, false], ["dust", 30, Color(0.4, 0.3, 0.35, 0.35), 4.0, 30.0, true]],
	"oba": [["ember", 26, Color(1.0, 0.6, 0.25, 0.7), 2.0, 60.0, false], ["mote", 16, Color(1.0, 0.9, 0.6, 0.3), 2.0, 12.0, false]],
}

## Ön plan sisi rengi (a = güç) ve ışık huzmesi rengi (a = güç; 0 = huzme yok).
const FOG := {
	"gokturk": [Color(0.9, 0.88, 0.8, 0.10), Color(1.0, 0.92, 0.7, 0.05)],
	"pecenek": [Color(0.75, 0.85, 0.95, 0.18), Color(0.85, 0.95, 1.0, 0.04)],
	"uygur": [Color(0.6, 0.45, 0.3, 0.10), Color(1.0, 0.8, 0.5, 0.05)],
	"kipcak": [Color(0.85, 0.75, 0.6, 0.12), Color(1.0, 0.9, 0.7, 0.06)],
	"hun": [Color(0.55, 0.45, 0.38, 0.16), Color(1.0, 0.7, 0.4, 0.04)],
	"karluk": [Color(0.85, 0.9, 1.0, 0.16), Color(0.9, 0.95, 1.0, 0.05)],
	"selcuklu": [Color(0.9, 0.78, 0.55, 0.14), Color(1.0, 0.88, 0.6, 0.07)],
	"kut": [Color(0.25, 0.15, 0.18, 0.24), Color(0.9, 0.35, 0.25, 0.05)],
	"oba": [Color(0.4, 0.35, 0.4, 0.14), Color(1.0, 0.7, 0.4, 0.0)],
}

var theme: String = "oba"
var _t: float = 0.0
var _parts: Array = []   # [pos, vel, phase, layer_index]
var _layers: Array = []
var _front: Node2D
var _shadows: Node2D


static func attach(arena: Node, theme_id: String) -> Node2D:
	if arena == null or arena.get_node_or_null("Ambience"):
		return null
	var a: Node2D = load("res://scripts/arena/arena_ambience.gd").new()
	a.name = "Ambience"
	a.theme = theme_id
	arena.add_child(a)
	return a


func _ready() -> void:
	z_index = 2
	_layers = LAYERS.get(theme, LAYERS["oba"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme)
	for li in _layers.size():
		var L: Array = _layers[li]
		for i in int(L[1]):
			_parts.append([Vector2(rng.randf_range(160, 1760), rng.randf_range(20, FLOOR_Y)), Vector2.ZERO, rng.randf() * TAU, li])
	# Gölgeler savaşçıların hemen arkasında (savaşçı z 10), ön plan katmanı önlerinde.
	_shadows = Node2D.new()
	_shadows.name = "Shadows"
	_shadows.z_index = 9
	_shadows.z_as_relative = false
	_shadows.draw.connect(_draw_shadows)
	add_child(_shadows)
	_front = Node2D.new()
	_front.name = "Front"
	_front.z_index = 24
	_front.z_as_relative = false
	_front.draw.connect(_draw_front)
	add_child(_front)


func _process(delta: float) -> void:
	_t += delta
	for p in _parts:
		var L: Array = _layers[int(p[3])]
		p[0] = _step(p[0], p[2], str(L[0]), float(L[4]), delta)
	queue_redraw()
	_shadows.queue_redraw()
	_front.queue_redraw()


func _step(pos: Vector2, ph: float, kind: String, speed: float, dt: float) -> Vector2:
	var v := Vector2.ZERO
	match kind:
		"snow":
			v = Vector2(sin(_t * 0.7 + ph) * speed * 0.35 + speed * 0.25, speed)
		"ember":
			v = Vector2(sin(_t * 1.3 + ph * 3.0) * speed * 0.4, -speed)
		"leaf":
			v = Vector2(speed, sin(_t * 2.0 + ph) * speed * 0.35 + speed * 0.12)
		"streak":
			v = Vector2(speed, sin(ph) * 20.0)
		"mote":
			v = Vector2(sin(_t * 0.5 + ph) * speed, cos(_t * 0.4 + ph * 1.7) * speed)
		_:
			v = Vector2(speed * 0.6 + sin(_t * 0.3 + ph) * speed * 0.3, sin(_t * 0.6 + ph) * speed * 0.2)
	pos += v * dt
	# Arena içinde sarar.
	if pos.x > 1780.0:
		pos.x = 150.0
	elif pos.x < 140.0:
		pos.x = 1770.0
	if pos.y > FLOOR_Y + 10.0:
		pos.y = 20.0
	elif pos.y < 10.0:
		pos.y = FLOOR_Y
	return pos


func _draw() -> void:
	_draw_parts(false, self)


func _draw_parts(front: bool, ci: CanvasItem) -> void:
	for p in _parts:
		var L: Array = _layers[int(p[3])]
		if bool(L[5]) != front:
			continue
		var c: Color = L[2]
		var sz: float = float(L[3])
		var pos: Vector2 = p[0]
		var ph: float = p[2]
		match str(L[0]):
			"streak":
				ci.draw_line(pos, pos + Vector2(sz * (0.6 + 0.4 * sin(ph)), 0.0), c, 1.4)
			"leaf":
				var r: float = _t * 3.0 + ph
				var d := Vector2(cos(r), sin(r)) * sz
				ci.draw_colored_polygon(PackedVector2Array([pos - d, pos + Vector2(-d.y, d.x) * 0.45, pos + d, pos - Vector2(-d.y, d.x) * 0.45]), c)
			"ember", "mote":
				var tw: float = 0.6 + 0.4 * sin(_t * 4.0 + ph * 5.0)
				ci.draw_circle(pos, sz * 2.2, Color(c.r, c.g, c.b, c.a * 0.18 * tw))
				ci.draw_circle(pos, sz, Color(c.r, c.g, c.b, c.a * tw))
			_:
				ci.draw_circle(pos, sz, c)


## Savaşçı gölgesi: yükseldikçe küçülür ve soluklaşır (zıplamanın yüksekliği okunur).
func _draw_shadows() -> void:
	for f in get_tree().get_nodes_in_group("fighters"):
		var n := f as Node2D
		if n == null or not n.visible:
			continue
		var floor_y: float = FLOOR_Y
		var sy: Variant = n.get("surface_y")
		if sy is float and float(sy) > 400.0:
			floor_y = float(sy)
		var bottom: float = n.global_position.y + 40.0
		if n.has_method("get_bottom_y"):
			bottom = float(n.call("get_bottom_y"))
		var height: float = maxf(floor_y - bottom, 0.0)
		var k: float = clampf(1.0 - height / 520.0, 0.25, 1.0)
		var bs: Variant = n.get("body_scale")
		var w: float = SHADOW_W * k * (float(bs) if bs is float else 1.0)
		var a: float = SHADOW_ALPHA * k
		var c: Vector2 = _shadows.to_local(Vector2(n.global_position.x, floor_y + 4.0))
		for i in 3:  # yumuşak kenar
			var m: float = 1.0 - i * 0.28
			_shadows.draw_set_transform(c, 0.0, Vector2(1.0, 0.22))
			_shadows.draw_circle(Vector2.ZERO, w * 0.5 / m, Color(0.0, 0.0, 0.0, a * 0.4))
	_shadows.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _edge_fade(u: float) -> float:
	return clampf(minf(u, 1.0 - u) * 6.0, 0.0, 1.0)


## Ön plan: zemine yakın kayan sis şeridi, eğik ışık huzmeleri ve öndeki parçacıklar.
func _draw_front() -> void:
	var fx: Array = FOG.get(theme, FOG["oba"])
	var fog: Color = fx[0]
	if fog.a > 0.0:
		# Zemine yakın, arena içinde kalan yumuşak sis şeridi (üstü ve altı saydam), yavaşça nefes alır.
		var x0: float = 170.0
		var x1: float = 1750.0
		var top: float = FLOOR_Y - 110.0
		var mid: float = FLOOR_Y - 25.0
		var bot: float = FLOOR_Y + 30.0
		var seg: int = 16
		for i in seg:
			var xa: float = lerpf(x0, x1, float(i) / seg)
			var xb: float = lerpf(x0, x1, float(i + 1) / seg)
			var aa: float = fog.a * (0.55 + 0.45 * sin(_t * 0.35 + i * 0.7)) * _edge_fade(float(i) / seg)
			var ab: float = fog.a * (0.55 + 0.45 * sin(_t * 0.35 + (i + 1) * 0.7)) * _edge_fade(float(i + 1) / seg)
			var c0 := Color(fog.r, fog.g, fog.b, 0.0)
			var ca := Color(fog.r, fog.g, fog.b, aa)
			var cb := Color(fog.r, fog.g, fog.b, ab)
			_front.draw_polygon(PackedVector2Array([Vector2(xa, top), Vector2(xb, top), Vector2(xb, mid), Vector2(xa, mid)]),
				PackedColorArray([c0, c0, cb, ca]))
			_front.draw_polygon(PackedVector2Array([Vector2(xa, mid), Vector2(xb, mid), Vector2(xb, bot), Vector2(xa, bot)]),
				PackedColorArray([ca, cb, c0, c0]))
	var ray: Color = fx[1]
	if ray.a > 0.0:
		for i in 4:
			var x0: float = 320.0 + i * 380.0 + sin(_t * 0.15 + i * 2.0) * 60.0
			var a: float = ray.a * (0.6 + 0.4 * sin(_t * 0.3 + i * 1.7))
			var top_w: float = 70.0 + i * 15.0
			var pts := PackedVector2Array([Vector2(x0, 20), Vector2(x0 + top_w, 20), Vector2(x0 + top_w + 260.0, FLOOR_Y), Vector2(x0 + 120.0, FLOOR_Y)])
			_front.draw_polygon(pts, PackedColorArray([Color(ray.r, ray.g, ray.b, a), Color(ray.r, ray.g, ray.b, a),
				Color(ray.r, ray.g, ray.b, 0.0), Color(ray.r, ray.g, ray.b, 0.0)]))
	_draw_parts(true, _front)
