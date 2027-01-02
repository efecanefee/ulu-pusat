extends "res://scripts/world/opening/tent_things.gd"
## İçinde yürünen oba. Kayra'nın çadırı güneyde (0, 0, 7), kapısı kuzeye (-Z) bakar; yol yele örülen yerden, kımız
## tulumlarından ve ok hedefinden geçer. Aynı yer dört hâlde kurulur: "sabah", "aksam", "yanik" (gece), "safak".

const HOME := Vector3(0, 0, 7)
const MANE := Vector3(-3.6, 0, -5.0)
const SKINS := Vector3(3.8, 0, -10.0)
const RANGE := Vector3(0, 0, -19.0)         # okçunun durduğu yer
const TARGET := Vector3(0.6, 0, -33.0)
const TARGETS := [Vector3(-3.7, 0, -31.8), TARGET, Vector3(4.8, 0, -34.4)]      # üç ok hedefi
const DRUM := Vector3(5.1, 0, -25.0)        # meydandaki davul
const KNIFE := Vector3(2.6, 0, -22.5)       # baskından sonra kırık bıçağın yeri: Umay'ın sabah beklediği yer
const INAL := Vector3(-17.0, 0, -36.0)      # İnal'in çadırı: obanın kenarında, ayakta kalır
## [yer, yarıçap, yanar mı]
const YURTS := [[HOME, 3.0, true], [Vector3(-11, 0, -3), 3.1, true], [Vector3(11.5, 0, -6), 3.2, true], [Vector3(-12, 0, -15), 3.0, true], [Vector3(12.5, 0, -18), 3.0, true],
	[Vector3(13, 0, -30), 3.1, true], [INAL, 3.3, false], [Vector3(-24, 0, -24), 2.9, false], [Vector3(24, 0, -40), 3.0, false], [Vector3(-9, 0, -48), 2.9, false]]
const BANNERS := [[Vector3(-5.5, 0, -11), "kumas_mavi"], [Vector3(6.5, 0, -15), "kumas_kirmizi"], [Vector3(-7, 0, -24), "ipek_cimen"], [Vector3(7.5, 0, -26), "kumas_krem"], [Vector3(-3, 0, -40), "ipek_lacivert"], [Vector3(5, 0, 1), "ipek_al"], [Vector3(-6, 0, 3), "ipek_yesil"],
	[Vector3(3.4, 0, -4.5), "kumas_mavi"], [Vector3(-3.2, 0, -8.5), "ipek_al"], [Vector3(4.6, 0, -21.4), "ipek_yesil"], [Vector3(-4.4, 0, -18.0), "kumas_kirmizi"]]

const Burnt := preload("res://scripts/world/opening/yanik_cadir.gd")

var home: Node3D                            # Kayra'nın çadırının dışı
var inside: Vector3 = Vector3.INF
var burnt: bool = false
var _hangs: Array[Node3D] = []
var _grass: MultiMeshInstance3D
var _grass_n: int = 0


