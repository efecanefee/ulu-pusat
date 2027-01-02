extends "res://scripts/world/opening/oba_set.gd"
## Hun at ordugâhı: sabah sisinde ırmak kıyısı. Kuzeyde bey konağı, ortada büyük tunç kazan, batıda çadırlar, doğuda at ağılı ve ırmağa inen sürü.
## Kuzey -Z, ırmak doğuda. Arazi hazır haritadan gelir (kaynak/hun/vadi.py): yükseklik, kaya/toprak/çakıl/ot dağılımı, yüzey yönü.

const Set := preload("res://scripts/world/hun_set.gd")
const Herd := preload("res://scripts/world/herd.gd")
const Beast := preload("res://scripts/world/beast.gd")
const Tug := preload("res://scripts/world/tug.gd")

const N := 1024
const SPAN := 640.0
const WATER := -2.0
const HALL := Vector3(0, 0, -38)
const POT := Vector3(0, 0, -4)
const PEN := Vector3(29, 0, -8)
const PEN_R := 11.5
const OCHRE := Color(0.86, 0.50, 0.17)
const GARNET := Color(0.50, 0.085, 0.06)
const BARK := Color(0.34, 0.26, 0.20)
const SOOT := Color(0.25, 0.22, 0.205)
const WARM := Color(0.66, 0.53, 0.40)
## x, z, yarıçap, keçe
const TENTS := [[13.7, -11.4, 2.7, WARM], [-12.3, -32, 2.7, SOOT], [12.2, -37, 2.8, BARK], [-16, -9, 3.5, BARK], [-27, -15, 3.2, WARM], [-25, -2, 3.7, SOOT], [-37, -8, 3.2, BARK], [-20, 9, 3.4, WARM], [-33, 7, 3.3, BARK], [-29, 20, 3.2, SOOT], [-16, 22, 3.2, BARK], [-42, 17, 3.0, WARM], [-40, -20, 3.1, SOOT],
	[17, 16, 3.3, SOOT], [28, 23, 3.1, BARK], [15, 30, 3.2, WARM], [38, 14, 3.0, BARK], [-27, -30, 3.2, BARK], [26, -32, 3.2, WARM]]
## Gölgelikler: x, z, yön (derece), kumaş
const SHADES := [[8.3, -12.4, -28, GARNET], [-9.0, -9.8, 38, OCHRE]]
## x, z, yön (derece), örtülü mü, keçe
const WAGONS := [[-7.5, 33, 24, true, BARK], [8.5, 37, -16, true, WARM], [-36, 30, 70, true, SOOT], [24, 6.5, 110, false, WARM], [-10, -17.5, 80, false, BARK], [41, 24, -60, true, BARK], [-47, 3, 10, true, WARM]]

var herd := Herd.new()
var fire: Campfire
var mist: Array[FogVolume] = []
var _h := PackedFloat32Array()
var _mix: Image
var _made: Dictionary = {}                  # aynı parçanın hazır ağları
var _trainer: Horse
var _blades: Array[MultiMeshInstance3D] = []
var _flock: Array[Beast] = []
var crowd: Array = []                       # [kişi, görevdeki adı ya da ""]: konuşulacak kişi yerleşimle birlikte taşınır (hun_visit.gd)


func build() -> void:
	_read_land()
	_morning()
	_ground()
	_river()
	_plants()
	_hall_yard()
	_tents()
	_square()
	_trade()
	_horses()
	_people()
	_air()
	quality(2)


# --- arazi ---

func _read_land() -> void:
	var b: PackedByteArray = _raw("hun_yukselti", Image.FORMAT_RGB8).get_data()
	_h.resize(N * N)
	for i in N * N:
		_h[i] = (b[i * 3] * 256 + b[i * 3 + 1]) / 65535.0 * 100.0 - 10.0
	_mix = _raw("hun_karisim", Image.FORMAT_RGBA8)


