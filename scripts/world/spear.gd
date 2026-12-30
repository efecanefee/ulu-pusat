extends Node3D
## Nöbetçinin mızrağı: dişbudak sap, bilenmiş çelik uç (sırtlı yaprak biçimi), deri sarım ve al at kılından püskül. Dibi yerde durur.

const Kit := preload("res://scripts/world/world_kit.gd")
var _manes: Array[MeshInstance3D] = []      # sallanan püsküller
var _was: Vector3 = Vector3.INF
var _throw: Vector3
var _swing: Vector3
const EDGE := [[0.0, 0.0125], [0.03, 0.011], [0.055, 0.016], [0.085, 0.029], [0.12, 0.0335], [0.17, 0.030], [0.23, 0.022], [0.29, 0.012], [0.335, 0.004], [0.35, 0.0]]     # [boy, yarı en]


func build(height: float = 1.95) -> void:
	_rod(0.0145, 0.0125, height, height * 0.5, "ahsap")
	_rod(0.013, 0.0165, 0.10, 0.05, "celik")                        # dip demiri
	_rod(0.0175, 0.0125, 0.15, height + 0.045, "celik")             # kovan
	_rod(0.0195, 0.0195, 0.012, height - 0.024, "celik")            # bilezik
	_rod(0.0168, 0.0168, 0.10, height - 0.09, "deri_koyu")          # deri sarım
	_rod(0.0172, 0.0172, 0.17, height * 0.62, "deri_koyu")          # el yeri
	_blade(height + 0.10)
	_tassel(height - 0.032)


## Ortasında sırt olan, iki ağzı ince uç.
func _blade(low: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: float in [1.0, -1.0]:
		for half: float in [1.0, -1.0]:
			for i in EDGE.size() - 1:
				var q: Array[Vector3] = []
				for k: int in [i, i + 1]:
					var y: float = low + EDGE[k][0]
					var w: float = EDGE[k][1]
					var thick: float = lerpf(0.0110, 0.0010, float(EDGE[k][0]) / 0.35)
					q.append(Vector3(0.0, y, face * thick))                      # sırt
					q.append(Vector3(half * w * 0.30, y, face * thick * 0.52))   # oluk
					q.append(Vector3(half * w, y, face * 0.0006))                # ağız
				for tri: Array in [[0, 3, 1], [1, 3, 4], [1, 4, 2], [2, 4, 5]]:
					var a: Vector3 = q[tri[0]]
					var b: Vector3 = q[tri[1]]
					var c: Vector3 = q[tri[2]]
					var n: Vector3 = (c - a).cross(b - a)
					if n.length() < 1e-9:
						continue
					n = n.normalized()
					var order: Array = [a, b, c]
					if n.z * face < 0.0:
						n = -n
						order = [a, c, b]
					for p: Vector3 in order:
						st.set_normal(n)
						st.set_tangent(Plane(0, 1, 0, 1))
						st.set_uv(Vector2(p.x * 10.0, p.y * 10.0))
						st.add_vertex(p)
	_mesh(st.commit(), "celik")


## Püskül: sapın çevresinden sarkan, uçları açılan kıl tutamları.
func _tassel(top: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: int = 0
	const STEPS := 5
	for i in 64:
		var a: float = TAU * i / 64.0 * 5.0 + rng.randf() * 0.3
		var out := Vector3(sin(a), 0.0, cos(a))
		var across := Vector3(cos(a), 0.0, -sin(a))
		var long: float = rng.randf_range(0.11, 0.165)
		var flare: float = rng.randf_range(0.004, 0.021)
		var wide: float = rng.randf_range(0.009, 0.015)
		var col: int = rng.randi() % 8
		for k in STEPS + 1:
			var t: float = float(k) / STEPS
			var p: Vector3 = Vector3(0, top - long * t, 0) + out * (0.0155 + 0.008 * sin(PI * minf(1.0, t * 2.2)) * (1.0 - t) + flare * t * t) + across * 0.006 * sin(t * 4.0 + i)
			for side: float in [-1.0, 1.0]:
				st.set_normal((out + across * side * 0.4).normalized())
				st.set_tangent(Plane(across, 1))
				st.set_uv(Vector2((col + 0.5 + side * 0.47) / 8.0, t))
				st.add_vertex(p + across * side * wide * 0.5 * (1.0 - 0.35 * t))
			if k > 0:
				var q: int = base + k * 2
				for j: int in [q - 2, q - 1, q + 1, q - 2, q + 1, q]:
					st.add_index(j)
		base += (STEPS + 1) * 2
	var mi: MeshInstance3D = _mesh(st.commit(), "puskul")
	_manes.append(mi)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _mesh(mesh: Mesh, mat: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Kit.material(mat)
	add_child(mi)
	return mi


func _rod(low: float, top: float, tall: float, mid: float, mat: String) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = low
	c.top_radius = top
	c.height = tall
	c.radial_segments = 14
	c.rings = 1
	_mesh(c, mat).position.y = mid


## Taşınırken püskül geride kalır, durunca ileri savrulup yerine oturur (yaylı).
func _process(delta: float) -> void:
	if _manes.is_empty() or delta <= 0.0:
		return
	if _was == Vector3.INF or _was.distance_to(global_position) > 1.0:
		_was = global_position
	var v: Vector3 = (global_position - _was) / delta
	_was = global_position
	var d: float = minf(delta, 0.04)
	_swing += ((-v * 0.45 - _throw) * 55.0 - _swing * 4.5) * d
	_throw = (_throw + _swing * d).limit_length(1.3)
	for m in _manes:
		m.set_instance_shader_parameter("savrul", _throw)


## Mızrağı bileğin tuttuğu yere, dik olarak koyar. me: mızrağı taşıyan kişinin kökü (mızrak onun çocuğu). Her karede çağrılabilir;
## asıl yerleştirme iskelet güncellenince yapılır, çünkü soft_motion.gd kolu ancak o sırada yerine koyar.
func follow(sk: Skeleton3D, me: Node3D) -> void:
	if not sk.skeleton_updated.is_connected(_place):
		sk.set_meta("dolu_R", true)
		sk.skeleton_updated.connect(_place.bind(sk, me))


func _place(sk: Skeleton3D, me: Node3D) -> void:
	if not me.is_inside_tree():
		return
	var t: Transform3D = me.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("wrist_R"))
	var rest: Vector3 = sk.get_bone_global_rest(sk.find_bone("wrist_R")).origin - sk.get_bone_global_rest(sk.find_bone("lowerarm01_R")).origin
	var hand: Vector3 = t * (rest.normalized() * 0.075)
	position = Vector3(hand.x, 0.0, hand.z)
