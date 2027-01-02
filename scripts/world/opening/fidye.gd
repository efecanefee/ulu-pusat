extends "res://scripts/world/opening/oba_set.gd"
## 8. Fidye: dağılmış çadırda direğe kazınmış söz; İnal sandığın başında, hiç konuşmaz. Kapıdan ay ışığındaki yanık oba görünür.
## Çadır kendi yerinde (INAL) kurulur; buradaki noktalar çadırın içine göredir, kapı +Z.

const Tent := preload("res://scripts/world/opening/tent_set.gd")
const POST := Vector3(0.95, 0, -0.90)
const SEAT := Vector3(-0.50, 0, 1.15)

var room: Tent
var inal: Folk
var grief: Lean
var _view: int = 0


func build() -> void:
	inside = INAL
	oba("mehtap", 12000)
	horse(INAL + Vector3(11.0, 0, 13.0), 60.0, Color(0.4, 0.4, 0.45))
	room = Tent.new()
	room.d = d
	room.door = 0.40
	room.position = INAL + Vector3.UP * 0.05
	room.rotation.y = atan2(-INAL.x, -18.0 - INAL.z)
	add_child(room)
	room.tent("gece")
	room.wreck(false)
	room.fire.position = Vector3(-1.05, -0.12, -0.55)          # sönmüş ocak: yalnız köz
	for f: MeshInstance3D in room.fire._flames:
		f.visible = false
	room.keeper_chest(Vector3(-1.55, 0, 0.95), 2.15)
	_post()
	_ruins()
	inal = room.person("inal", SEAT, 82.0, "", "otur")
	for k: String in ["yun_koyu", "keten_koyu"]:
		tint(inal, k, Color(0.36, 0.33, 0.32))
	grief = pose(inal, _in(SEAT + Vector3(0.34, 0.30, -0.26)), _in(SEAT + Vector3(0.37, 0.57, 0.05)), 0.0, 22.0)
	inal.look.target = _in(SEAT + Vector3(0.55, 0.1, 0.0))
	if inal.face:
		inal.face.mood("uzul", 0.9)
	room.solid_box(Vector3(0.7, 1.2, 0.7), SEAT + Vector3.UP * 0.6)
	walk_from(_in(Vector3(0.45, 0, 2.6)), rad_to_deg(room.rotation.y))
	sound("ruzgar", -18.0)


func _in(p: Vector3) -> Vector3:
	return room.to_global(p)


func _view_from(a: Vector3, b: Vector3, fov: float) -> void:
	shot(_in(a), _in(b), fov)


## Direk ve bıçakla kazınmış söz (Göktürk harfleri gibi dik çizgiler).
func _post() -> void:
	var r: float = 0.165
	room.solid_box(Vector3(0.36, 2.4, 0.36), POST + Vector3.UP * 1.2)
	var signs: Array = [[[0, 0, 0, 1], [0, 1, .5, .7]], [[.1, 0, .5, 1], [.5, 1, .9, 0]], [[.5, 0, .5, 1], [.5, .6, .1, .9], [.5, .6, .9, .9]], [[0, 0, 0, 1], [.7, 0, .7, 1], [0, .5, .7, .5]],
		[[0, 1, .8, .5], [.8, .5, 0, 0]], [[.4, 0, .4, 1], [.4, .3, .9, .0], [.4, 1, 0, .7]], [[0, 0, .8, 1], [0, 1, .8, 0]], [[.1, 0, .1, 1], [.1, 1, .7, .8], [.1, .55, .7, .35]]]
	var cells: Array = []                                   # her harfin çizgileri: (yay uzunluğu, yükseklik)
	for row in 8:
		for col in 2:
			var lines: Array = []
			for s: Array in signs[(row * 3 + col * 5) % signs.size()]:
				var p: Array = []
				for e in 2:
					p.append(Vector2((PI + 0.30 + (0.42 if col == 0 else -0.16) - s[e * 2] * 0.34) * r, 2.02 - row * 0.158 + s[e * 2 + 1] * 0.112))
				lines.append(p)
			cells.append(lines)
	_carved(r, cells)
	var warm := SpotLight3D.new()                          # közün direğe vuran ışığı
	room.add_child(warm)
	warm.look_at_from_position(room.to_global(Vector3(-0.35, 0.55, -2.0)), room.to_global(POST + Vector3(0, 1.35, 0)))
	warm.light_color = Color(1.0, 0.68, 0.44)
	warm.light_energy = 2.4
	warm.spot_range = 3.2
	warm.spot_angle = 34.0
	warm.shadow_enabled = false