func oba(mode: String, blades: int = 30000, south: float = 24.0) -> void:
	burnt = mode in ["yanik", "mehtap"]
	match mode:
		"sabah":
			sky(Color(0.20, 0.42, 0.78), Color(0.62, 0.74, 0.86), Color(1.0, 0.88, 0.68), Vector3(-0.7, 0.42, -0.5), Color(1.0, 0.90, 0.72), 2.6, Color(0.66, 0.72, 0.84), 0.55)
			fog(Color(0.86, 0.84, 0.78), 0.0022)
		"aksam":
			sky(Color(0.20, 0.38, 0.64), Color(0.90, 0.64, 0.46), Color(1.0, 0.70, 0.36), Vector3(0.75, 0.22, -0.55), Color(1.0, 0.74, 0.44), 2.7, Color(0.78, 0.66, 0.62), 0.5)
			fog(Color(0.95, 0.66, 0.42), 0.0030)
		"yanik":
			sky(Color(0.050, 0.020, 0.024), Color(0.24, 0.062, 0.038), Color(0.74, 0.20, 0.07), Vector3(-0.06, 0.17, -0.85), Color(1.0, 0.64, 0.44), 1.7, Color(0.56, 0.45, 0.42), 0.66)
			fog(Color(0.27, 0.105, 0.065), 0.011)
			clouds(Vector3(0.048, 0.016, 0.016), Vector3(0.50, 0.110, 0.050), Vector3(0.55, 0.09, 0.03), Vector3(2.6, 0.50, 0.16), Vector3(0.24, 0.07, 0.06))
		"mehtap":
			sky(Color(0.018, 0.030, 0.065), Color(0.07, 0.11, 0.19), Color(0.13, 0.17, 0.25), Vector3(0.64, 0.085, 0.76), Color(0.60, 0.72, 1.0), 2.2, Color(0.34, 0.42, 0.62), 0.34)
			fog(Color(0.08, 0.11, 0.17), 0.012)
			clouds(Vector3(0.020, 0.028, 0.050), Vector3(0.16, 0.20, 0.30), Vector3(0.10, 0.14, 0.22), Vector3(3.2, 3.5, 4.0), Vector3(0.14, 0.18, 0.30))
			env.sky.sky_material.set_shader_parameter("dag_boy", 0.35)
		"safak":
			sky(Color(0.16, 0.20, 0.34), Color(0.46, 0.42, 0.48), Color(0.96, 0.68, 0.34), Vector3(0.85, 0.05, -0.52), Color(1.0, 0.72, 0.46), 0.9, Color(0.50, 0.52, 0.64), 0.5)
			fog(Color(0.58, 0.50, 0.50), 0.0040)
	solid_floor()
	_land(south)
	_meadow(blades, south)
	for y in YURTS:
		if y[0] == inside:                   # içine girilen çadır ayrıca kurulur
			continue
		if burnt and y[2]:
			_ruin(y[0], y[1])
		else:
			_yurt(y[0], y[1])
			if y[0] == HOME:
				home = get_child(-1)
			get_child(-1).rotation.y = PI if y[0] == HOME else atan2(-y[0].x, -18.0 - y[0].z)
		_round_wall(y[0], y[1])
	for b in BANNERS:
		_banner(b[0], b[1])
	for i in 24:                                 # görünmez sınır
		var a: float = i * TAU / 24.0
		if not (south > 30.0 and absf(wrapf(a, -PI, PI)) < 0.3):
			solid_box(Vector3(13, 4, 1), Vector3(sin(a) * 46.0, 2, -16.0 + cos(a) * 46.0), a)


func _round_wall(at: Vector3, r: float) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r + 0.1
	s.height = 3.0
	c.shape = s
	b.add_child(c)
	b.position = at + Vector3.UP * 1.5
	add_child(b)


func _height(x: float, z: float) -> float:
	var out: float = maxf(absf(x), maxf(-z - 30.0, 0.0))        # güneydeki geliş yolu düz kalır
	return smoothstep(34.0, 120.0, out) * (2.2 * sin(x * 0.045 + 1.0) * cos(z * 0.036) + 1.4 * sin(x * 0.021 - z * 0.03) + 0.6)


