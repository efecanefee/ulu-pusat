extends "res://scripts/world/steppe_props.gd"
## Terk edilmiş oba ve eski yazıtlar: yol kenarında bir sağlam, bir iskelet çadır, sönmüş ateş, hasır hedefler ve oymalı taşlar.

const RoadMap := preload("res://scripts/world/road_map.gd")
const Balloon := preload("res://scripts/world/balloon.gd")
const Lines := preload("res://scripts/world/serhan_lines.gd")

const FROM := 236.0                # ok atma burada başlar
const TO := 305.0
## Hedefler: [yoldaki yeri, yana uzaklık]
const TARGETS := [[251.0, -7.6], [262.0, 7.4], [273.0, -8.6], [285.0, 7.8], [296.0, -7.0]]
const BIG := 1.35                  # at üstünden vurulabilsin diye hedefler biraz büyük
## Yazıtlar: [yoldaki yeri, yan, kol, sözler]
const STONES := [[118.0, -4.9, 0, Lines.STONE_1], [512.0, -4.3, -1, Lines.STONE_2], [512.0, -4.5, 1, Lines.STONE_3]]

var map: RoadMap
var marks: Array = []              # hedef düğümleri
var stones: Array = []             # [yeri, kol, sözler, balon]


func build(road: RoadMap) -> void:
	map = road
	_yurt(_at(262.0, -19.0), 2.9)
	_ribs(_at(277.0, -22.0), 2.7)
	_ribs(_at(290.0, 19.0), 2.5)
	for d: Array in [["yol/kamp_atesi", 270.0, -14.5, 0.0, 1.2], ["yol/odun", 267.0, -13.0, 40.0, 1.0], ["uygur/kup", 273.5, -17.0, 0.0, 1.0], ["yol/sandik", 266.0, -16.6, 130.0, 1.0], ["yol/kirik_teker", 281.0, -14.0, 70.0, 1.0], ["yol/sepet", 274.6, -16.2, 20.0, 1.0]]:
		var n: Node3D = Kit.make(d[0])
		n.position = _at(d[1], d[2]) - Vector3.UP * 0.03
		n.rotation.y = deg_to_rad(d[3])
		n.scale = Vector3.ONE * d[4]
		add_child(n)
	for t: Array in TARGETS:
		var at: Vector3 = _at(t[0], t[1])
		var to_road: Vector3 = map.point(t[0] - 9.0, 0.0) - at          # gelen atlıya dönük
		_target(at, atan2(to_road.x, to_road.z))
		var n: Node3D = get_child(-1)
		n.scale = Vector3.ONE * BIG
		marks.append(n)
	for d: Array in STONES:
		var at: Vector3 = map.point(d[0], d[1], d[2])
		at.y = map.ground(at.x, -at.z)[0]
		var road_at: Vector3 = map.point(d[0] - 3.5, 0.0, d[2]) - at
		var st: Node3D = _stele(at, atan2(road_at.x, road_at.z))
		var b := Balloon.make(Lines.STONE)
		b.position.y = 2.5
		st.add_child(b)
		stones.append([d[0], d[2], d[3], b])


func _at(s: float, lat: float) -> Vector3:
	var x: float = RoadMap.middle(s) + lat
	return Vector3(x, map.ground(x, s)[0], -s)


## Hedefin ortası.
static func heart(mark: Node3D) -> Vector3:
	return mark.global_transform * Vector3(0, 1.22, 0)


