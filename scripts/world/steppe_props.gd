extends Node3D
## Bozkır eşyaları: yay, hasır hedef, ok, keçe çadır. Hatıra (memory_bow.gd) ve terk edilmiş oba (old_camp.gd) kullanır.

const Kit := preload("res://scripts/world/world_kit.gd")
const PeopleLight := preload("res://scripts/world/talk_light.gd")
const BRACE := 0.155                        # yay ile kirişin arası

var _string: Array[MeshInstance3D] = []
var _mats: Dictionary = {}


## Verilen yerdeki zemin yüksekliği.
func _height(_x: float, _z: float) -> float:
	return 0.0


## Türk yayı: kollar kirişe doğru kıvrılır, uçlar öne döner. Y = yukarı kol, X = hedefe doğru.
func _make_bow() -> Node3D:
	var n := Node3D.new()
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(1, 3, 1), Color(0.95, 0.55, 0.38))
	wood.roughness = 0.6
	wood.normal_enabled = false                  # tahta aralarının oyuğu ince kolda çatlak gibi durur
	var limb: Array = [[0.0, 0.0, 0.0155, 0.016], [0.0, 0.07, 0.014, 0.0165], [0.012, 0.17, 0.0085, 0.020], [0.004, 0.28, 0.0075, 0.021], [-0.045, 0.39, 0.0075, 0.019], [-0.118, 0.485, 0.0085, 0.014], [-0.157, 0.55, 0.009, 0.0105], [-0.158, 0.60, 0.008, 0.009], [-0.132, 0.655, 0.006, 0.007], [-0.128, 0.662, 0.0005, 0.0005]]
	for s in [1.0, -1.0]:
		n.add_child(_mesh(_tube(limb, s), wood, Vector3.ZERO, false))
		n.add_child(_mesh(_tube([[-0.146, 0.578, 0.0115, 0.0125], [-0.158, 0.602, 0.0110, 0.0120]], s), _mat("altin"), Vector3.ZERO, false))
		n.add_child(_mesh(_tube([[0.0, 0.066, 0.0165, 0.0185], [0.002, 0.082, 0.0155, 0.0190]], s), _mat("altin"), Vector3.ZERO, false))
	n.add_child(_mesh(_tube([[0.0, -0.066, 0.0165, 0.018], [0.0, 0.0, 0.0185, 0.0195], [0.0, 0.066, 0.0165, 0.018]], 1.0), _mat("deri"), Vector3.ZERO, false))
	for i in 2:
		var c := CylinderMesh.new()
		c.top_radius = 0.0025
		c.bottom_radius = 0.0025
		c.height = 1.0
		c.radial_segments = 5
		c.rings = 1
		var k: MeshInstance3D = _mesh(c, _mat("keten_krem"), Vector3.ZERO, false)
		n.add_child(k)
		_string.append(k)
	_pull(Vector3(-BRACE, 0, 0))
	return n


## Kirişi ortadan verilen noktaya gerer.
func _pull(mid: Vector3) -> void:
	for i in 2:
		var tip := Vector3(-0.160, 0.595 * (1.0 if i == 0 else -1.0), 0)
		var d: Vector3 = tip - mid
		var y: Vector3 = d.normalized()
		var x: Vector3 = y.cross(Vector3.BACK).normalized()
		_string[i].transform = Transform3D(Basis(x, y * d.length(), x.cross(y)), (tip + mid) * 0.5)