func _land(south: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = 60
	var nz: int = 100
	for j in nz + 1:
		for i in nx + 1:
			var u: float = i / float(nx) * 2.0 - 1.0
			var x: float = 240.0 * u * absf(u)
			var z: float = lerpf(-300.0, south + 60.0, j / float(nz))
			var trail: float = smoothstep(2.6, 0.7, absf(x - 0.8 * sin(z * 0.13))) if z < 6.0 and z > -34.0 or z > 10.0 else 0.0
			var k: float = 0.86 + 0.14 * sin(x * 0.19 + 2.0 * sin(z * 0.11)) * sin(z * 0.16)
			st.set_color(Color(k, k, k * 0.82).lerp(Color(1.05, 0.86, 0.70), trail * 0.7) * (0.66 if burnt and z < 14.0 else 1.0))
			st.set_uv(Vector2(x, z) * 0.16)
			st.add_vertex(Vector3(x, _height(x, z), z))
	for j in nz:
		for i in nx:
			var a: int = j * (nx + 1) + i
			for q in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	_mesh(st.commit(), _soil(Color(1.55, 1.62, 1.15), 0.8), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Tekrarı görünmeyen bozkır toprağı.
func _soil(col: Color, bump: float) -> ShaderMaterial:
	var from: StandardMaterial3D = Kit.material("toprak")
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/ova_zemin.gdshader")
	m.set_shader_parameter("doku", load(Kit.TEX % "bozkir_yer"))
	m.set_shader_parameter("kabartma", load(Kit.TEX % "bozkir_yer_n"))
	m.set_shader_parameter("olcek", 0.42)
	var c: Color = from.albedo_color * col
	m.set_shader_parameter("renk", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("derin", bump)
	return m


## Çapraz üç kartlık ot öbeği; hangi öbeğin çizileceğini INSTANCE_CUSTOM.x söyler.
static func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a: float = i * PI / 3.0 + 0.2
		var side := Vector3(cos(a), 0, sin(a)) * 0.62
		var lean := Vector3(-sin(a), 0, cos(a)) * (0.10 if i % 2 == 0 else -0.10)
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(q.x, 1.0 - q.y))
			st.add_vertex(side * (q.x * 2.0 - 1.0) + lean * (q.y - 0.3) + Vector3(0, q.y * 0.62, 0))
	return st.commit()


func _meadow(count: int, south: float, trail: bool = true) -> void:
	var mesh: Mesh = _tuft_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/world/shaders/ot_obek.gdshader")
	mat.set_shader_parameter("tint", Vector3.ONE * (0.95 if burnt else 0.88))
	mat.set_shader_parameter("tex", load(Kit.TEX % "ot_obek"))
	mat.set_shader_parameter("uzak", Vector2(36.0, 64.0))
	var spots: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	while spots.size() < count:
		var p := Vector3(rng.randf_range(-44, 44) if spots.size() % 5 < 2 else rng.randf_range(-15, 15), 0, rng.randf_range(-62, south))      # yolun çevresi sık
		if trail and absf(p.x - 0.8 * sin(p.z * 0.13)) < 1.2 or burnt and p.z < 12.0 and rng.randf() < 0.8:
			continue
		if _flat(p, KNIFE + Vector3(0.3, 0, 0.3)) < 1.9 and trail:            # kırık bıçak otun içinde kaybolmasın
			continue
		var free: bool = true
		for y in YURTS if trail else []:
			free = free and _flat(p, y[0]) > y[1] + 0.3
		if not free:
			continue
		var s: float = rng.randf_range(0.30, 0.72)
		p.y = _height(p.x, p.z) - 0.03
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.25, s, s * 1.25)), p))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, spots[i])
		var k: float = rng.randf_range(0.75, 1.15) * (0.6 if burnt and spots[i].origin.z < 14.0 else 1.0)
		mm.set_instance_color(i, Color(k, k * rng.randf_range(0.93, 1.03), k * 0.95))
		var o: Vector3 = spots[i].origin
		var patch: float = sin(o.x * 0.31 + 1.7 * sin(o.z * 0.17)) + sin(o.z * 0.27 - o.x * 0.11) + rng.randf_range(-0.5, 0.5)      # türler öbek öbek
		var kind: int = 1 if patch > 1.25 else 2 if patch > 0.75 else 3 if patch < -1.35 else 0
		if kind == 0:
			mm.set_instance_transform(i, spots[i].scaled_local(Vector3(1.25, 0.80, 1.25)))
		mm.set_instance_custom_data(i, Color(kind, rng.randf(), 0, 0))
	_grass_n = count
	_grass = MultiMeshInstance3D.new()
	_grass.multimesh = mm
	_grass.material_override = mat
	_grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grass)