## Oyulmuş direk: harfler yüzeye gerçekten kesilmiştir; yarığın içi taze tahta, dibi karanlık.
func _carved(r: float, cells: Array) -> void:
	var turn := PackedFloat32Array()
	for i in 41:                                            # arka yüz seyrek
		turn.append(PI + 1.10 + (TAU - 1.60) * i / 40.0)
	for i in range(1, 231):                                 # yazılı yüz sık
		turn.append(PI - 0.50 + TAU + 1.60 * i / 230.0)
	var high := PackedFloat32Array()
	for i in 8:
		high.append(0.84 * i / 8.0)
	for i in 721:
		high.append(0.84 + 1.34 * i / 720.0)
	for i in range(1, 5):
		high.append(2.18 + 0.44 * i / 4.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = turn.size()
	for y: float in high:
		var row: int = clampi(roundi((2.076 - y) / 0.158), 0, 7)
		for a: float in turn:
			var q: float = fposmod(a, TAU)
			var d2: float = 1.0
			if y > 0.85 and y < 2.17 and q > PI - 0.45 and q < PI + 1.05:
				var at := Vector2(q * r, y)
				for line: Array in cells[row * 2 + (0 if q > PI + 0.26 else 1)]:
					d2 = minf(d2, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[0], line[1])))
			var cut: float = clampf(1.0 - d2 / 0.0095, 0.0, 1.0)
			var lip: float = 0.0012 * exp(-pow((d2 - 0.0105) / 0.0022, 2.0))
			var out: float = r * lerpf(1.0, 0.92, y / 2.62) + 0.0016 * sin(q * 9.0 + 1.5 * sin(y * 3.0)) - 0.0125 * cut + lip
			st.set_color(Color(0.52, 0.60, 0.62).lerp(Color(1.75, 1.45, 1.10), smoothstep(0.02, 0.22, cut)).lerp(Color(0.07, 0.04, 0.03), smoothstep(0.38, 0.80, cut)))
			st.set_uv(Vector2(a / TAU, y * 0.19))
			st.add_vertex(POST + Vector3(sin(q) * out, y, cos(q) * out))
	for j in high.size() - 1:
		for i in n - 1:
			var k: int = j * n + i
			for v: int in [k, k + n, k + 1, k + 1, k + n, k + n + 1]:
				st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	var m: StandardMaterial3D = room._mat("ahsap", Vector3(1, 3, 1)).duplicate()
	m.vertex_color_use_as_albedo = true
	m.normal_scale = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	room.add_child(room._mesh(st.commit(), m, Vector3.ZERO, false))


## Kapının önünde tüten yıkıntılar ve yerdeki eşyalar.
func _ruins() -> void:
	for k: Array in [[Vector3(-0.9, 0.02, 2.3), 0.9], [Vector3(0.9, 0.02, 1.9), 0.4]]:
		room.pelt(k[0], Vector2(0.9, 0.6), k[1], Color(0.26, 0.24, 0.26))
	room.shield(Vector3(-0.25, 0.10, -0.95), Vector3(0.15, 1.0, -0.25).normalized(), 0.26)
	room.quiver(Vector3(-1.75, 0.25, -0.15), Vector3(0.8, 0.0, -0.6))
	smoke(INAL + Vector3(6.0, 0.3, 9.0), 1.6, Color(0.16, 0.18, 0.24, 0.35), 1.6, 26)
	for a: float in [1.0, 2.0, 4.2]:
		room.hung_rug(a, Tent.R - 0.08, 0.95, 1.70, 1.15, room._mat("hali_kirmizi", Vector3.ONE, Color(0.40, 0.36, 0.38)))


func quality(level: int) -> void:
	super(level)
	light.look(Color(0.70, 0.78, 1.0), Color(0.36, 0.42, 0.56), Color(1.0, 0.56, 0.30), Vector3(0.6, 0.3, 0.9), level)


func play() -> void:
	music("hikaye_huzunlu")
	d.hud.fade(0.0, 1.6)
	await press(_in(POST), 1.35, "Direğe yaklaş", "Yazıya bak: E")
	walker.locked = true
	_view = 1
	t = 0.0
	for i in 3:                                          # giriş, kazınmış söz, imza
		await tell(i)
	_view = 2
	t = 0.0
	await wait(0.8)
	for i in range(3, steps.size()):
		await tell(i)
	await wait(1.2)
	await fade(1.0, 1.5)


func live(dt: float) -> void:
	super(dt)
	if _view == 0:
		return
	walker.visible = false
	if _view == 1:
		_view_from(POST + Vector3(-0.42, 1.62 - minf(t, 10.0) * 0.045, -1.12), POST + Vector3(0, 1.62 - minf(t, 10.0) * 0.055, 0), 40.0)
	else:                                                # resimdeki kadraj: solda direk, ortada kapı, sağda İnal
		_view_from(Vector3(0.25 - minf(t, 14.0) * 0.012, 1.14, -2.55), Vector3(-0.12, 0.92, 1.0), 46.0)
