extends "res://scripts/world/steppe_props.gd"
## Canlı haritada boyların yerleri: her boyun uzaktan tanınan bir görünüşü vardır.
##   Peçenek ırmak kıyısı ve sal-davul · Uygur surlu kerpiç şehir · Kıpçak kurgan ve balballar · Hun büyük atlı ordugâh ·
##   Karluk dağ geçidinde taş kale · Göktürk yazıt taşları ve ak otağ · Selçuklu tuğla ribat · Kut dev kam davulu, kara duman.
## Yola yakın olan yerler ayrıntılı, ötekiler sade kurulur. steppe_map.gd kurar ve _height / yol bilgisini ondan alır.

const Horse := preload("res://scripts/world/horse_body.gd")
const Campfire := preload("res://scripts/world/campfire.gd")
const RoadTrip := preload("res://scripts/progression/road_trip.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const TamgaArt := preload("res://scripts/ui/tamga_art.gd")
const SCALE := 0.72
const DETAIL := 24.0               # yol bu kadar yakınından geçerse yer ayrıntılı kurulur
const COATS := [Color(0.62, 0.42, 0.30), Color(0.34, 0.29, 0.27), Color(0.86, 0.78, 0.68), Color(0.50, 0.34, 0.24), Color(0.74, 0.66, 0.58)]

var map: Node3D
var lamps: Array[OmniLight3D] = []
var _snow: float = 0.0
var _tools: Dictionary = {}         # malzeme -> SurfaceTool: bir yerin bütün taşları tek ağda toplanır
var _in: Transform3D                # taşların konduğu yer


func build(m: Node3D, snow: float) -> void:
	map = m
	_snow = snow
	for id: String in RoadTrip._data()["yerler"]:
		var c: Vector2 = RoadTrip.place(id)
		var at := Vector3(c.x, 0, c.y)
		var close: bool = id in [RoadTrip.from_id, RoadTrip.to_id] or _off_road(at) < DETAIL
		var root := Node3D.new()
		root.position = map._on(c.x, c.y)
		var inn: Vector3 = _facing(id, at)
		root.rotation.y = atan2(inn.x, inn.z)        # +Z gelen yola bakar
		root.scale = Vector3.ONE * SCALE
		add_child(root)
		match id:
			"uygur": _town(root, close)
			"kut": _drum(root)
			"karluk": _castle(root, close)
			"selcuklu": _ribat(root, close)
			_: _camp(id, root, close)
		_flush(root)


func _height(x: float, z: float) -> float:
	return map._height(x, z)


func _off_road(p: Vector3) -> float:
	return map._off_road(p)


func _facing(id: String, at: Vector3) -> Vector3:
	if id == RoadTrip.to_id:
		return -map.road_dir(map._to_s + 4.0, 3.0)
	if id == RoadTrip.from_id:
		return map.road_dir(4.0, 3.0)
	var q: Vector3 = map.road_at(map._curve.get_closest_offset(at)) - at
	q.y = 0.0
	return q.normalized() if q.length() > 0.5 else Vector3.BACK


# ------------------------------------------------------------------ yapı taşları

## Doku dünyaya yaslanır (üç yönden): her boydaki taş aynı sıklıkta görünür.
func _stone(name: String, often: float, tint: Color) -> StandardMaterial3D:
	var key: String = "tas %s %s %s" % [name, often, tint]
	if not _mats.has(key):
		var m: StandardMaterial3D = Kit.material(name).duplicate()
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * often
		m.albedo_color = tint
		_mats[key] = m
	return _mats[key]


## Kızıl kaya dokusu kuzeyin boz taşına döner.
func _grey(n: Node3D) -> Node3D:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _mat("kaya", Vector3.ONE, Color(0.84, 1.22, 1.62))
	return n


func _plain(c: Color, rough: float = 0.9) -> StandardMaterial3D:
	var key: String = "duz %s %s" % [c, rough]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]


func _put(mesh: Mesh, mat: Material, x: Transform3D) -> void:
	if not _tools.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[mat] = st
	_tools[mat].append_from(mesh, 0, _in * x)


func _flush(root: Node3D) -> void:
	for mat: Material in _tools:
		var mi := MeshInstance3D.new()
		mi.mesh = _tools[mat].commit()
		mi.material_override = mat
		root.add_child(mi)
	_tools.clear()
	_in = Transform3D.IDENTITY


func _box(size: Vector3, at: Vector3, mat: Material, yaw: float = 0.0) -> void:
	var b := BoxMesh.new()
	b.size = size
	_put(b, mat, Transform3D(Basis(Vector3.UP, yaw), at))


## Tabanı at noktasında duran silindir ya da koni; sides 4 ise dört köşe (kenarları eksenlere koşut).
func _cyl(r0: float, r1: float, h: float, at: Vector3, mat: Material, sides: int = 20) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	_put(c, mat, Transform3D(Basis(Vector3.UP, PI * 0.25 if sides == 4 else 0.0), at + Vector3.UP * h * 0.5))


func _ball(r: float, high: float, at: Vector3, mat: Material) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = high * 2.0
	s.radial_segments = 28
	s.rings = 12
	_put(s, mat, Transform3D(Basis.IDENTITY, at))