## Çayırdaki sarı, mor ve ak çiçekler.
func flowers(count: int = 2600) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.022
	ball.height = 0.026
	ball.radial_segments = 6
	ball.rings = 3
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ball
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var at := Vector3.ZERO
	for i in count:
		if i % 13 == 0:                              # öbek öbek açar
			at = Vector3(rng.randf_range(-16, 16), 0, rng.randf_range(-36, 5))
			while absf(at.x - 0.8 * sin(at.z * 0.13)) < 1.6:
				at.x = rng.randf_range(-16, 16)
		var p: Vector3 = at + Vector3(rng.randfn(0, 0.45), 0, rng.randfn(0, 0.45))
		p.y = rng.randf_range(0.10, 0.27)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 1.3)), p))
		mm.set_instance_color(i, [Color(1.0, 0.72, 0.06), Color(1.0, 0.80, 0.12), Color(0.52, 0.34, 0.80), Color(0.95, 0.93, 0.85)][int(i / 13.0) % 4])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func quality(level: int) -> void:
	super(level)
	_grass.multimesh.visible_instance_count = [_grass_n / 4, _grass_n * 2 / 3, _grass_n][level if Quality.advanced() else 0]
	light.look(Color(1.0, 0.86, 0.68), Color(0.72, 0.72, 0.80), Color(1.0, 0.80, 0.55), Vector3(1.4, 0.8, 1.6), level)


## Yanmış çadır: kara kafes, köz ışığı, duman.
func _ruin(at: Vector3, r: float) -> void:
	var coal: StandardMaterial3D = plain(Color(0.022, 0.018, 0.016), 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 31.0 + at.z * 7.0)
	var bones := Burnt.new()                                  # çökmüş kafes ve uyluk ağaçları
	bones.skeleton(r, rng.seed % 97, rng.randf_range(0.35, 0.7), 5)
	for f: MeshInstance3D in bones.flames:                   # küçülmüş son alevler
		f.scale = Vector3.ONE * 0.5
		f.position.y *= 0.5
	bones.position = at
	bones.rotation.y = atan2(-at.x, -18.0 - at.z)
	add_child(bones)
	var ash := CylinderMesh.new()
	ash.top_radius = r * 0.55
	ash.bottom_radius = r * 1.02
	ash.height = 0.22
	_mesh(ash, plain(Color(0.022, 0.019, 0.019), 1.0), at + Vector3.UP * 0.09)
	var ember: StandardMaterial3D = plain(Color(0.10, 0.03, 0.02), 1.0)
	ember.emission_enabled = true
	ember.emission = Color(1.0, 0.20, 0.04)
	ember.emission_energy_multiplier = 1.5
	for i in 30:                                              # küle serpilmiş ufak korlar
		var p: Vector3 = at + Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)) * r * 0.5
		var k := SphereMesh.new()
		k.radius = rng.randf_range(0.025, 0.065)
		k.height = k.radius * 1.3
		k.radial_segments = 6
		k.rings = 3
		_mesh(k, ember if i % 3 else coal, p + Vector3.UP * 0.20)
	var l := OmniLight3D.new()
	l.position = at + Vector3.UP * 0.8
	l.light_color = Color(1.0, 0.34, 0.12)
	l.light_energy = 1.6
	l.omni_range = r * 2.4
	add_child(l)
	if int(at.x) % 2 != 0 or at == HOME:
		smoke(at + Vector3.UP * 0.6, 2.6, Color(0.05, 0.035, 0.035, 0.5), 2.2, 34)


## Rüzgârda dalgalanan kumaş.
func _wind(cloth: String) -> ShaderMaterial:
	var from: StandardMaterial3D = _mat(cloth)
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/sancak.gdshader")
	m.set_shader_parameter("doku", from.albedo_texture)
	m.set_shader_parameter("renk", Vector3(from.albedo_color.r, from.albedo_color.g, from.albedo_color.b))
	m.set_shader_parameter("olcek", Vector2(from.uv1_scale.x, from.uv1_scale.y))
	return m


