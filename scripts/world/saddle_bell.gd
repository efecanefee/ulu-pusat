extends Node3D
## Serhan'ın çalmayan kervan çanı: eyere deri kayışla asılı tunç çan, ağzından taşan keçe.

const Kit := preload("res://scripts/world/world_kit.gd")
const SEAT := Vector3(0.30, 1.06, 0.33)             # atın sol yanı, eyer kaşının altı


## Çanı atın eyerine asar; atla birlikte sallanır.
func hang(horse: Node3D) -> void:
	var skel: Skeleton3D = horse.get_child(0).find_children("*", "Skeleton3D", true, false)[0]
	var at := BoneAttachment3D.new()
	at.bone_name = "spine_004"
	skel.add_child(at)
	at.add_child(self)
	transform = skel.get_bone_global_rest(skel.find_bone("spine_004")).affine_inverse() * Transform3D(Basis(Vector3.BACK, 0.10), SEAT)
	_build()


func _build() -> void:
	_turn([[0.0, 0.0], [0.020, -0.002], [0.036, -0.012], [0.045, -0.035], [0.050, -0.080], [0.060, -0.115], [0.070, -0.135], [0.066, -0.137], [0.055, -0.112]], "tunc")
	_turn([[0.056, -0.112], [0.060, -0.140], [0.048, -0.158], [0.022, -0.166], [0.0, -0.168]], "yun_kayra")      # keçe dolgu
	var ring := TorusMesh.new()
	ring.inner_radius = 0.010
	ring.outer_radius = 0.018
	_part(ring, "tunc", Vector3(0, 0.012, 0), Vector3(90, 0, 0))
	var strap := BoxMesh.new()
	strap.size = Vector3(0.006, 0.17, 0.022)
	_part(strap, "deri", Vector3(-0.012, 0.095, 0), Vector3(0, 0, 8))


func _part(mesh: Mesh, mat: String, pos: Vector3, deg: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _bronze() if mat == "tunc" else Kit.material(mat)
	mi.position = pos
	mi.rotation_degrees = deg
	add_child(mi)


## [yarıçap, yükseklik] noktalarını dikey eksen çevresinde döndürür.
func _turn(line: Array, mat: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 20
	for i in line.size():
		for k in N + 1:
			var a: float = TAU * k / N
			st.set_uv(Vector2(float(k) / N, float(i) / line.size()))
			st.add_vertex(Vector3(cos(a) * line[i][0], line[i][1], sin(a) * line[i][0]))
	for i in line.size() - 1:
		for k in N:
			var p: int = i * (N + 1) + k
			for j: int in [p, p + N + 1, p + 1, p + 1, p + N + 1, p + N + 2]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	_part(st.commit(), mat, Vector3.ZERO, Vector3.ZERO)


## Eskimiş tunç: altının kararmışı.
func _bronze() -> StandardMaterial3D:
	var m: StandardMaterial3D = Kit.material("altin").duplicate()
	m.albedo_color = Color(0.62, 0.50, 0.36)
	m.roughness = 0.5
	return m