func _raw(name: String, format: Image.Format) -> Image:
	var im: Image = (load(Kit.TEX.replace("webp", "png") % name) as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	im.clear_mipmaps()
	im.convert(format)
	return im


func _height(x: float, z: float) -> float:
	if _h.is_empty():
		return 0.0
	var u: float = clampf((x / SPAN + 0.5) * (N - 1), 0.0, N - 1.001)
	var v: float = clampf((z / SPAN + 0.5) * (N - 1), 0.0, N - 1.001)
	var i: int = int(v) * N + int(u)
	var a: float = fposmod(u, 1.0)
	return lerpf(lerpf(_h[i], _h[i + 1], a), lerpf(_h[i + N], _h[i + N + 1], a), fposmod(v, 1.0))


func _on(x: float, z: float, up: float = 0.0) -> Vector3:
	return Vector3(x, _height(x, z) + up, z)


## Irmağın ortası (vadi.py ile aynı eğri).
static func stream(z: float) -> float:
	return 62.0 + 24.0 * sin(z * 0.021 + 0.5) + 9.0 * sin(z * 0.049 + 2.0) + 0.144 * absf(minf(z + 60.0, 0.0))


func _ground() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/vadi_zemin.gdshader")
	m.set_shader_parameter("karisim", ImageTexture.create_from_image(_mix))
	m.set_shader_parameter("egim", load(Kit.TEX.replace("webp", "png") % "hun_egim"))
	for p: Array in [["cim", "bozkir_yer"], ["toprak", "cigli_toprak"], ["kaya", "boz_kaya"], ["cakil", "irmak_cakili"]]:
		m.set_shader_parameter(p[0], load(Kit.TEX % p[1]))
		m.set_shader_parameter(p[0] + "_n", load(Kit.TEX % (p[1] + "_n")))
	m.set_shader_parameter("cim_renk", Vector3(1.05, 1.10, 0.95))
	_patch(-90.0, 90.0, 0.625 * 640.0 / 639.375, 0.0, m)          # yakın zemin sık, uzak seyrek
	_patch(-200.0, 200.0, 2.5, 89.0, m)
	_patch(-320.0, 320.0, 8.0, 195.0, m)
	var body := StaticBody3D.new()                                # yürünen yer
	var shape := HeightMapShape3D.new()
	shape.map_width = 181
	shape.map_depth = 181
	var hs := PackedFloat32Array()
	for j in 181:
		for i in 181:
			hs.append(_height(i - 90.0, j - 90.0))
	shape.map_data = hs
	var c := CollisionShape3D.new()
	c.shape = shape
	body.add_child(c)
	add_child(body)


func _patch(from: float, to: float, step: float, hole: float, mat: Material) -> void:
	var n: int = int((to - from) / step)
	step = (to - from) / n
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			var x: float = from + i * step
			var z: float = from + j * step
			var y: float = _height(x, z)
			if i == 0 or j == 0 or i == n or j == n:
				y -= 0.02
			elif hole > 0.0 and maxf(absf(x), absf(z)) < hole + step * 0.5:
				y -= 0.35                                            # ince parçanın altında kalan kenar
			v.append(Vector3(x, y, z))
			nn.append(Vector3.UP)
	for j in n:
		for i in n:
			var x: float = absf(from + (i + 0.5) * step)
			var z: float = absf(from + (j + 0.5) * step)
			if hole > 0.0 and maxf(x, z) < hole - step:
				continue
			var a: int = j * (n + 1) + i
			idx.append_array(PackedInt32Array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_mesh(mesh, mat, Vector3.ZERO)


func _river() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 300
	var run: float = 0.0
	for j in n + 1:
		var z: float = lerpf(-318.0, 318.0, j / float(n))
		var go := Vector2(stream(z + 0.5) - stream(z - 0.5), 1.0).normalized()
		run += 636.0 / n / go.y
		for i in 5:
			var s: float = (i / 4.0 - 0.5) * 34.0
			st.set_uv(Vector2(s, run))
			st.set_normal(Vector3.UP)
			st.set_tangent(Plane(Vector3.RIGHT, 1.0))
			st.add_vertex(Vector3(stream(z) + s * go.y, WATER, z - s * go.x))
	for j in n:
		for i in 4:
			var a: int = j * 5 + i
			for q: int in [a, a + 1, a + 5, a + 1, a + 6, a + 5]:
				st.add_index(q)
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/irmak.gdshader")
	_mesh(st.commit(), m, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- bitki örtüsü ---

func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/world/shaders/ot_obek.gdshader")
	mat.set_shader_parameter("tint", Vector3(0.95, 1.02, 0.86))
	mat.set_shader_parameter("tex", load(Kit.TEX % "ot_obek"))
	mat.set_shader_parameter("uzak", Vector2(70.0, 130.0))
	mat.set_shader_parameter("yakin", Vector2(20.0, 32.0))
	var spots: Array = []
	var kinds: Array = []
	while spots.size() < 84000:
		var far: bool = spots.size() % 7 == 0
		var x: float = rng.randf_range(-115, 115) if far else rng.randf_range(-58, 62)
		var z: float = rng.randf_range(-115, 115) if far else rng.randf_range(-62, 72)
		var d: float = _mix.get_pixel(int((x / SPAN + 0.5) * (N - 1)), int((z / SPAN + 0.5) * (N - 1))).a
		if d < rng.randf() * 0.9 or _busy(x, z):
			continue
		var bank: float = absf(x - stream(z)) - 10.0
		var patch: float = sin(x * 0.31 + 1.7 * sin(z * 0.17)) + sin(z * 0.27 - x * 0.11) + rng.randf_range(-0.5, 0.5)
		var kind: int = 1 if patch > 1.9 else 2 if patch > 1.25 else 3 if patch < -2.0 else 0
		var s: float = rng.randf_range(0.26, 0.60) * (0.72 if kind == 0 and Vector2(x, z + 4.0).length() < 40.0 else 1.0)      # ordugâhın içi otlanmış, kısa
		if bank < 7.0 and rng.randf() < 0.45:                       # kıyıda uzun sazlar
			kind = 1
			s = rng.randf_range(0.75, 1.35)
		var wide: float = s * (1.55 if kind == 0 else 1.15)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(wide, s, wide)), _on(x, z, -0.03)))
		kinds.append(kind)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _tuft_mesh()
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		var k: float = rng.randf_range(0.78, 1.18)
		if kinds[i] in [1, 2]:                                       # ak başaklar karşı ışıkta patlamasın
			k *= 0.55
		mm.set_instance_color(i, Color(k, k * rng.randf_range(0.94, 1.05), k * 0.92))
		mm.set_instance_custom_data(i, Color(kinds[i], rng.randf(), 0, 0))
	_grass_n = spots.size()
	_grass = MultiMeshInstance3D.new()
	_grass.multimesh = mm
	_grass.material_override = mat
	_grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grass)
	_lawn()
	for i in 34:                                                     # ırmak boyunda kavak öbekleri
		var z: float = [-96.0, -70.0, -46.0, 22.0, 48.0, 84.0, 120.0][i % 7] + rng.randfn(0, 6.0)
		var side: float = 1.0 if i % 3 else -1.0
		if side < 0.0 and z > -60.0 and z < 60.0:
			side = 1.0
		var x: float = stream(z) + side * rng.randf_range(15.0, 30.0)
		var t: Node3D = Kit.make("kavak")
		t.position = _on(x, z, -0.1)
		t.rotation.y = rng.randf() * TAU
		t.scale = Vector3.ONE * rng.randf_range(0.9, 1.7)
		add_child(t)
	for i in 70:                                                     # kıyıda ve yamaçta iri taşlar
		var z: float = rng.randf_range(-90, 90)
		var x: float = stream(z) + (rng.randf_range(8.5, 13.0) * (1.0 if i % 2 else -1.0) if i < 46 else rng.randf_range(-190.0, -110.0))
		var rock: Node3D = (load("res://assets/world/yol/kaya_%d.glb" % (1 + i % 3)) as PackedScene).instantiate()
		rock.position = _on(x, z, -0.12)
		rock.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, 0)
		rock.scale = Vector3.ONE * rng.randf_range(0.18, 0.6)
		for mi: MeshInstance3D in rock.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = _rock()
		add_child(rock)