func _banner(at: Vector3, cloth: String) -> void:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var h: float = 4.6
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(1, 3, 1), Color(0.7, 0.62, 0.58))
	if burnt and int(at.z) % 2 == 0:                # bazı sancaklar yerde
		n.rotation = Vector3(1.45, at.x, 0)
	_rod(n, Vector3.ZERO, Vector3(0, h, 0), 0.05, 0.03, wood)
	_rod(n, Vector3(-0.45, h - 0.3, 0), Vector3(0.45, h - 0.3, 0), 0.02, 0.02, wood)
	var top := SphereMesh.new()
	top.radius = 0.055
	top.height = 0.16
	n.add_child(_mesh(top, _mat("altin"), Vector3(0, h + 0.05, 0), false))
	var hang := Node3D.new()
	hang.position = Vector3(0, h - 0.3, 0)
	n.add_child(hang)
	var q := QuadMesh.new()
	q.size = Vector2(0.86, 1.25)
	q.subdivide_width = 3
	q.subdivide_depth = 9
	q.center_offset = Vector3(0, -0.625, 0)
	var m: ShaderMaterial = _wind(cloth)
	hang.add_child(_mesh(q, m, Vector3.ZERO, false))
	for k in 3:                                  # alt kenarda sarkan şeritler
		var s := QuadMesh.new()
		s.size = Vector2(0.20, 0.75 - 0.25 * (k % 2))
		s.center_offset = Vector3(0, -s.size.y * 0.5, 0)
		s.subdivide_depth = 5
		var strip: MeshInstance3D = _mesh(s, m, Vector3(-0.31 + k * 0.31, -1.24, 0.004 * k), false)
		hang.add_child(strip)
		strip.set_instance_shader_parameter("ust", 1.24)
	_hangs.append(hang)


## Kımız tulumları: iki direk arasında asılı; baskından sonra yırtık ve yerde.
func kumis() -> void:
	var skin: StandardMaterial3D = _mat("deri", Vector3.ONE, Color(1.5, 1.25, 1.0))
	var wood: StandardMaterial3D = _mat("ahsap")
	for x in [-1.1, 1.1]:
		_rod(self, SKINS + Vector3(x, 0, 0), SKINS + Vector3(x, 1.7, 0), 0.05, 0.04, wood)
	_rod(self, SKINS + Vector3(-1.2, 1.65, 0), SKINS + Vector3(1.2, 1.65 if not burnt else 0.3, 0), 0.04, 0.04, wood)
	for i in 4:
		var s := SphereMesh.new()
		s.radius = 0.24
		s.height = 0.72
		var mi: MeshInstance3D = _mesh(s, skin, SKINS + (Vector3(-0.75 + i * 0.5, 1.22, 0) if not burnt else Vector3(-0.9 + i * 0.6, 0.07, 0.4 * sin(i * 2.0))))
		if burnt:
			mi.scale = Vector3(1.2, 0.16, 1.1)
	solid_box(Vector3(2.6, 1.8, 0.5), SKINS + Vector3.UP * 0.9)


## Ok hedefi; baskından sonra yanık. Oyuncunun okları kaldığı yerde durur.
func range_target() -> void:
	for at: Vector3 in TARGETS:
		_target(at, 0.0)
		var n: Node3D = get_child(-1)
		if burnt:
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", false, false):
				mi.material_override = plain(Color(0.03, 0.022, 0.02), 1.0)
		solid_box(Vector3(1.6, 2.2, 0.9), at + Vector3(0, 1.1, -0.4))
	for a in d.my_arrows:
		_arrow(self, a[0], a[1])


## Meydandaki davul: şenlikte ayakta, baskından sonra devrik ve derisi yırtık.
func drum() -> void:
	var n := Node3D.new()
	n.position = DRUM
	add_child(n)
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(3, 1, 1), Color(0.78, 0.34, 0.24))
	var skin: StandardMaterial3D = _mat("deri", Vector3.ONE, Color(1.9, 1.65, 1.35))
	for a: Array in [[0.40, 0.46, 0.0, 0.36, wood], [0.46, 0.40, 0.36, 0.72, wood], [0.415, 0.415, 0.715, 0.735, skin], [0.415, 0.415, -0.015, 0.005, skin], [0.425, 0.425, 0.66, 0.70, _mat("demir")], [0.425, 0.425, 0.02, 0.06, _mat("demir")]]:
		var c := CylinderMesh.new()
		c.bottom_radius = a[0]
		c.top_radius = a[1]
		c.height = a[3] - a[2]
		c.radial_segments = 28
		n.add_child(_mesh(c, a[4], Vector3(0, (a[2] + a[3]) * 0.5, 0), false))
	for i in 20:                                              # derileri geren zikzak ip
		var g: float = i * TAU / 20.0
		var h: float = g + TAU / 20.0
		_rod(n, Vector3(sin(g) * 0.43, 0.06 if i % 2 == 0 else 0.67, cos(g) * 0.43), Vector3(sin(h) * 0.43, 0.67 if i % 2 == 0 else 0.06, cos(h) * 0.43), 0.007, 0.007, _mat("keten_krem"))
	if burnt:
		n.position += Vector3(0, 0.44, 0)
		n.rotation = Vector3(1.50, -0.55, 0)
		n.add_child(_mesh(_torn(), plain(Color(0.012, 0.008, 0.008), 1.0), Vector3(0.06, 0.738, -0.05), false))
	else:
		for s: float in [-1.0, 1.0]:                          # üstünde duran tokmaklar
			_rod(n, Vector3(0.05 * s, 0.76, -0.14), Vector3(0.20 * s, 0.76, 0.20), 0.014, 0.018, _mat("ahsap"))
	solid_box(Vector3(0.9, 0.9, 0.9), DRUM + Vector3.UP * 0.45)