## Sivri kemer eğrisi: genişlik w, omuz yüksekliği s, tepe yüksekliği h.
func _arc(w: float, s: float, h: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 13:
		var k: float = i / 12.0 * 2.0 - 1.0
		out.append(Vector2(k * w * 0.5, s + (h - s) * pow(1.0 - pow(absf(k), 1.7), 0.62)))
	return out


## Kemerin dolu yüzü (karanlık girinti ya da çini kenarı).
func _niche(w: float, h: float, at: Vector3, yaw: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var a: PackedVector2Array = _arc(w, h * 0.62, h)
	for i in a.size() - 1:
		for p: Vector2 in [Vector2(a[i].x, 0), a[i], a[i + 1], Vector2(a[i].x, 0), a[i + 1], Vector2(a[i + 1].x, 0)]:
			st.set_uv(p)
			st.add_vertex(Vector3(p.x, p.y, 0))
	st.index()
	st.generate_tangents()
	_put(st.commit(), mat, Transform3D(Basis(Vector3.UP, yaw), at))


## İçinden geçilen kemerli taç kapı: full genişlik/yükseklik/derinlik, hole kemerin genişliği ve yüksekliği.
func _portal(full: Vector3, hole: Vector2, at: Vector3, mat: Material, dark: Material) -> void:
	var side: float = (full.x - hole.x) * 0.5
	for k in [-1.0, 1.0]:
		_box(Vector3(side, full.y, full.z), at + Vector3(k * (hole.x + side) * 0.5, full.y * 0.5, 0), mat)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a: PackedVector2Array = _arc(hole.x, hole.y * 0.6, hole.y)
	for i in a.size() - 1:
		for z: float in [0.5, -0.5]:
			st.set_normal(Vector3(0, 0, signf(z)))
			var q: Array = [a[i], Vector2(a[i].x, full.y), Vector2(a[i + 1].x, full.y), a[i], Vector2(a[i + 1].x, full.y), a[i + 1]]
			if z < 0.0:
				q.reverse()
			for p: Vector2 in q:
				st.set_uv(p)
				st.add_vertex(Vector3(p.x, p.y, z * full.z))
	st.index()
	st.generate_tangents()
	_put(st.commit(), mat, Transform3D(Basis.IDENTITY, at))
	_box(Vector3(full.x, 0.12, full.z), at + Vector3.UP * full.y, mat)
	var un := SurfaceTool.new()                      # kemerin altı
	un.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in a.size() - 1:
		var n := Vector2(a[i].y - a[i + 1].y, a[i + 1].x - a[i].x).normalized() * -1.0
		un.set_normal(Vector3(n.x, n.y, 0))
		for v: Vector3 in [Vector3(a[i].x, a[i].y, 0.5), Vector3(a[i + 1].x, a[i + 1].y, 0.5), Vector3(a[i + 1].x, a[i + 1].y, -0.5), Vector3(a[i].x, a[i].y, 0.5), Vector3(a[i + 1].x, a[i + 1].y, -0.5), Vector3(a[i].x, a[i].y, -0.5)]:
			un.set_uv(Vector2(v.x, v.z))
			un.add_vertex(Vector3(v.x, v.y, v.z * full.z))
	un.index()
	_put(un.commit(), dark, Transform3D(Basis.IDENTITY, at))


## Boyun sancağı: direk, tamgalı dalgalı kumaş ve at kılı.
func _banner(id: String, root: Node3D, at: Vector3, yaw: float, size: float = 1.0) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	root.add_child(n)
	var wood: StandardMaterial3D = _mat("ahsap", Vector3.ONE, Color(0.55, 0.45, 0.38))
	_rod(n, Vector3.ZERO, Vector3(0, 3.9, 0), 0.055, 0.04, wood)
	_rod(n, Vector3(-0.52, 3.45, 0.05), Vector3(0.52, 3.45, 0.05), 0.03, 0.03, wood)
	_rod(n, Vector3(0, 3.9, 0), Vector3(0, 4.35, 0), 0.07, 0.0, _plain(Color(0.80, 0.58, 0.20), 0.4))
	_rod(n, Vector3(0, 3.05, 0), Vector3(0, 3.95, 0), 0.17, 0.03, _plain(Color(0.07, 0.055, 0.05)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 9:
		for i in 7:
			var u: float = i / 6.0
			var v: float = j / 8.0
			var tail: float = 0.34 * (1.0 - absf(u * 2.0 - 1.0)) * smoothstep(0.75, 1.0, v)      # kırlangıç kuyruğu
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3((u - 0.5) * 0.94, 3.45 - v * 1.9 + tail, 0.06 + sin(u * 5.0 + v * 4.0) * 0.07 * v))
	for j in 8:
		for i in 6:
			var a: int = j * 7 + i
			for q: int in [a, a + 1, a + 7, a + 1, a + 8, a + 7]:
				st.add_index(q)
	st.generate_normals()
	n.add_child(_mesh(st.commit(), _cloth(id), Vector3.ZERO, false))


func _cloth(id: String) -> StandardMaterial3D:
	var key: String = "sancak " + id
	if _mats.has(key):
		return _mats[key]
	var tribe := Tribes.get_by_id(id)
	var body: Color = tribe.body_color if tribe else Color(0.16, 0.03, 0.03)
	var vp := SubViewport.new()
	vp.size = Vector2i(128, 256)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.disable_3d = true
	add_child(vp)
	var c := Control.new()
	c.size = Vector2(128, 256)
	vp.add_child(c)
	c.draw.connect(func() -> void:
		var gold := Color(0.90, 0.70, 0.34)
		c.draw_rect(Rect2(0, 0, 128, 256), body.darkened(0.30))
		c.draw_rect(Rect2(7, 7, 114, 242), gold, false, 4.0)
		c.draw_set_transform(Vector2(64, 104), 0.0, Vector2.ONE * 3.1)
		TamgaArt.draw(c, Vector2.ZERO, id, gold.lightened(0.25), 2.8))
	var m := StandardMaterial3D.new()
	m.albedo_texture = vp.get_texture()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.95
	_mats[key] = m
	return m


func _light(root: Node3D, at: Vector3, power: float = 2.6, reach: float = 7.5) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.30)
	l.light_energy = 0.0
	l.omni_range = reach
	l.position = at
	l.set_meta("fener", power)
	root.add_child(l)
	lamps.append(l)


## root içindeki (x, z) noktasının zemini, root ölçüsüyle.
func _floor(root: Node3D, x: float, z: float) -> float:
	var w: Vector3 = root.transform * Vector3(x, 0, z)
	return (_height(w.x, w.z) - root.position.y) / SCALE


func _world(root: Node3D, x: float, z: float) -> Vector3:
	return root.transform * Vector3(x, 0, z)


func _fire(root: Node3D, x: float, z: float) -> void:
	var f := Campfire.new()
	root.add_child(f)
	f.build(3.0, 9.0, -30.0)
	f.position = Vector3(x, _floor(root, x, z), z)
	f.light.shadow_enabled = false


func _herd(root: Node3D, count: int, x: float, z: float, wide: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in count:
		var p := Vector2(x + (i % 3 - 1) * wide + rng.randf_range(-0.5, 0.5), z + (i / 3) * 2.3 + rng.randf_range(-0.5, 0.5))
		var w: Vector3 = _world(root, p.x, p.y)
		if _off_road(w) < 1.6 or w.y < -1.0 or _height(w.x, w.z) < map.WATER_Y + 0.4:
			continue
		var h := Horse.new()
		root.add_child(h)
		h.build("", COATS[i % COATS.size()])
		h.position = Vector3(p.x, _floor(root, p.x, p.y), p.y)
		h.rotation.y = rng.randf_range(0.0, TAU)


func _rocks(root: Node3D, r0: float, r1: float, count: int, often: float = 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in count:
		var a: float = rng.randf_range(0.0, TAU)
		var r: float = rng.randf_range(r0, r1)
		var p := Vector2(sin(a) * r, cos(a) * r)
		if _off_road(_world(root, p.x, p.y)) < 2.6 or _world(root, p.x, p.y).z < -82.0:      # haritanın ucundaki sisin içinde havada durmasın
			continue
		var k: Node3D = _grey(Kit.make("yol/kaya_%d" % (i % 3 + 1)))
		k.position = Vector3(p.x, _floor(root, p.x, p.y) - 0.15, p.y)
		k.rotation.y = a * 5.0
		k.scale = Vector3.ONE * rng.randf_range(0.5, 1.3) * often
		root.add_child(k)


# ------------------------------------------------------------------ çadırlı boylar

func _camp(id: String, root: Node3D, close: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var hun: bool = id == "hun"
	var n: int = (17 if hun else 9) if close else (8 if hun else 4)
	var taken: Array[Vector2] = []
	for i in n:
		var a: float = (0.16 + 0.68 * (i + 0.5) / n) * TAU if hun else TAU * (i + 0.5) / n
		var r: float = (rng.randf_range(5.4, 6.4) + (3.9 if i % 2 == 0 else 0.0)) if hun else rng.randf_range(5.2, 9.0)
		if not hun and absf(a - PI) < 0.62:         # arkada boyun nişanı durur
			continue
		var x: float = sin(a) * r
		var z: float = cos(a) * r
		var w: Vector3 = _world(root, x, z)
		if _off_road(w) < 2.2 or _height(w.x, w.z) < map.WATER_Y + 0.5:
			continue
		if taken.any(func(q: Vector2) -> bool: return q.distance_to(Vector2(x, z)) < 3.5):    # iç içe geçmesin
			continue
		taken.append(Vector2(x, z))
		_tent(root, x, z, rng.randf_range(1.35, 1.8), 0.95)
	match id:
		"hun": _horde(root, close)
		"kipcak": _kurgan(root, close)
		"gokturk": _stelae(root, close)
		"pecenek": _raft(root, close)
	if close:
		_fire(root, 0.0, 0.0)
		for k in [-1.0, 1.0]:                        # girişin iki yanında sancak
			_banner(id, root, Vector3(k * 2.3, _floor(root, k * 2.3, 3.4), 3.4), k * -0.2)


func _tent(root: Node3D, x: float, z: float, r: float, size: float) -> void:
	var w: Vector3 = _world(root, x, z)
	_yurt(Vector3(w.x, 0, w.z), r)
	var y: Node3D = get_child(-1)
	y.rotation.y = atan2(root.position.x - w.x, root.position.z - w.z)
	y.scale = Vector3.ONE * size * SCALE
	if _snow > 0.3:                                  # çatıda ilk kar
		var c := CylinderMesh.new()
		c.bottom_radius = r * 1.0
		c.top_radius = r * 0.55
		c.height = 0.80
		c.radial_segments = 28
		y.add_child(_mesh(c, _plain(Color(0.86, 0.89, 0.94)), Vector3(0, 2.085, 0), false))


## Hun: hakan otağı, kağnılar ve yılkı.
func _horde(root: Node3D, close: bool) -> void:
	_tent(root, 0.0, -6.2, 2.5, 1.25)
	if not close:
		return
	for k in [-1.0, 1.0]:
		_banner("hun", root, Vector3(k * 2.9, _floor(root, k * 2.9, -3.2), -3.2), 0.0, 1.35)
	var wood: StandardMaterial3D = _mat("ahsap", Vector3.ONE, Color(0.62, 0.50, 0.40))
	for p: Vector3 in [Vector3(-5.2, 0, 1.6), Vector3(5.0, 0, 2.6), Vector3(6.6, 0, -1.4)]:
		var w: Vector3 = _world(root, p.x, p.z)
		if _off_road(w) < 1.8:
			continue
		var cart: Node3D = Kit.make("yol/kagni")
		cart.position = Vector3(p.x, _floor(root, p.x, p.z), p.z)
		cart.rotation.y = p.x
		root.add_child(cart)
	for i in 9:                                      # yılkının çiti
		var z: float = -0.4 - i * 1.0
		var y: float = _floor(root, -8.0, z)
		_rod(root, Vector3(-8.0, y - 0.2, z), Vector3(-8.0, y + 1.2, z), 0.06, 0.05, wood)
		if i > 0:
			_rod(root, Vector3(-8.0, _floor(root, -8.0, z + 1.0) + 0.9, z + 1.0), Vector3(-8.0, y + 0.9, z), 0.035, 0.035, wood)
	_herd(root, 6, 8.6, 4.6, 1.9)
	_herd(root, 3, -5.0, -3.0, 1.4)


## Kıpçak: otlu kurgan, tepesinde taş yığını, çevresinde balballar.
func _kurgan(root: Node3D, close: bool) -> void:
	var at := Vector3(0, _floor(root, 0, -7.6) - 0.5, -7.6)
	var sh := Shader.new()                           # zeminin kendi boyası: tepe otlarla kaynaşır
	sh.code = (map._ground.shader.code as String).replace("	NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz);\n", "")
	var turf: ShaderMaterial = map._ground.duplicate()
	turf.shader = sh
	_ball(5.2, 2.9, at, turf)
	var grey: StandardMaterial3D = _stone("tas", 0.9, Color(0.62, 0.60, 0.56))
	for i in 7:
		_ball(0.5 - i * 0.03, 0.36, at + Vector3(sin(i * 2.4) * 0.45, 2.85 + i * 0.07, cos(i * 2.4) * 0.45), grey)
	for i in (11 if close else 5):
		var a: float = TAU * i / (11.0 if close else 5.0)
		var x: float = sin(a) * 5.9
		var z: float = -7.6 + cos(a) * 5.9
		if _off_road(_world(root, x, z)) < 1.4:
			continue
		var b: Node3D = _grey(Kit.make("yol/balbal"))
		b.position = Vector3(x, _floor(root, x, z) - 0.05, z)
		b.rotation.y = a
		b.scale = Vector3.ONE * (1.7 if i % 2 == 0 else 1.35)
		root.add_child(b)
	for k in [-1.0, 1.0]:                            # yola bakan iki büyük balbal
		var b: Node3D = _grey(Kit.make("yol/balbal"))
		b.position = Vector3(k * 3.4, _floor(root, k * 3.4, 1.4) - 0.05, 1.4)
		b.rotation.y = -k * 0.25
		b.scale = Vector3.ONE * 2.5
		root.add_child(b)
	if close:
		_herd(root, 3, 7.5, 3.4, 1.6)


## Göktürk: Ötüken yazıt taşları ve ak otağ.
func _stelae(root: Node3D, close: bool) -> void:
	_tent(root, 0.0, -8.4, 2.5, 1.3)
	var carved: StandardMaterial3D = _mat("yazit", Vector3(1, 1, 1), Color(0.92, 1.30, 1.70))
	for e: Array in [[-3.3, -2.6, 4.6, 0.25], [3.3, -2.6, 4.6, -0.25], [-5.4, -0.6, 3.1, 0.6], [5.4, -0.6, 3.1, -0.6], [-1.5, -5.0, 2.4, 0.1], [1.5, -5.0, 2.4, -0.1]]:
		var y: float = _floor(root, e[0], e[1])
		if _off_road(_world(root, e[0], e[1])) < 1.2:
			continue
		var s: Node3D = Node3D.new()
		s.position = Vector3(e[0], y, e[1])
		s.rotation.y = e[3]
		root.add_child(s)
		var h: float = e[2]
		var slab := BoxMesh.new()
		slab.size = Vector3(h * 0.27, h, h * 0.10)
		s.add_child(_mesh(slab, carved, Vector3(0, h * 0.5 + 0.35, 0), false))
		var cap := CylinderMesh.new()                 # yuvarlak tepe
		cap.top_radius = h * 0.135
		cap.bottom_radius = h * 0.135
		cap.height = h * 0.10
		cap.radial_segments = 28
		var top: MeshInstance3D = _mesh(cap, _mat("kaya", Vector3.ONE, Color(0.84, 1.22, 1.62)), Vector3(0, h + 0.35, 0), false)
		top.rotation.x = PI * 0.5
		s.add_child(top)
		_in = Transform3D.IDENTITY
		_ball(h * 0.24, 0.42, Vector3(e[0], y + 0.15, e[1]), _mat("kaya", Vector3.ONE, Color(0.84, 1.22, 1.62)))       # kaplumbağa kaide
	if close:
		for k in [-1.0, 1.0]:
			_banner("gokturk", root, Vector3(k * 4.4, _floor(root, k * 4.4, -6.2), -6.2), 0.0, 1.3)
		_rocks(root, 4.5, 10.0, 14, 0.16)
		_herd(root, 3, 7.6, 3.0, 1.6)


## Peçenek: ırmak kıyısında sallanan sal-davul, sazlar ve kurutulan balıklar.
func _raft(root: Node3D, close: bool) -> void:
	var c: Vector3 = root.position
	var best := Vector3.ZERO
	var least: float = INF
	for i in 72:
		for r: float in [4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0]:
			var p := Vector3(c.x + sin(TAU * i / 72.0) * r, 0, c.z + cos(TAU * i / 72.0) * r)
			if _height(p.x, p.z) < map.WATER_Y - 0.45 and r + _off_road(p) * -0.05 < least:
				least = r
				best = p
	if least == INF:
		return
	var inv: Transform3D = root.transform.affine_inverse()
	var at: Vector3 = inv * Vector3(best.x, map.WATER_Y, best.z)
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(1, 1, 1), Color(0.66, 0.54, 0.42))
	for i in 11:
		var x: float = (i - 5) * 0.36
		_rod(root, at + Vector3(x, 0.10, -2.1), at + Vector3(x, 0.10, 2.1), 0.17, 0.17, wood)
	_cyl(1.55, 1.45, 0.55, at + Vector3.UP * 0.26, _mat("deri_kizil", Vector3(6, 1, 1), Color(0.8, 0.6, 0.5)), 32)
	_cyl(1.42, 1.42, 0.05, at + Vector3.UP * 0.81, _mat("kece", Vector3(3, 3, 1), Color(1.1, 1.0, 0.84)), 32)
	for k in 4:
		var q := Vector3([-1.9, 1.9, -1.9, 1.9][k], 0.1, [-1.95, -1.95, 1.95, 1.95][k])
		_rod(root, at + q, at + q + Vector3.UP * 1.3, 0.07, 0.06, wood)
	if not close:
		return
	var reed: StandardMaterial3D = _plain(Color(0.47, 0.44, 0.22))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 420:
		var p := Vector3(best.x + rng.randf_range(-7.0, 7.0), 0, best.z + rng.randf_range(-7.0, 7.0))
		var y: float = _height(p.x, p.z)
		if absf(y - map.WATER_Y) > 0.22:
			continue
		var q: Vector3 = inv * Vector3(p.x, y - 0.1, p.z)
		_cyl(0.035, 0.0, rng.randf_range(0.9, 1.9), q, reed, 4)
	_banner("pecenek", root, at + Vector3(-1.9, 0.1, -1.95), 0.3, 0.9)
	for i in 2:                                      # balık sırıkları
		var z: float = -3.2 - i * 1.3
		var y: float = _floor(root, 2.6, z)
		_rod(root, Vector3(1.6, y, z), Vector3(1.6, y + 1.5, z), 0.05, 0.04, wood)
		_rod(root, Vector3(4.0, y, z), Vector3(4.0, y + 1.5, z), 0.05, 0.04, wood)
		_rod(root, Vector3(1.5, y + 1.45, z), Vector3(4.1, y + 1.45, z), 0.035, 0.035, wood)
		for f in 7:
			_box(Vector3(0.05, 0.42, 0.14), Vector3(1.9 + f * 0.31, y + 1.2, z), _plain(Color(0.55, 0.50, 0.44), 0.5))
	_herd(root, 3, 7.0, -3.0, 1.6)


# ------------------------------------------------------------------ taş ve tuğla

## Karluk: dağ geçidini tutan taş kale; ahşap damlı kuleler, mazgallı surlar.
func _castle(root: Node3D, close: bool) -> void:
	var grey: StandardMaterial3D = _stone("tas", 0.42, Color(0.92, 0.94, 0.98))
	var pale: StandardMaterial3D = _stone("tas", 0.42, Color(1.12, 1.12, 1.12))
	var wood: StandardMaterial3D = _stone("ahsap", 0.7, Color(0.40, 0.30, 0.24))
	var roof: StandardMaterial3D = _stone("ahsap", 0.9, Color(0.24, 0.23, 0.25).lerp(Color(0.86, 0.89, 0.94), maxf(_snow, 0.0)))
	const R := 7.4
	for side in 4:
		_in = Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		if side == 0:                                # kapı yüzü
			for k in [-1.0, 1.0]:
				_box(Vector3(R - 1.6, 4.2, 0.9), Vector3(k * (R + 1.6) * 0.5, 1.5, R), grey)
			_box(Vector3(3.4, 1.0, 0.9), Vector3(0, 3.1, R), grey)
		else:
			_box(Vector3(R * 2.0, 4.2, 0.9), Vector3(0, 1.5, R), grey)
		_box(Vector3(R * 2.0, 0.16, 1.15), Vector3(0, 3.62, R), pale)
		for i in 13:
			_box(Vector3(0.62, 0.62, 0.34), Vector3((i - 6) * 1.1, 4.0, R + 0.36), grey)
		_tower(Vector3(R, 0, R), 1.35, 6.0, grey, pale, wood, roof)
	_in = Transform3D.IDENTITY
	for k in [-1.0, 1.0]:
		_tower(Vector3(k * 2.5, 0, R + 0.2), 1.0, 4.9, grey, pale, wood, roof)
	_tower(Vector3(0, 0, -3.6), 2.3, 6.6, grey, pale, wood, roof)          # iç kale
	for k in [-1.0, 1.0]:
		_box(Vector3(2.6, 2.2, 5.0), Vector3(k * 5.2, 1.0, -2.0), pale)
		_cyl(2.2, 0.0, 1.5, Vector3(k * 5.2, 2.1, -2.0), roof, 4)
	if close:
		for k in [-1.0, 1.0]:
			_banner("karluk", root, Vector3(k * 1.9, 0.0, R + 2.3), 0.0, 1.05)
		_rocks(root, 11.5, 16.0, 26, 0.38)
		for p: Vector3 in [Vector3(-2.0, 2.4, R + 1.9), Vector3(2.0, 2.4, R + 1.9), Vector3(0, 2.4, 2.0), Vector3(0, 5.2, -1.0)]:
			_light(root, p)
		_fire(root, 2.6, 2.6)


func _tower(at: Vector3, r: float, h: float, grey: Material, pale: Material, wood: Material, roof: Material) -> void:
	_box(Vector3(r * 2.0, h + 1.0, r * 2.0), at + Vector3.UP * (h * 0.5 - 0.5), grey)
	_box(Vector3(r * 2.25, 0.2, r * 2.25), at + Vector3.UP * h, pale)
	_box(Vector3(r * 2.1, 0.5, r * 2.1), at + Vector3.UP * (h + 0.3), wood)          # seyirdim
	for k in 4:
		_box(Vector3(0.16, 1.0, 0.16), at + Vector3([-1, 1, -1, 1][k] * r * 0.95, h + 0.9, [-1, -1, 1, 1][k] * r * 0.95), wood)
	_cyl(r * 1.85, r * 0.9, 0.55, at + Vector3.UP * (h + 1.3), roof, 4)
	_cyl(r * 1.0, 0.0, 1.2, at + Vector3.UP * (h + 1.8), roof, 4)
	for k in 4:                                      # ok mazgalları
		var d := Vector3([1, -1, 0, 0][k], 0, [0, 0, 1, -1][k])
		_box(Vector3(0.18, 0.9, 0.18), at + d * r + Vector3.UP * h * 0.62, _plain(Color(0.03, 0.03, 0.035)))


## Selçuklu: Horasan işi tuğla ribat; yarım kuleler, turkuaz çinili taç kapı, kubbe ve minare.
func _ribat(root: Node3D, close: bool) -> void:
	var brick: StandardMaterial3D = _stone("tugla", 0.55, Color(0.92, 0.86, 0.80))
	var light: StandardMaterial3D = _stone("tugla", 0.55, Color(1.16, 1.12, 1.04))
	var tile: StandardMaterial3D = _plain(Color(0.06, 0.40, 0.42), 0.35)
	var dark: StandardMaterial3D = _plain(Color(0.10, 0.065, 0.045))
	const R := 7.2
	for side in 4:
		_in = Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		if side == 0:
			for k in [-1.0, 1.0]:
				_box(Vector3(R - 1.4, 4.4, 1.1), Vector3(k * (R + 1.4) * 0.5, 1.2, R), brick)
		else:
			_box(Vector3(R * 2.0, 4.4, 1.1), Vector3(0, 1.2, R), brick)
			for i in 5:                              # avluya bakan kemerler
				var x: float = (i - 2) * 2.45
				_niche(1.95, 2.7, Vector3(x, 0.05, R - 0.57), PI, tile)
				_niche(1.60, 2.5, Vector3(x, 0.05, R - 0.60), PI, dark)
		_box(Vector3(R * 2.0, 0.22, 1.3), Vector3(0, 3.5, R), light)
		_cyl(1.25, 1.10, 5.0, Vector3(R, -1.0, R), brick, 24)        # köşe kuleleri
		_cyl(1.22, 1.22, 0.24, Vector3(R, 3.9, R), light, 24)
		_ball(1.05, 0.75, Vector3(R, 4.1, R), light)
		for k in ([-4.9, 4.9] if side == 0 else [-3.7, 0.0, 3.7]):
			_cyl(0.85, 0.78, 4.6, Vector3(k, -1.0, R + 0.55), brick, 18)
			_cyl(0.86, 0.86, 0.18, Vector3(k, 3.55, R + 0.55), light, 18)
	_in = Transform3D.IDENTITY
	_portal(Vector3(5.0, 6.4, 1.9), Vector2(2.7, 4.4), Vector3(0, 0, R + 0.3), brick, dark)
	_box(Vector3(5.2, 0.3, 2.1), Vector3(0, 6.45, R + 0.3), light)
	for k in [-1.0, 1.0]:                            # çini kuşak
		_box(Vector3(0.24, 5.5, 0.06), Vector3(k * 1.72, 2.9, R + 1.28), tile)
		_box(Vector3(0.10, 5.9, 0.07), Vector3(k * 2.25, 3.1, R + 1.28), light)
	_box(Vector3(3.68, 0.5, 0.06), Vector3(0, 5.45, R + 1.28), tile)
	_box(Vector3(4.6, 0.12, 0.07), Vector3(0, 6.05, R + 1.28), light)
	_portal(Vector3(4.4, 5.2, 1.5), Vector2(2.7, 4.0), Vector3(0, 0, -R + 0.9), brick, dark)     # karşı eyvan
	_niche(2.8, 4.1, Vector3(0, 0, -R + 0.3), 0.0, dark)
	_box(Vector3(3.4, 0.35, 0.06), Vector3(0, 4.7, -R + 1.68), tile)
	_cyl(2.3, 2.15, 1.6, Vector3(0, 3.4, -R - 1.4), brick, 28)
	_cyl(2.2, 2.2, 0.3, Vector3(0, 4.85, -R - 1.4), tile, 28)
	_ball(2.1, 2.3, Vector3(0, 5.1, -R - 1.4), _plain(Color(0.10, 0.46, 0.47), 0.3))
	_box(Vector3(5.0, 4.4, 4.4), Vector3(0, 1.2, -R - 1.4), brick)
	_cyl(0.95, 0.62, 10.5, Vector3(5.4, 0, -R - 1.9), brick, 22)          # minare
	for y: float in [4.0, 6.6, 9.0]:
		_cyl(0.98 - y * 0.030, 0.97 - y * 0.030, 0.34, Vector3(5.4, y, -R - 1.9), tile if y == 6.6 else light, 22)
	_cyl(0.66, 0.90, 0.5, Vector3(5.4, 10.4, -R - 1.9), light, 22)
	_cyl(0.52, 0.48, 1.1, Vector3(5.4, 10.9, -R - 1.9), brick, 18)
	_ball(0.52, 0.55, Vector3(5.4, 12.0, -R - 1.9), tile)
	_cyl(1.0, 1.0, 0.5, Vector3(0, 0, 0), light, 8)                       # avlunun havuzu
	_cyl(0.82, 0.82, 0.04, Vector3(0, 0.49, 0), _plain(Color(0.08, 0.22, 0.26), 0.1), 8)
	if close:
		var rng := RandomNumberGenerator.new()
		rng.seed = 8
		for p: Vector2 in [Vector2(-3.4, -3.0), Vector2(3.4, -3.0), Vector2(-4.2, 10.4), Vector2(4.2, 10.4), Vector2(-9.8, 2.0), Vector2(10.2, -1.0), Vector2(9.6, 6.0), Vector2(-10.4, -5.0)]:
			if _off_road(_world(root, p.x, p.y)) < 1.3:
				continue
			var tree: Node3D = Kit.make("kavak")
			tree.position = Vector3(p.x, _floor(root, p.x, p.y), p.y)
			tree.rotation.y = p.x
			tree.scale = Vector3(0.24, 0.42, 0.24) * rng.randf_range(0.9, 1.25)
			root.add_child(tree)
		for k in [-1.0, 1.0]:
			_banner("selcuklu", root, Vector3(k * 3.1, 0.0, R + 2.4), 0.0, 1.15)
			var stall: Node3D = Kit.make("tezgah_mavi" if k > 0.0 else "tezgah_kirmizi")
			stall.position = Vector3(k * 6.4, _floor(root, k * 6.4, R + 3.0), R + 3.0)
			stall.rotation.y = -k * 0.35
			root.add_child(stall)
		for p: Vector3 in [Vector3(-1.9, 2.4, R + 2.0), Vector3(1.9, 2.4, R + 2.0), Vector3(0, 2.6, 0), Vector3(0, 2.4, -4.6)]:
			_light(root, p)
		_herd(root, 3, -7.0, R + 4.4, 1.5)


## Turfan: surla çevrili kerpiç şehir, kavaklar ve fenerler.
func _town(root: Node3D, close: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	const R := 11.0
	var gate: Node3D = Kit.make("kapi")
	gate.position = Vector3(0, -0.1, R)
	gate.scale = Vector3.ONE * 0.62
	root.add_child(gate)
	var n: int = 16
	for i in range(1, n):
		var a: float = TAU * i / n
		var w: Node3D = Kit.make("sur")
		w.position = Vector3(sin(a) * R, -0.2, cos(a) * R)
		w.rotation.y = a
		w.scale = Vector3(0.74, 0.62, 0.74)
		root.add_child(w)
	for i in (60 if close else 14):
		var a: float = rng.randf_range(0.0, TAU)
		var r: float = sqrt(rng.randf()) * 9.0
		if r < 1.8 or absf(sin(a) * r) < 1.3 and cos(a) > 0.0:
			continue
		var h: Node3D = Kit.make("ev")
		h.position = Vector3(sin(a) * r, 0.0, cos(a) * r)
		h.rotation.y = snappedf(a, PI * 0.5) + rng.randf_range(-0.12, 0.12)
		h.scale = Vector3(1, rng.randf_range(0.9, 1.6), 1) * rng.randf_range(0.5, 0.66)
		root.add_child(h)
	for i in 30:
		var a: float = rng.randf_range(0.0, TAU)
		var r: float = rng.randf_range(12.8, 17.5) if i < 22 else rng.randf_range(2.5, 8.0)
		var p := Vector3(sin(a) * r, 0, cos(a) * r)
		if absf(p.x) < 2.6 and p.z > 0.0:
			continue
		var tree: Node3D = Kit.make("kavak")
		tree.position = Vector3(p.x, _floor(root, p.x, p.z), p.z)
		tree.rotation.y = a * 3.0
		tree.scale = Vector3.ONE * rng.randf_range(0.34, 0.56)
		root.add_child(tree)
	if close:
		for p: Vector3 in [Vector3(-2.2, 2.0, R + 1.6), Vector3(2.2, 2.0, R + 1.6), Vector3(0, 2.6, 2.0), Vector3(-5, 2.6, -3.0), Vector3(5, 2.6, -2.0)]:
			_light(root, p)


# ------------------------------------------------------------------ Kut Arenası

## Kuzey dağlarında dev kam davulu: yedi boyun sancağı, iki ateş ve kara duman.
func _drum(root: Node3D) -> void:
	var hide: StandardMaterial3D = _mat("deri_kizil", Vector3(10, 1, 1), Color(0.62, 0.44, 0.38))
	var skin: StandardMaterial3D = _mat("kece", Vector3(3, 3, 1), Color(1.15, 0.98, 0.76))
	var gold: StandardMaterial3D = _plain(Color(0.72, 0.50, 0.18), 0.4)
	var rope: StandardMaterial3D = _plain(Color(0.30, 0.20, 0.13))
	var grey: StandardMaterial3D = _stone("tas", 0.34, Color(0.56, 0.54, 0.56))
	_cyl(10.4, 9.8, 1.5, Vector3(0, -1.0, 0), grey, 48)
	_cyl(8.3, 7.6, 2.3, Vector3(0, 0.5, 0), hide, 56)
	_cyl(7.75, 7.75, 0.26, Vector3(0, 2.62, 0), gold, 56)
	_cyl(7.5, 7.5, 0.10, Vector3(0, 2.84, 0), skin, 56)
	for i in 36:                                     # davulun gergi ipleri
		var a: float = TAU * i / 36.0
		var b: float = TAU * (i + 0.5) / 36.0
		var c: float = TAU * (i + 1.0) / 36.0
		var top := Vector3(sin(a) * 7.72, 2.6, cos(a) * 7.72)
		var low := Vector3(sin(b) * 8.28, 0.65, cos(b) * 8.28)
		_rod(root, top, low, 0.05, 0.05, rope)
		_rod(root, low, Vector3(sin(c) * 7.72, 2.6, cos(c) * 7.72), 0.05, 0.05, rope)
	for i in 6:                                      # merdiven
		_box(Vector3(3.2, 0.5, 0.75), Vector3(0, 0.35 + i * 0.40, 11.2 - i * 0.62), grey)
	var all: Array = ["pecenek", "kipcak", "gokturk", "uygur", "hun", "karluk", "selcuklu"]
	for i in 7:
		var a: float = PI + (i - 3) * 0.42
		_banner(all[i], root, Vector3(sin(a) * 9.0, 0.45, cos(a) * 9.0), a + PI, 1.75)
	for k in [-1.0, 1.0]:
		_cyl(0.5, 0.95, 1.3, Vector3(k * 4.4, 0.4, 9.6), grey, 10)
		var f := Campfire.new()
		root.add_child(f)
		f.build(4.5, 16.0, -30.0)
		f.position = Vector3(k * 4.4, 1.6, 9.6)
		f.light.shadow_enabled = false
	_rocks(root, 12.5, 20.0, 34, 0.42)
	var smoke := GPUParticles3D.new()
	smoke.amount = 90
	smoke.lifetime = 9.0
	smoke.preprocess = 9.0
	smoke.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 40, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.5
	pm.direction = Vector3(0.14, 1, 0)
	pm.spread = 7.0
	pm.initial_velocity_min = 1.8
	pm.initial_velocity_max = 3.0
	pm.gravity = Vector3(0.12, 0, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.angle_max = 360.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	var ct := CurveTexture.new()
	ct.curve = grow
	pm.scale_curve = ct
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	smoke.process_material = pm
	smoke.draw_pass_1 = map._puff(8.0, Color(0.025, 0.018, 0.022, 0.42))
	smoke.position = Vector3(0, 3.0, -1.0)
	root.add_child(smoke)
