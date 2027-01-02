extends Node3D
## At sürüsü: yakındakiler canlı (otlar, başını kaldırır), uzaktakiler hazır duruşların kopyası. Hepsi eyersiz, donları başka başka.

const Kit := preload("res://scripts/world/world_kit.gd")
const Horse := preload("res://scripts/world/horse_body.gd")
const Graze := preload("res://scripts/world/graze.gd")
## Donlar: [doku, renk çarpanı]
const COATS := [["at_doru", Color.WHITE], ["at_doru", Color(0.62, 0.52, 0.48)], ["at_kula", Color.WHITE], ["at_yagiz", Color.WHITE], ["at_boz", Color(1.05, 0.96, 0.86)], ["at_kir", Color(0.92, 0.85, 0.76)], ["at_doru", Color(1.06, 0.98, 0.90)], ["at_kula", Color(0.78, 0.70, 0.62)]]
const TACK := ["hali_kirmizi", "kece", "deri", "demir", "kumas_kirmizi"]

static var _bare: Dictionary = {}              # eyersiz ağ (iskeletli)
static var _coat: Dictionary = {}


static func coat(i: int) -> StandardMaterial3D:
	if not _coat.has(i):
		var m: StandardMaterial3D = Kit.material("at_doru").duplicate()
		m.albedo_texture = load(Kit.TEX % COATS[i][0])
		m.albedo_color = COATS[i][1]
		_coat[i] = m
	return _coat[i]


static func _none() -> StandardMaterial3D:
	if not _coat.has(-1):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.albedo_color = Color(0, 0, 0, 0)
		_coat[-1] = m
	return _coat[-1]


## Eyeri ve koşumu çıkarır, donu verir.
static func strip(h: Node3D, kind: int, saddled: bool = false) -> void:
	for mi: MeshInstance3D in h.find_children("at_govde", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_name(i) == "at_doru":
				mi.set_surface_override_material(i, coat(kind))
		if saddled:                                                     # Hunlarda üzengi yoktu
			for i in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_name(i) == "demir":
					mi.set_surface_override_material(i, _none())
			return
		if not _bare.has(mi.mesh):
			var out := ArrayMesh.new()
			for i in mi.mesh.get_surface_count():
				if not mi.mesh.surface_get_name(i) in TACK:
					out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(i), [], {}, mi.mesh.surface_get_format(i))
					out.surface_set_name(out.get_surface_count() - 1, mi.mesh.surface_get_name(i))
			_bare[mi.mesh] = out
		var keep: Array = []
		for i in mi.mesh.get_surface_count():
			if not mi.mesh.surface_get_name(i) in TACK:
				keep.append(mi.get_active_material(i))
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, null)
		mi.mesh = _bare[mi.mesh]
		for i in keep.size():
			mi.set_surface_override_material(i, keep[i])


## Canlı at. graze: otlasın mı (1 yer, 0.9 su kıyısı).
func one(at: Vector3, yaw: float, kind: int, graze: float = 1.0, size: float = 1.0, saddled: bool = false) -> Horse:
	var h := Horse.new()
	add_child(h)
	h.build()
	strip(h, kind, saddled)
	h.position = at
	h.rotation.y = yaw
	h.scale = Vector3.ONE * size
	if graze > 0.0:
		var g := Graze.new()
		g.low = graze
		g.down = graze
		h.find_children("*", "Skeleton3D", true, false)[0].add_child(g)
	return h


## Uzak atlar: spots [[yer, yön, don, boy]]. Dört duruş bir kez hazırlanır.
func many(spots: Array) -> void:
	var poses: Array = []
	for k in 4:
		var h: Horse = one(Vector3.ZERO, 0.0, 0, 0.0)
		h.set_process(false)
		h.player.play("yuru" if k == 2 else "dur")
		h.player.seek(0.3 + k * 0.45, true)
		h.player.pause()
		var sk: Skeleton3D = h.find_children("*", "Skeleton3D", true, false)[0]
		var g := Graze.new()
		for p: Array in Graze.PARTS:
			var b: int = sk.find_bone(p[0])
			var par: Basis = sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.orthonormalized()
			sk.set_bone_pose_rotation(b, Quaternion((par.inverse() * Vector3.RIGHT).normalized(), p[1] * 1.25 * [1.0, 0.0, 0.25, 0.88][k]) * sk.get_bone_pose_rotation(b))
		g.free()
		var mi: MeshInstance3D = h.find_children("at_govde", "MeshInstance3D", true, false)[0]
		poses.append([_freeze(mi, sk), range(mi.mesh.get_surface_count()).map(func(i: int) -> Material: return mi.get_active_material(i)), range(mi.mesh.get_surface_count()).map(func(i: int) -> String: return mi.mesh.surface_get_name(i))])
		h.queue_free()
	var groups: Dictionary = {}
	for i in spots.size():
		var key := Vector2i(i % 4, spots[i][2])
		if not groups.has(key):
			groups[key] = []
		groups[key].append(Transform3D(Basis(Vector3.UP, spots[i][1]).scaled(Vector3.ONE * spots[i][3]), spots[i][0]))
	for key: Vector2i in groups:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var mesh: ArrayMesh = poses[key.x][0].duplicate()
		for s in mesh.get_surface_count():
			mesh.surface_set_material(s, coat(key.y) if poses[key.x][2][s] == "at_doru" else poses[key.x][1][s])
		mm.mesh = mesh
		mm.instance_count = groups[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, groups[key][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		add_child(n)


## İskeletin şu anki duruşunu düz ağa işler.
static func _freeze(mi: MeshInstance3D, sk: Skeleton3D) -> ArrayMesh:
	var bones: Array = []
	for i in mi.skin.get_bind_count():
		var b: int = mi.skin.get_bind_bone(i)
		if b < 0:
			b = sk.find_bone(mi.skin.get_bind_name(i))
		bones.append(sk.get_bone_global_pose(b) * mi.skin.get_bind_pose(i))
	var out := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var per: int = ids.size() / v.size()
		for i in v.size():
			var p := Vector3.ZERO
			var q := Vector3.ZERO
			for k in per:
				var f: float = w[i * per + k]
				if f > 0.0:
					var t: Transform3D = bones[ids[i * per + k]]
					p += (t * v[i]) * f
					q += (t.basis * n[i]) * f
			v[i] = p
			n[i] = q.normalized()
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_WEIGHTS] = null
		a[Mesh.ARRAY_BONES] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out