## Davul derisindeki yırtık: düzensiz, uzun yarıkları olan delik.
func _torn() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var rim: Array[Vector3] = []
	for i in 34:
		var r: float = rng.randf_range(0.10, 0.15) + (rng.randf_range(0.06, 0.15) if i % 5 == 0 else 0.0)
		rim.append(Vector3(sin(i * TAU / 34.0) * r, 0, cos(i * TAU / 34.0) * r * 0.8))
	for i in 34:
		for v: Vector3 in [Vector3.ZERO, rim[(i + 1) % 34], rim[i]]:
			st.add_vertex(v)
	return st.commit()


## Şenlik hazırlığı: ocaklarda kazanlar, çadırların önünde ipe asılı renkli bezler.
func feast() -> void:
	for at: Vector3 in [Vector3(-4.6, 0, -7.0), Vector3(6.4, 0, -9.6), Vector3(-6.4, 0, -20.6)]:
		var first: int = get_child_count()
		cauldron(Vector3.ZERO)
		var n := Node3D.new()                                 # obanın kazanı çadırdakinden büyük
		for c: Node in get_children().slice(first):
			_move(c, n)
		add_child(n)
		n.position = at
		n.scale = Vector3.ONE * 1.5
		var f := Campfire.new()
		f.position = at
		f.scale = Vector3.ONE * 0.75
		add_child(f)
		f.build(0.5, 3.0, -26.0)
		f.light.shadow_enabled = false
		f.light.set_meta("golge", false)
		smoke(at + Vector3.UP * 1.5, 0.45, Color(0.9, 0.9, 0.92, 0.14), 0.9, 12)
		solid_box(Vector3(1.3, 1.6, 1.3), at + Vector3.UP * 0.8)
	var cloths: Array = ["ipek_al", "kumas_mavi", "ipek_yesil", "kumas_krem", "kumas_kirmizi", "ipek_cimen"]
	for y in [1, 2, 3, 4, 5, 7]:
		var at: Vector3 = YURTS[y][0]
		var out: Vector3 = (Vector3(0, 0, -18.0) - at) * Vector3(1, 0, 1)
		out = out.normalized()
		var n := Node3D.new()
		n.position = at + out * (YURTS[y][1] + 1.1)
		n.rotation.y = atan2(out.x, out.z)
		add_child(n)
		for x: float in [-1.9, 1.9]:
			_rod(n, Vector3(x, 0, 0), Vector3(x, 2.35, 0), 0.045, 0.035, _mat("ahsap", Vector3(1, 3, 1), Color(0.7, 0.62, 0.58)))
		var was := Vector3(-1.9, 2.28, 0)
		for i in range(1, 9):                                 # hafif sarkan ip
			var x: float = -1.9 + i * 0.475
			var p := Vector3(x, 2.28 - 0.16 * (1.0 - pow(x / 1.9, 2.0)), 0)
			_rod(n, was, p, 0.010, 0.010, _mat("keten_krem"))
			if i < 8:
				var q := QuadMesh.new()
				q.size = Vector2(0.36, 0.62 + 0.16 * ((i + y) % 3))
				q.subdivide_depth = 6
				q.subdivide_width = 2
				q.center_offset = Vector3(0, -q.size.y * 0.5, 0)
				n.add_child(_mesh(q, _wind(cloths[(i + y) % cloths.size()]), p, false))
			was = p