## Yakın çimen: 12 metrelik karelere bölünmüş gerçek yapraklar; yalnız kameranın çevresindeki kareler çizilir.
func _lawn() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var mesh: ArrayMesh = _clump()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/world/shaders/ot_yaprak.gdshader")
	var wide := FastNoiseLite.new()
	wide.seed = 5
	wide.frequency = 0.045
	const CELL := 12.0
	for cz in 12:
		for cx in 11:
			var mid := Vector3(-60.0 + (cx + 0.5) * CELL, 0, -66.0 + (cz + 0.5) * CELL)
			mid.y = _height(mid.x, mid.z)
			var b := PackedFloat32Array()
			for i in 2500:
				var x: float = mid.x + rng.randf_range(-0.5, 0.5) * CELL
				var z: float = mid.z + rng.randf_range(-0.5, 0.5) * CELL
				var c: Color = _mix.get_pixel(int((x / SPAN + 0.5) * (N - 1)), int((z / SPAN + 0.5) * (N - 1)))
				var thick: float = clampf(1.15 - 2.1 * c.g - 2.0 * c.b - 2.0 * c.r, 0.0, 1.0)      # zeminde çimen görünen her yer
				var g: float = wide.get_noise_2d(x, z)
				if thick + g * 0.25 < rng.randf_range(0.04, 0.62) or _busy(x, z):
					continue
				var y: float = _height(x, z)
				if y < WATER + 0.10:
					continue
				var tall: float = (0.13 + 0.11 * rng.randf() + 0.26 * maxf(g, 0.0) + 0.07 * smoothstep(18.0, 34.0, Vector2(x, z + 4.0).length())) * (0.55 + 0.6 * thick)
				var w: float = rng.randf_range(0.75, 1.2)
				var a: float = rng.randf() * TAU
				b.append_array(PackedFloat32Array([cos(a) * w, 0.0, sin(a) * w, x - mid.x, 0.0, tall, 0.0, y - mid.y - 0.01, -sin(a) * w, 0.0, cos(a) * w, z - mid.z]))
				var k: float = rng.randf_range(0.80, 1.15)
				b.append_array(PackedFloat32Array([k * (1.0 - g * 0.25), k, k * 0.95, 1.0, clampf(0.42 - g * 1.1 + rng.randf_range(-0.25, 0.25), 0.0, 1.0), 0.0, 0.0, 0.0]))
			if b.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = mesh
			mm.instance_count = b.size() / 20
			mm.buffer = b
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = mat
			mi.position = mid
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 39.0
			add_child(mi)
			_blades.append(mi)


## Bir tutam çimen: 24 kıvrık yaprak, boyu 1 (örnek ölçekler). UV.x yaprağın kimliği, UV.y boydaki yer.
func _clump() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 0
	for i in 24:
		var a: float = rng.randf() * TAU
		var root := Vector3(cos(a), 0, sin(a)) * 0.27 * sqrt(rng.randf())
		var f: float = rng.randf() * TAU
		var lean := Vector3(cos(f), 0, sin(f))
		var side := Vector3(-lean.z, 0, lean.x)
		var h: float = rng.randf_range(0.55, 1.15)
		var bend: float = rng.randf_range(0.03, 0.17)
		var id: float = rng.randf()
		for k in 4:
			var v: float = k / 3.0
			var p: Vector3 = root + lean * bend * v * v + Vector3.UP * h * (v - 0.18 * v * v)
			var half: float = 0.0044 * (1.0 - v * v * 0.96)
			for s: float in [-1.0, 1.0]:
				st.set_uv(Vector2(id, v))
				st.set_normal((lean * 0.8 + Vector3.UP * 0.35 + side * s * 0.35).normalized())
				st.add_vertex(p + side * s * half)
		for k in 3:
			for q: int in [0, 1, 2, 1, 3, 2]:
				st.add_index(n + k * 2 + q)
		n += 8
	return st.commit()