## Noktalardan boru: [x, y, kalınlık (x), genişlik (z)]; s = -1 aşağı kol.
func _tube(pts: Array, s: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: int = 14
	for i in pts.size():
		var a: Array = pts[maxi(0, i - 1)]
		var b: Array = pts[mini(pts.size() - 1, i + 1)]
		var t := Vector3(b[0] - a[0], (b[1] - a[1]) * s, 0).normalized()
		var side: Vector3 = t.cross(Vector3.BACK).normalized() * s
		for j in ring + 1:
			var g: float = j / float(ring) * TAU
			var o: Vector3 = side * cos(g) * pts[i][2] + Vector3.BACK * sin(g) * pts[i][3]
			st.set_normal((side * cos(g) / pts[i][2] + Vector3.BACK * sin(g) / pts[i][3]).normalized())
			st.set_uv(Vector2(0.06 + 0.12 * absf(j / float(ring) * 2.0 - 1.0), pts[i][1]))
			st.add_vertex(Vector3(pts[i][0], pts[i][1] * s, 0) + o)
	for i in pts.size() - 1:
		for j in ring:
			var a: int = i * (ring + 1) + j
			for q in ([a, a + ring + 1, a + 1, a + 1, a + ring + 1, a + ring + 2] if s < 0.0 else [a, a + 1, a + ring + 1, a + 1, a + ring + 2, a + ring + 1]):
				st.add_index(q)
	st.generate_tangents()
	return st.commit()


# --- Eşyalar ---


func _mesh(mesh: Mesh, mat: Material, at: Vector3, attach: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	if attach:
		add_child(mi)
	return mi


## Kit malzemesinin bu hatıraya özel kopyası (doku sıklığı ve renk).
func _mat(name: String, uv: Vector3 = Vector3.ONE, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key: String = "%s %s %s" % [name, uv, tint]
	if not _mats.has(key):
		var m: StandardMaterial3D = Kit.material(name).duplicate()
		m.uv1_scale *= uv
		m.albedo_color *= tint
		_mats[key] = m
	return _mats[key]


func _rod(parent: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = a.distance_to(b)
	c.radial_segments = 10
	c.rings = 1
	var y: Vector3 = (b - a).normalized()
	var x: Vector3 = y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var mi: MeshInstance3D = _mesh(c, mat, Vector3.ZERO, false)
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	parent.add_child(mi)
	return mi


## Hasır hedef: iç içe sarılmış saman halkalar, ortası kırmızı; üstünde saplı kalmış oklar.
func _target(at: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	var c := Vector3(0, 1.22, 0)
	for i in 10:
		var t := TorusMesh.new()
		var r: float = 0.035 + i * 0.066
		t.inner_radius = maxf(0.001, r - 0.045)
		t.outer_radius = r + 0.045
		t.rings = 40
		t.ring_segments = 10
		var red: bool = i < 2 or i == 5
		var mi: MeshInstance3D = _mesh(t, _mat("saz", Vector3(1.6, 1.6, 1.6), Color(1.5, 0.48, 0.34) if red else Color(1.7, 1.72, 1.75) * (0.92 + 0.12 * (i % 2))), c, false)
		mi.basis = Basis(Vector3.RIGHT, PI / 2 - 0.10) * Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3(1, 1.5, 1))
		n.add_child(mi)
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(1, 2, 1), Color(0.85, 0.78, 0.72))
	for d in [[Vector3(-0.42, 0, -0.10), Vector3(-0.34, 2.10, -0.20)], [Vector3(0.42, 0, -0.10), Vector3(0.34, 2.02, -0.20)], [Vector3(0.05, 0, -0.95), Vector3(0.0, 1.90, -0.20)], [Vector3(-0.62, 0.52, -0.12), Vector3(0.62, 0.50, -0.12)]]:
		_rod(n, d[0], d[1], 0.050, 0.042, wood)
	for d in [[0.02, 0.05, 0.10, 0.16], [-0.09, 0.02, -0.05, 0.10], [0.06, -0.08, 0.12, 0.05], [0.20, 0.24, 0.02, 0.20]]:
		_arrow(n, c + Vector3(d[0], d[1], 0.05), Vector3(d[2], d[3], 1.0).normalized())


func _arrow(parent: Node3D, hit: Vector3, back: Vector3) -> void:
	var end: Vector3 = hit + back * 0.62
	_rod(parent, hit - back * 0.05, end, 0.0055, 0.0055, _mat("ahsap", Vector3(0.1, 1, 1), Color(0.8, 0.6, 0.5)))
	var x: Vector3 = back.cross(Vector3.UP).normalized()
	for i in 3:
		var side: Vector3 = x.rotated(back, i * TAU / 3.0 + 0.5)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in [end - back * 0.17, end - back * 0.13 + side * 0.026, end - back * 0.01 + side * 0.030, end - back * 0.17, end - back * 0.01 + side * 0.030, end - back * 0.025]:
			st.add_vertex(p)
		st.generate_normals()
		var m: StandardMaterial3D = _mat("tuy_gri", Vector3.ONE, Color(1.3, 1.2, 1.1))
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		parent.add_child(_mesh(st.commit(), m, Vector3.ZERO, false))


func _yurt(at: Vector3, r: float) -> void:
	var n := Node3D.new()
	n.position = at + Vector3.UP * (_height(at.x, at.z) - 0.05)
	n.rotation.y = atan2(-at.x, -at.z) - 0.35
	add_child(n)
	var felt: StandardMaterial3D = _mat("kece", Vector3(6, 2, 1), Color(1.45, 1.32, 1.15))
	var band: StandardMaterial3D = _mat("altin_serit", Vector3(7, 1, 1), Color(0.75, 0.62, 0.55))
	band.metallic = 0.0
	for d in [[r, r, 0.0, 1.65, felt], [r * 1.05, r * 0.55, 1.60, 2.45, felt], [r * 0.55, r * 0.17, 2.45, 2.90, felt], [r * 0.17, r * 0.15, 2.88, 3.05, _mat("ahsap")], [r * 1.008, r * 1.008, 1.28, 1.56, band]]:
		var c := CylinderMesh.new()
		c.bottom_radius = d[0]
		c.top_radius = d[1]
		c.height = d[3] - d[2]
		c.radial_segments = 40
		c.rings = 1
		n.add_child(_mesh(c, d[4], Vector3(0, (d[2] + d[3]) * 0.5, 0), false))
	var rope: StandardMaterial3D = _mat("deri")
	for i in 12:
		var g: float = i * TAU / 12.0
		var o := Vector3(sin(g), 0, cos(g))
		_rod(n, o * r * 1.06 + Vector3.UP * 1.60, o * r * 0.56 + Vector3.UP * 2.46, 0.022, 0.022, rope)
	var q := BoxMesh.new()                       # keçe kapı: halı desenli
	q.size = Vector3(0.95, 1.42, 0.10)
	n.add_child(_mesh(q, _mat("hali_kirmizi", Vector3(3, 2, 1)), Vector3(0, 0.74, r), false))
	for d in [[-0.54, 0.0, -0.54, 1.55], [0.54, 0.0, 0.54, 1.55], [-0.62, 1.50, 0.62, 1.50]]:
		_rod(n, Vector3(d[0], d[1], r + 0.03), Vector3(d[2], d[3], r + 0.03), 0.055, 0.055, _mat("ahsap"))


# --- Kayra'nın sırtındaki Pusat ---

const BackSword := preload("res://scripts/world/pusat_model.gd")
const ON_BACK := "SirttakiPusat"


## Kayra'nın modeline işlenmiş kaba kılıç çıkarılır, yerine ayrıntılı Pusat kınıyla omurgaya asılır.
static func arm(f: Node3D) -> void:
	if f.has_meta("kilicsiz") or f.find_child(ON_BACK, true, false):
		return
	_take_sword(f)
	var sk: Skeleton3D = f.find_children("*", "Skeleton3D", true, false)[0]
	var hook := BoneAttachment3D.new()
	hook.name = ON_BACK
	hook.bone_name = "spine02"
	sk.add_child(hook)
	var sword := BackSword.new()
	hook.add_child(sword)
	sword.build(false, true)
	var hilt := Vector3(-0.165, 1.495, -0.150)                 # balçak sağ omuzun ardında, kının ucu sol kalçada
	var y: Vector3 = (hilt - Vector3(0.170, 0.840, -0.128)).normalized()
	var z: Vector3 = (Vector3.FORWARD - y * Vector3.FORWARD.dot(y)).normalized()
	var at := Transform3D(Basis(y.cross(z), y, z).scaled(Vector3.ONE * 0.90), hilt)
	sword.transform = sk.get_bone_global_rest(sk.find_bone("spine02")).affine_inverse() * at
	for mi: MeshInstance3D in sword.find_children("*", "MeshInstance3D", true, false):
		mi.layers |= PeopleLight.LAYER


## Hikâyede kılıcı daha almadığı yerlerde Kayra'nın sırtı boştur.
static func unarm(f: Node3D) -> void:
	f.set_meta("kilicsiz", true)
	var old: Node = f.find_child(ON_BACK, true, false)
	if old:
		old.free()
	_take_sword(f)


## Bir kez hazırlanan kılıçsız ağ, asıl ağın üstünde saklanır.
static func _take_sword(f: Node3D) -> void:
	for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		var src: Mesh = mi.mesh
		if src.has_meta("yalin") or mi.get_blend_shape_count() > 0:      # yüz: şekilleri kaybolmasın
			continue
		if not src.has_meta("kilicsiz"):
			src.set_meta("kilicsiz", _without_sword(src))
		var bare: Array = src.get_meta("kilicsiz")
		var mats: Array = []
		for s: int in bare[1]:
			mats.append(mi.get_surface_override_material(s))
		mi.mesh = bare[0]
		for s in mats.size():
			mi.set_surface_override_material(s, mats[s])


static func _without_sword(mesh: Mesh) -> Array:
	var a := Vector3(-0.273, 1.711, -0.149)
	var d: Vector3 = (Vector3(0.180, 0.973, -0.107) - a).normalized()
	var out := ArrayMesh.new()
	out.set_meta("yalin", true)
	var kept: Array = []
	for s in mesh.get_surface_count():
		var src: Material = mesh.surface_get_material(s)
		var what: String = src.resource_name.get_slice(".", 0) if src else ""
		var arr: Array = mesh.surface_get_arrays(s)
		if what in ["deri", "altin", "demir"]:
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				var far: float = 0.0
				for q in 3:
					var p: Vector3 = v[idx[i + q]] - a
					far = maxf(far, (p - d * p.dot(d)).length())
				if far > (0.08 if what == "demir" else 0.036):      # demir: balçak, öbürlerinden geniş
					keep.append_array(idx.slice(i, i + 3))
			if keep.is_empty():
				continue
			arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		kept.append(s)
	return [out, kept]