func _move(c: Node, to: Node) -> void:
	c.get_parent().remove_child(c)
	to.add_child(c)


func live(_dt: float) -> void:
	for i in _hangs.size():
		_hangs[i].rotation = Vector3(0.10 * sin(t * 1.7 + i), 0, 0.05 * sin(t * 1.1 + i * 2.0))


## Zemin ağının üçgenleri.
func _weave(st: SurfaceTool, nx: int, nz: int) -> void:
	for j in nz:
		for i in nx:
			var a: int = j * (nx + 1) + i
			for q: int in [a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()


## Ovanın ardında kat kat yükselen tepeler; karlı dağların eteğine kadar uzanır.
func _hills(base: float = -9.9, span: float = 1.45) -> void:
	var far := FastNoiseLite.new()
	far.seed = 21
	far.frequency = 0.0021
	far.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	far.fractal_octaves = 3
	far.fractal_gain = 0.32
	far.domain_warp_enabled = true
	far.domain_warp_amplitude = 40.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = 300 if span < 2.0 else 460
	const NZ := 96
	for j in NZ + 1:
		var r: float = 250.0 + 1250.0 * pow(j / float(NZ), 1.5)
		for i in nx + 1:
			var a: float = lerpf(-span, span, i / float(nx))
			var x: float = sin(a) * r
			var z: float = -cos(a) * r
			var rise: float = smoothstep(300.0, 1350.0, r)
			var ridge: float = clampf(far.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0)
			var y: float = base + 1.5 * smoothstep(300.0, 340.0, r) + 20.0 * smoothstep(310.0, 560.0, r) * pow(ridge, 2.0) + 62.0 * rise * pow(ridge, 1.3)
			st.set_color(Color(1.0, 1.0, 0.92).lerp(Color(0.60, 0.58, 0.66), smoothstep(0.45, 0.85, ridge) * smoothstep(330.0, 600.0, r)) * _gloom(x, z))
			st.set_uv(Vector2(x, z) * 0.14)
			st.add_vertex(Vector3(x, y, z))
	_weave(st, nx, NZ)
	_mesh(st.commit(), _soil(Color(0.86, 0.88, 0.74), 0.0), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Yere düşen bulut gölgesi (1: gölge yok); sahne kendine göre değiştirir.
func _gloom(_x: float, _z: float) -> float:
	return 1.0


## Uzun tüylü kürk: at(u, v) yüzeyi üstünde iç içe kabuklar. wide, tall: yüzeyin metre ölçüsü (tüy sıklığı için).
func _fur(at: Callable, nu: int, nv: int, wide: float, tall: float, long: float, lay: float, tone: Color, parent: Node3D) -> void:
	const SHELLS := 22
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	for j in nv + 1:
		for i in nu + 1:
			var u: float = i / float(nu)
			var v: float = j / float(nv)
			var here: Vector3 = at.call(u, v)
			var du: Vector3 = at.call(u + 0.01, v) - at.call(u - 0.01, v)
			var dv: Vector3 = at.call(u, minf(1.0, v + 0.01)) - at.call(u, maxf(0.0, v - 0.01))
			var out: Vector3 = du.cross(dv).normalized()
			if out.dot(Vector3(here.x, 0.0, here.z)) < 0.0:
				out = -out
			p.append(here)
			n.append(out)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in SHELLS:
		for i in p.size():
			var u: float = (i % (nu + 1)) / float(nu)
			var v: float = float(i / (nu + 1)) / nv
			st.set_color(Color(1.0 - k / float(SHELLS), 0.85 + 0.3 * smoothstep(0.6, 1.0, v), 1.0))
			st.set_uv(Vector2(u * wide, v * tall))
			st.set_normal(n[i])
			st.add_vertex(p[i])
		for j in nv:
			for i in nu:
				var a: int = k * p.size() + j * (nu + 1) + i
				for q: int in [a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1]:
					st.add_index(q)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/world/shaders/kurk_kabuk.gdshader")
	m.set_shader_parameter("doku", load(Kit.TEX % "kurk_kabuk"))
	m.set_shader_parameter("uc", tone)
	m.set_shader_parameter("boy", long)
	m.set_shader_parameter("yat", lay)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	parent.add_child(mi)