func _rock() -> StandardMaterial3D:
	if not _mats.has("boz"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(Kit.TEX % "boz_kaya")
		m.normal_enabled = true
		m.normal_texture = load(Kit.TEX % "boz_kaya_n")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.6
		m.roughness = 0.9
		_mats["boz"] = m
	return _mats["boz"]


func _busy(x: float, z: float) -> bool:
	for t: Array in TENTS:
		if Vector2(x - t[0], z - t[1]).length() < t[2] + 0.25:
			return true
	for s: Array in SHADES:
		if Vector2(x - s[0], z - s[1]).length() < 2.1:
			return true
	return absf(x) < 7.0 and absf(z - HALL.z - 1.5) < 9.5


# --- yapılar ---

## Bir kez kurulan parça (ad) sonra yalnızca kopyalanır.
func _place(name: String, at: Vector3, yaw: float, make: Callable, size: Vector3 = Vector3.ONE) -> Node3D:
	if not _made.has(name):
		var s := Set.new()
		make.call(s)
		_made[name] = s.get_children().map(func(c: Node) -> Array: return [(c as MeshInstance3D).mesh, (c as MeshInstance3D).material_override, (c as MeshInstance3D).cast_shadow])
		s.free()
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	n.scale = size
	add_child(n)
	for part: Array in _made[name]:
		var mi: MeshInstance3D = _mesh(part[0], part[1], Vector3.ZERO, false)
		mi.cast_shadow = part[2]
		n.add_child(mi)
	return n


func _hall_yard() -> void:
	_place("konak", _on(HALL.x, HALL.z), 0.0, func(s: Set) -> void: s.hall())
	solid_box(Vector3(12.6, 9, 14.6), HALL + Vector3.UP * 4.5)
	var fence := Set.new()
	add_child(fence)
	var c: Array = [Vector3(-3.4, 0, -20.5), Vector3(-18, 0, -20.5), Vector3(-18, 0, -51), Vector3(18, 0, -51), Vector3(18, 0, -20.5), Vector3(3.4, 0, -20.5)]
	for i in 5:
		fence.palisade(c[i], c[i + 1], _height)
		solid_box(Vector3(c[i].distance_to(c[i + 1]), 3, 0.3), (c[i] + c[i + 1]) * 0.5 + Vector3.UP * 1.5, 0.0 if absf(c[i].x - c[i + 1].x) > 0.1 else PI * 0.5)
	for s: float in [-1.0, 1.0]:                                     # çite asılı kalkanlar
		for i in 5:
			var x: float = s * (5.1 + i * 2.35)
			fence.shield(_on(x, -20.24, 1.36), Vector3.BACK, 0.40, [GARNET, OCHRE, SOOT, WARM, GARNET][(i + int(s > 0.0)) % 5], i)
	var wood: Material = fence._wood(Color(0.66, 0.46, 0.36), 0.66)
	for s: float in [-1.0, 1.0]:                                     # avlu kapısı
		var p: Vector3 = _on(s * 3.2, -20.5)
		fence._beam([p - Vector3.UP * 0.3, p + Vector3.UP * 4.6], Vector2(0.24, 0.24), Vector3.BACK, wood, 6.0, 12)
		for y: float in [1.2, 2.4, 3.6]:
			fence._hoop_at(p + Vector3.UP * y, 0.265, fence._gilt())
		fence._horse_head(p + Vector3.UP * 4.75, s, wood, fence._gilt())
	fence._beam([_on(-4.1, -20.5, 4.25), _on(4.1, -20.5, 4.25)], Vector2(0.20, 0.17), Vector3.BACK, wood, 6.0, 12)
	fence._gold_band(_on(-3.0, -20.31, 4.25), _on(3.0, -20.31, 4.25), 0.07)
	fence._join()
	for s: float in [-1.0, 1.0]:
		_place("kule", _on(s * 14.6, -24.0), 0.0, func(q: Set) -> void: q.tower())
		_standard(_on(s * 4.9, -18.6), 6.2)
	_standard(_on(-4.2, 26.0), 5.2)
	_standard(_on(5.0, 27.0), 5.2)
	for s: float in [-1.0, 1.0]:                                     # konağın önünde iki ateş çanağı
		var at: Vector3 = _on(s * 3.1, -25.6)
		_place("canak", at, 0.0, func(q: Set) -> void: q.brazier())
		var f := Campfire.new()
		f.position = at + Vector3.UP * 1.02
		f.scale = Vector3.ONE * 0.50
		add_child(f)
		f.build(0.8, 5.0, -30.0)
		f.light.shadow_enabled = false
		f.light.set_meta("golge", false)
	for b: Array in [[-7.5, -16.5, OCHRE], [7.5, -16.5, GARNET], [-9.5, 3, GARNET], [10.0, 5.5, OCHRE], [-6.5, 19, OCHRE], [8.0, 20, GARNET]]:
		_flag(_on(b[0], b[1]), b[2])


## At kuyruklu tuğ: uzun direk, yaldız küre ve kat kat kuyruk kılı.
func _standard(at: Vector3, high: float) -> void:
	var g := Tug.new()
	g.position = at - Vector3.UP * 0.3
	g.scale = Vector3.ONE * (high / 2.75)
	add_child(g)
	g.raise(6)
	_mesh(_dot(0.13), _mat("altin"), at + Vector3.UP * (high - 0.18))


## Hun sancağı: düz boyalı keten, ortasında yaldız güneş; kuzey rüzgârında dalgalanır.
func _flag(at: Vector3, col: Color) -> void:
	_banner(at, "kumas_krem")
	var hang: Node3D = _hangs[-1]
	var cloth: ShaderMaterial = (hang.get_child(0) as MeshInstance3D).material_override.duplicate()
	cloth.set_shader_parameter("doku", load(Kit.TEX % "keten_krem"))
	cloth.set_shader_parameter("renk", Vector3(col.r, col.g, col.b) * 1.5)
	for c: MeshInstance3D in hang.get_children():
		c.material_override = cloth
	var sign := QuadMesh.new()
	sign.size = Vector2(0.62, 0.62)
	sign.subdivide_width = 3
	sign.subdivide_depth = 5
	sign.center_offset = Vector3(0, -0.58, 0)
	var gold: ShaderMaterial = cloth.duplicate()
	gold.shader = preload("res://assets/world/shaders/hun_gunesi.gdshader")
	gold.set_shader_parameter("renk", Vector3(0.95, 0.66, 0.24) if col == GARNET else Vector3(0.42, 0.05, 0.035))
	for z: float in [0.006, -0.006]:
		hang.add_child(_mesh(sign, gold, Vector3(0, 0, z), false))


func _dot(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.2
	s.radial_segments = 16
	s.rings = 8
	return s


func _tents() -> void:
	for i in TENTS.size():
		var t: Array = TENTS[i]
		var r: float = t[2]
		var tone: Color = t[3]
		var yaw: float = atan2(POT.x - t[0], POT.z - t[1]) + 0.35 * sin(i * 2.4)
		_place("cadir%s" % tone, _on(t[0], t[1], -0.05), yaw, func(s: Set) -> void: s.tent(3.0, 0 if tone == SOOT else 1 if tone == WARM else 2, tone), Vector3(r / 3.0, r / 3.0 * 1.05, r / 3.0))
		_round_wall(_on(t[0], t[1]), r)
		if i % 2 == 0:
			smoke(_on(t[0], t[1], r / 3.0 * 4.05), 1.1, Color(0.62, 0.62, 0.66, 0.16), 0.9, 22)
	for i in WAGONS.size():
		var w: Array = WAGONS[i]
		_place("araba%s%s" % [w[3], w[4]], _on(w[0], w[1]), deg_to_rad(w[2]), func(s: Set) -> void: s.wagon(w[3], w[4]))
		solid_box(Vector3(2.3, 2.6, 4.4), _on(w[0], w[1], 1.3), deg_to_rad(w[2]))


func _square() -> void:
	fire = Campfire.new()
	fire.position = _on(POT.x, POT.z, 0.02)
	fire.scale = Vector3.ONE * 1.25
	add_child(fire)
	fire.build(2.2, 9.0, -8.0)
	_place("kazan", _on(POT.x, POT.z, 0.02), 0.5, func(s: Set) -> void: s.great_cauldron(), Vector3.ONE * 1.12)
	_round_wall(_on(POT.x, POT.z), 0.75)
	for i in 7:                                                     # ateş çevresindeki oturma kütükleri ve postlar
		var a: float = i * TAU / 7.0 + 0.3
		if i == 3:
			continue
		var at: Vector3 = _on(POT.x + sin(a) * 4.3, POT.z + cos(a) * 4.3)
		var side := Vector3(cos(a), 0, -sin(a))
		_rod(self, at - side * 0.85 + Vector3.UP * 0.19, at + side * 0.85 + Vector3.UP * 0.21, 0.20, 0.18, _trunk())
		if i % 2 == 0:
			pelt(_on(POT.x + sin(a) * 3.3, POT.z + cos(a) * 3.3, 0.02), Vector2(1.0, 1.3), a, Color(0.72, 0.62, 0.50))
	for p: Array in [[-11.5, 11, 0.5, Color(0.72, 0.46, 0.28)], [-12.6, 14.0, 0.9, Color(0.46, 0.28, 0.18)], [-10.2, 16.2, 0.2, Color(0.86, 0.66, 0.46)]]:
		_place("gergi%s" % p[3], _on(p[0], p[1]), p[2], func(s: Set) -> void: s.hide_frame(p[3]))
	_place("eyer", _on(13.5, 1.5), -0.5, func(s: Set) -> void: s.saddles(4))
	_place("eyer", _on(14.0, -18.0), 1.2, func(s: Set) -> void: s.saddles(4))
	for p: Array in [[43.0, -3.0, 1.3], [41.5, -0.4, 0.9], [20.0, -19.0, 1.2]]:
		_place("ot%s" % p[2], _on(p[0], p[1]), p[0], func(s: Set) -> void: s.haycock(p[2]))
	for p: Array in [["kup", -13.0, -4.5, 0.8], ["kup", -12.2, -4.0, 0.6], ["sandik", -18.8, 4.6, 1.2], ["sepet", -17.9, 4.9, 1.3], ["odun", 3.4, 0.9, 1.2], ["odun", -21.5, -6.0, 1.3], ["sandik", 13.0, 13.2, 1.1], ["kup", 12.1, 13.6, 0.7]]:
		var n: Node3D = Kit.make("kup" if p[0] == "kup" else "yol/" + p[0])
		n.position = _on(p[1], p[2])
		n.rotation.y = p[1] * 2.0
		n.scale = Vector3.ONE * p[3]
		add_child(n)


## Meydanın işleri: gölgelikler, silahlık, et sergisi, örs, yer sofrası, koyunlar ve tavuklar.
func _trade() -> void:
	for i in SHADES.size():
		var s: Array = SHADES[i]
		var yaw: float = deg_to_rad(s[2])
		_place("golgelik%d" % i, _on(s[0], s[1]), yaw, func(q: Set) -> void: q.shade(s[3], i))
		var b := Basis(Vector3.UP, yaw)
		for p: Array in [["hali_kirmizi" if i == 0 else "hali_mavi", 0.0, 0.1, 0.0, 0.8], ["yol/sandik", -1.25, -0.7, 0.2, 1.1], ["yol/sepet", 1.2, -0.6, 0.5, 1.2], ["yol/sepet", 0.6, -0.85, 1.9, 0.9], ["kup", -0.45, -0.9, 0.0, 0.5], ["kup", 1.35, 0.35, 0.0, 0.42]]:
			_thing(p[0], Vector3(s[0], 0, s[1]) + b * Vector3(p[1], 0, p[2]), yaw + p[3], p[4])
		solid_box(Vector3(3.6, 1.0, 1.0), _on(s[0], s[1], 0.5) + b * Vector3(0, 0, -0.7), yaw)
	_place("silahlik", _on(-5.4, -13.0), 0.25, func(q: Set) -> void: q.arms_rack())
	_place("silahlik", _on(4.9, -15.0), -0.2, func(q: Set) -> void: q.arms_rack())
	_place("silahlik", _on(9.8, 8.6), -0.9, func(q: Set) -> void: q.arms_rack())
	_place("etlik", _on(-8.4, -1.2), 1.1, func(q: Set) -> void: q.meat_rack())
	_place("etlik", _on(-14.6, 16.6), 0.3, func(q: Set) -> void: q.meat_rack())
	_place("sofra", _on(5.6, -8.0), 0.35, func(q: Set) -> void: q.low_table())
	_place("ocak", _on(9.4, -4.3), -0.9, func(q: Set) -> void: q.forge())
	_thing("ors", Vector3(8.1, 0, -3.6), 0.6, 1.0)
	var f := Campfire.new()
	f.position = _on(9.4, -4.3, 0.62)
	f.scale = Vector3.ONE * 0.45
	add_child(f)
	f.build(0.6, 3.5, -30.0)
	f.light.shadow_enabled = false
	f.light.set_meta("golge", false)
	for p: Array in [["hali_kirmizi", 5.6, -8.0, 0.35, 0.95], ["yol/odun", 10.6, -3.2, 0.4, 1.0], ["kup", 7.2, -2.7, 0.0, 0.55], ["yol/sandik", -7.2, -2.9, 0.9, 1.0], ["yol/sepet", -7.0, 1.4, 0.3, 1.3], ["yol/sepet", -6.3, 1.9, 1.3, 1.0], ["kup", -2.9, 0.9, 0.0, 0.5], ["kup", 10.9, -8.9, 0.0, 0.8], ["yol/sandik", 16.2, -13.5, 0.7, 1.2], ["yol/kirik_teker", -7.8, -15.4, 0.4, 1.0], ["yol/sepet", 6.6, 13.8, 0.2, 1.2], ["yol/sandik", -3.4, 15.0, 0.5, 1.1]]:
		_thing(p[0], Vector3(p[1], 0, p[2]), p[3], p[4])
	for i in 15:
		var hen: bool = i >= 9
		var at: Vector3 = _on(-3.4 + (i % 3) * 1.5, 6.6 + (i / 3) * 1.3) if hen else _on(-17.0 + (i % 3) * 1.7, 29.5 + (i / 3) * 1.6)
		if i < 5:
			at = _on(11.5 + (i % 3) * 1.3, 7.2 + (i / 3) * 1.5)
		var a := Beast.new()
		add_child(a)
		a.ground = func(p: Vector3) -> float: return _height(p.x, p.z)
		a.build("tavuk" if hen else "koyun_kara" if i % 4 == 1 else "koyun", at, 1.6)
		_flock.append(a)


func _thing(name: String, at: Vector3, yaw: float, size: float) -> void:
	var n: Node3D = Kit.make(name)
	n.position = _on(at.x, at.z, 0.03 if name.begins_with("hali") else 0.0)
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	add_child(n)


func _trunk() -> Material:
	return _mat("ahsap", Vector3(1, 2, 1), Color(0.58, 0.46, 0.38))


# --- atlar ve insanlar ---

func _horses() -> void:
	add_child(herd)
	_place("agil", _on(PEN.x, PEN.z), 0.0, func(s: Set) -> void: s.corral(PEN_R, -PI * 0.5, func(x: float, z: float) -> float: return _height(PEN.x + x, PEN.z + z) - _height(PEN.x, PEN.z)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for p: Array in [[25.0, -14.0, 0.4, 5], [33.5, -15.0, 2.2, 1], [36.0, -9.0, 4.0, 2], [34.0, -2.5, 3.4, 3], [24.5, -1.0, 1.0, 0]]:
		herd.one(_on(p[0], p[1]), p[2], p[3], 1.0 if p[3] % 2 else 0.0, rng.randf_range(0.95, 1.05))
	herd.one(_on(11.4, 2.9), 2.6, 6, 0.0, 1.0, true)                  # eyerli, sahibini bekler
	herd.one(_on(-6.2, -15.6), 1.9, 3, 0.0, 1.03, true)
	herd.one(_on(-1.6, 17.6), 2.3, 1, 0.0, 1.0, true)                 # dönen atlılar: meydanın ağzında atlarını tutuyorlar
	herd.one(_on(1.2, 15.2), 2.9, 4, 1.0, 1.02, true)
	herd.one(_on(4.3, 18.3), 3.7, 5, 0.0, 0.98, true)
	herd.one(_on(8.6, 11.5), 1.2, 2, 1.0, 1.0)
	_trainer = Horse.new()
	add_child(_trainer)
	_trainer.build("genc", Color.WHITE, {"keten_krem": "keten_kahve", "kumas_krem": "deri_onluk"})
	Herd.strip(_trainer, 5, true)
	_trainer.speed = 3.1
	for i in 9:                                                     # kıyıda su içenler
		var z: float = -21.0 + i * 3.1 + rng.randf_range(-0.9, 0.9)
		var x: float = stream(z) - 10.6 - rng.randf_range(0.0, 0.9)
		while _height(x + 1.5, z) > WATER + 0.12 and x < stream(z):
			x += 0.25
		herd.one(_on(x, z), PI * 0.5 + rng.randf_range(-0.35, 0.35), [0, 2, 5, 1, 3, 6, 4, 7, 0][i], 0.97 if i % 4 != 2 else 0.0, rng.randf_range(0.94, 1.06))
	herd.one(_on(47.0, -24.0), 0.9, 2, 1.0, 1.0)                     # kısrak ve tayı
	herd.one(_on(48.1, -22.4), 0.5, 6, 0.0, 0.58)
	herd.one(_on(44.5, 9.0), 2.0, 5, 1.0, 1.0)
	herd.one(_on(46.0, 10.4), 2.6, 0, 0.0, 0.60)
	var spots: Array = []
	while spots.size() < 74:
		var z: float = rng.randf_range(-118, 88)
		var side: float = -1.0 if rng.randf() < 0.55 else 1.0
		var x: float = stream(z) + side * rng.randf_range(15.0, 46.0)
		if side < 0.0 and z > -56.0 and z < 46.0 or _height(x, z) < WATER + 0.25:
			continue
		if spots.any(func(s: Array) -> bool: return Vector2(s[0].x - x, s[0].z - z).length() < 2.6):
			continue
		spots.append([_on(x, z), rng.randf() * TAU, rng.randi() % COATS_N, rng.randf_range(0.92, 1.07)])
	herd.many(spots)


const COATS_N := 8


func _people() -> void:
	var earth := {"keten_krem": "keten_boz", "kumas_krem": "keten_kahve"}
	## model, x, z, yön, hareket, kıyafet, (varsa) konuşulan kişinin adı
	for p: Array in [
		["katip", -2.0, -1.4, 155, "konus", {"ipek_al": "yun_koyu", "keten_krem": "keten_boz"}], ["demirci", 7.4, -4.3, 70, "uzan", {"keten_boz": "yun_koyu"}, "demirci"], ["nine", -3.9, -2.2, 115, "otur", {"yun_kayra": "keten_koyu"}, "nine"], ["kadin", 2.3, -1.6, 225, "konus", {"ipek_gok": "keten_kizil", "ipek_al": "yun_koyu"}],
		["cocuk", 3.6, -6.1, 300, "dinle", earth], ["kiz", -4.2, -5.8, 60, "dur", {}],
		["genc", -10.6, 12.4, 220, "otur_is", earth], ["kadin", -11.3, 13.0, 200, "uzan", {"ipek_gok": "keten_boz", "ipek_al": "keten_kizil"}],
		["tuccar", -8.0, 29.5, 100, "konus", {"ipek_tuccar": "yun_koyu", "kece_mavi": "keten_koyu"}], ["tuccar", -6.5, 29.2, 275, "dinle", {"ipek_tuccar": "keten_kizil", "kece_mavi": "deri_onluk"}],
		["genc", 12.3, 3.3, 160, "uzan", {"keten_krem": "keten_kizil", "kumas_krem": "yun_koyu"}], ["cocuk", 19.9, 0.5, 130, "el_salla", earth, "cocuk"], ["genc", 18.5, -14.0, 50, "dur", {"keten_krem": "keten_koyu", "kumas_krem": "deri_onluk"}],
		["katip", 15.3, -7.7, 265, "dur", {"ipek_al": "deri_onluk", "keten_krem": "keten_kizil"}, "terbiyeci"],
		["inal", 29.0, -8.0, 40, "konus", {"yun_koyu": "deri_onluk"}], ["genc", -3.9, -19.6, 0, "dur", {"keten_krem": "keten_koyu", "kumas_krem": "keten_koyu"}, "konakci"], ["tuccar", 3.9, -19.6, 0, "dur", {"ipek_tuccar": "keten_koyu", "kece_mavi": "deri_onluk"}],
		["genc", -0.3, 19.0, 120, "konus", {"keten_krem": "deri_onluk", "kumas_krem": "keten_koyu"}], ["tuccar", 1.4, 18.4, 285, "dinle", {"ipek_tuccar": "deri_onluk", "kece_mavi": "yun_koyu"}], ["genc", 3.0, 16.6, 30, "dur", {"keten_krem": "keten_kizil", "kumas_krem": "yun_koyu"}],
		["tuccar", 7.2, -10.6, 150, "konus", {"ipek_tuccar": "yun_koyu", "kece_mavi": "deri_onluk"}, "tuccar"], ["kadin", 6.3, -11.8, 50, "dinle", {"ipek_gok": "keten_kahve", "ipek_al": "keten_kizil"}], ["nine", -8.2, -9.0, 40, "otur", {"yun_kayra": "keten_kizil"}],
		["kadin", -7.0, -7.6, 220, "konus", {"ipek_gok": "yun_koyu", "ipek_al": "keten_kahve"}], ["genc", 6.9, -7.3, 250, "otur_is", earth], ["katip", 4.5, -8.9, 60, "otur", {"ipek_al": "keten_kizil", "keten_krem": "keten_koyu"}], ["kadin", -7.2, -0.2, 250, "uzan", {"ipek_gok": "keten_kizil", "ipek_al": "yun_koyu"}],
		["cocuk", -1.9, 4.6, 160, "el_salla", {"keten_krem": "keten_kizil"}], ["kiz", -3.3, 3.2, 20, "dinle", {}], ["genc", 4.3, 1.7, 310, "tasi", {"keten_krem": "keten_kahve", "kumas_krem": "yun_koyu"}], ["genc", -4.4, -12.0, 20, "dinle", {"keten_krem": "keten_boz", "kumas_krem": "deri_onluk"}], ["tuccar", 5.9, -14.0, 320, "konus", {"ipek_tuccar": "deri_onluk", "kece_mavi": "keten_kizil"}],
		["kadin", 10.2, 6.9, 60, "dur", {"ipek_gok": "keten_boz", "ipek_al": "keten_kizil"}], ["genc", -5.4, 10.6, 30, "tasi", earth], ["nine", 2.2, 11.9, 200, "dur", {"yun_kayra": "keten_koyu"}],
		["genc", 50.5, -12.5, 80, "dur", earth], ["kadin", -14.5, -4.6, 60, "supur", {"ipek_gok": "yun_koyu", "ipek_al": "keten_kizil"}], ["genc", 20.5, 7.6, 200, "tasi", earth],
	]:
		if p[0] == "inal":                                             # Bilge İnal burada değildir: terbiyeciyi sakallı tüccar oynar
			p[0] = "tuccar"
			p[5] = {"ipek_tuccar": "keten_koyu", "kece_mavi": "deri_onluk"}
		crowd.append([person(p[0], _on(p[1], p[2]), p[3], "", p[4], p[5]), p[6] if p.size() > 6 else ""])


func live(_dt: float) -> void:
	for b in _flock:
		b.live(_dt, camera.global_position, false)
	var a: float = t * 3.1 / 8.4 + 0.6                                # at terbiyesi: ağılın içinde tırıs
	if _trainer:
		_trainer.position = _on(PEN.x + sin(a) * 8.4, PEN.z + cos(a) * 8.4)
		_trainer.rotation.y = a + PI * 0.5


# --- hava ve ışık ---

func _morning() -> void:
	sky(Color(0.19, 0.36, 0.66), Color(0.58, 0.66, 0.76), Color(1.0, 0.80, 0.56), Vector3(0.68, 0.38, 0.58), Color(1.0, 0.86, 0.67), 3.0, Color(0.60, 0.67, 0.80), 0.62)
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	var m: ShaderMaterial = env.sky.sky_material
	m.set_shader_parameter("dogal", 1.0)
	m.set_shader_parameter("pus", Vector3(0.86, 0.78, 0.70))
	clouds(Vector3(0.52, 0.52, 0.60), Vector3(1.55, 1.18, 0.86), Vector3(1.0, 0.72, 0.42), Vector3(6.0, 4.8, 3.2), Vector3(0.62, 0.66, 0.78))
	fog(Color(0.80, 0.76, 0.72), 0.0007)
	env.fog_aerial_perspective = 0.35
	env.fog_sun_scatter = 0.08
	env.tonemap_exposure = 1.04
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.08


## Irmağın ve çimenin üstünde yatan sabah sisi.
func _air() -> void:
	env.volumetric_fog_density = 0.0002
	env.volumetric_fog_albedo = Color(0.94, 0.92, 0.92)
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 190.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_ambient_inject = 0.5
	env.volumetric_fog_sky_affect = 0.0
	for i in 9:
		var z: float = -128.0 + i * 30.0
		var f := FogVolume.new()
		f.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		f.size = Vector3(46, 5.0, 46)
		f.position = Vector3(stream(z), WATER + 1.3, z)
		f.rotation.y = atan2(stream(z + 1.0) - stream(z - 1.0), 2.0)
		var m := FogMaterial.new()
		m.density = 0.010
		m.albedo = Color(0.95, 0.93, 0.92)
		m.edge_fade = 0.9
		m.height_falloff = 0.25
		f.material = m
		add_child(f)
		mist.append(f)
	sound("ruzgar", -16.0)


func quality(level: int) -> void:
	Quality.apply(level, env, sun, [], get_viewport())
	var q: int = level if Quality.advanced() else 0
	env.fog_enabled = true
	env.volumetric_fog_enabled = q >= 1
	env.ssr_enabled = q >= 1
	env.ssr_max_steps = [16, 48, 96][q]
	env.ssr_fade_out = 1.0
	env.ssao_intensity = 2.0
	for f in mist:
		f.visible = q >= 1
	sun.directional_shadow_max_distance = [60.0, 90.0, 130.0][q]
	sun.directional_shadow_split_1 = 0.08
	sun.directional_shadow_split_2 = 0.22
	sun.directional_shadow_split_3 = 0.5
	_grass.multimesh.visible_instance_count = [_grass_n / 4, _grass_n * 2 / 3, _grass_n][q]
	for m in _blades:
		m.visible = q >= 1
		m.multimesh.visible_instance_count = -1 if q >= 2 else m.multimesh.instance_count / 2
	(_grass.material_override as ShaderMaterial).set_shader_parameter("yakin", Vector2(15, 27) if q >= 1 else Vector2(-2, -1))
	light.look(Color(1.0, 0.86, 0.68), Color(0.72, 0.76, 0.90), Color(1.0, 0.84, 0.62), Vector3(1.2, 0.7, 1.4), level)