## Keçesi gitmiş çadır: yan kafes, tavan çubukları ve tepe halkası; birkaç çubuk düşmüş.
func _ribs(at: Vector3, r: float) -> void:
	var n := Node3D.new()
	n.position = at - Vector3.UP * 0.05
	n.rotation = Vector3(0.05, at.x, -0.04)
	add_child(n)
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(1, 3, 1), Color(0.72, 0.66, 0.60))
	const N := 26
	for i in N:
		var a: float = i * TAU / N
		var o := Vector3(sin(a), 0, cos(a)) * r
		var gone: bool = i % 7 == 3 or i in [8, 9]
		if a > 0.25 and a < TAU - 0.25:                       # kapı açıklığı
			for turn: float in [0.32, -0.32]:
				_rod(n, o, o.rotated(Vector3.UP, turn) + Vector3.UP * (0.8 if gone else 1.45), 0.014, 0.014, wood)
		if i % 2 == 0 and not gone:
			_rod(n, o + Vector3.UP * 1.45, o * 0.2 + Vector3.UP * 2.42, 0.020, 0.016, wood)
	for h: Array in [[r, 1.45, 0.022], [r * 0.2, 2.42, 0.045]]:
		var t := TorusMesh.new()
		t.inner_radius = h[0] - h[2]
		t.outer_radius = h[0] + h[2]
		t.rings = 40
		t.ring_segments = 8
		n.add_child(_mesh(t, wood, Vector3.UP * h[1], false))
	for d: Array in [[0.6, 0.3, 1.9], [-0.9, 1.0, 0.7], [0.2, -1.1, 2.6]]:      # yere düşenler
		var from := Vector3(d[0], 0.07, d[1])
		_rod(n, from, from + Vector3(sin(d[2]), 0.02, cos(d[2])) * 1.7, 0.019, 0.016, wood)
	var felt := BoxMesh.new()                                  # rüzgârın bıraktığı keçe parçası
	felt.size = Vector3(1.5, 0.05, 1.1)
	var f: MeshInstance3D = _mesh(felt, _mat("kece", Vector3(3, 2, 1), Color(1.05, 0.95, 0.82)), Vector3(-r * 0.93, 0.75, 0.3), false)
	f.rotation = Vector3(0.1, 0.25, 1.25)
	n.add_child(f)


## Oymalı dikili taş: kaba yontulmuş levha, ön yüzü yazılı.
func _stele(at: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation = Vector3(-0.05, yaw, 0.04)
	add_child(n)
	var edge := PackedVector2Array([Vector2(-0.46, -0.25), Vector2(0.47, -0.25), Vector2(0.49, 0.5), Vector2(0.45, 1.2), Vector2(0.43, 1.72), Vector2(0.30, 1.95), Vector2(0.05, 2.06), Vector2(-0.16, 1.98), Vector2(-0.22, 1.86), Vector2(-0.40, 1.74), Vector2(-0.44, 1.1), Vector2(-0.49, 0.45)])
	const DEEP := 0.13
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri: PackedInt32Array = Geometry2D.triangulate_polygon(edge)
	for i in range(0, tri.size(), 3):
		var c: Array = [edge[tri[i]], edge[tri[i + 1]], edge[tri[i + 2]]]
		if (c[1] - c[0]).cross(c[2] - c[0]) > 0.0:             # Godot'ta ön yüz saat yönünde
			c.reverse()
		for p: Vector2 in c:
			face.set_normal(Vector3.BACK)
			face.set_tangent(Plane(1, 0, 0, 1))
			face.set_uv(Vector2(p.x + 0.5, 1.0 - (p.y + 0.02) / 2.1))
			face.add_vertex(Vector3(p.x, p.y, DEEP))
	n.add_child(_mesh(face.commit(), Kit.material("yazit"), Vector3.ZERO, false))
	var side := SurfaceTool.new()
	side.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in edge.size():
		var a: Vector2 = edge[i]
		var b: Vector2 = edge[(i + 1) % edge.size()]
		var out := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		for q: Array in [[a, DEEP], [a, -DEEP], [b, DEEP], [b, DEEP], [a, -DEEP], [b, -DEEP]]:
			side.set_normal(out)
			side.set_tangent(Plane(0, 0, -1, 1))
			side.set_uv(Vector2(q[1], q[0].x + q[0].y))
			side.add_vertex(Vector3(q[0].x, q[0].y, q[1]))
	var rock: StandardMaterial3D = _mat("kaya")
	rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.add_child(_mesh(side.commit(), rock, Vector3.ZERO, false))
	for d: Array in [[-0.55, 0.10, 0.34], [0.52, 0.16, 0.28], [0.12, 0.26, 0.20]]:
		var k: Node3D = Kit.make("yol/kaya_2")
		k.position = Vector3(d[0], -0.02, d[1])
		k.rotation.y = d[0] * 7.0
		k.scale = Vector3.ONE * d[2]
		n.add_child(k)
	return n
