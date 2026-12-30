extends "res://scripts/world/opening/opening_scene.gd"
## 3. Ozan anlatır: tepede oturan ozan arkadan görünür (sakalı, eli, yüzü görünmez); aşağıda oba, kuzeyde Demir Ordu.


func build() -> void:
	sky(Color(0.16, 0.26, 0.46), Color(0.78, 0.54, 0.42), Color(1.0, 0.66, 0.32), Vector3(-0.80, 0.16, -0.58), Color(1.0, 0.68, 0.38), 2.4, Color(0.66, 0.54, 0.54), 0.45)
	fog(Color(0.88, 0.58, 0.38), 0.0035)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 80
	for j in n + 1:
		for i in n + 1:
			var u: float = i / float(n) * 2.0 - 1.0
			var x: float = 260.0 * u * absf(u)
			var z: float = 14.0 - 330.0 * pow(j / float(n), 1.8)
			st.set_uv(Vector2(x, z) * 0.14)
			st.add_vertex(Vector3(x, _height(x, z), z))
	for j in n:
		for i in n:
			var a: int = j * (n + 1) + i
			for q in [a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	_mesh(st.commit(), _mat("toprak", Vector3.ONE, Color(1.0, 1.05, 0.62)), Vector3.ZERO)
	var bard := Node3D.new()
	add_child(bard)
	var fur: StandardMaterial3D = _mat("kurk_koyu", Vector3(3, 2, 1))
	for p in [[0.52, 0.42, 0.0], [0.40, 0.44, 0.34], [0.27, 0.30, 0.66]]:      # kürke sarılı, oturan gövde
		var s := SphereMesh.new()
		s.radius = p[0]
		s.height = p[1] * 2.0
		bard.add_child(_mesh(s, fur, Vector3(0, p[2] + 0.25, 0), false))
	var cap := SphereMesh.new()
	cap.radius = 0.16
	cap.height = 0.36
	bard.add_child(_mesh(cap, _mat("kece_kara"), Vector3(0, 1.22, -0.03), false))
	_rod(bard, Vector3(-0.35, 0.72, -0.35), Vector3(-0.85, 1.28, -0.42), 0.022, 0.016, _mat("ahsap"))
	for i in 7:                                      # yedi boyun obaları
		var a: float = -0.9 + i * 0.27
		for k in 5:
			var p := Vector3(sin(a) * (62.0 + k * 5.0 + i % 3 * 7.0), 0, -cos(a) * (62.0 + k * 6.0))
			_yurt(p + Vector3(k % 2 * 6.0, 0, 0), 2.8)
			get_child(-1).position.y = _height(p.x, p.z)
	var iron: StandardMaterial3D = plain(Color(0.015, 0.015, 0.02), 0.6)
	var mm := MultiMesh.new()                        # Demir Ordu: ufukta kara sıra
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := BoxMesh.new()
	q.size = Vector3(0.8, 2.4, 0.8)
	q.material = iron
	mm.mesh = q
	mm.instance_count = 420
	for i in 420:
		var x: float = 45.0 + (i % 60) * 1.9
		var z: float = -205.0 - floorf(i / 60.0) * 4.0
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, _height(x, z) + 1.1, z)))
	var army := MultiMeshInstance3D.new()
	army.multimesh = mm
	add_child(army)
	for i in 4:
		smoke(Vector3(60 + i * 26, 14, -225), 34.0, Color(0.03, 0.03, 0.045, 0.5), 2.0, 14)
	sound("ruzgar", -16.0)


func _height(x: float, z: float) -> float:
	var hill: float = 9.0 * exp(-(x * x + z * z) / 420.0)
	return hill - 9.0 + smoothstep(50.0, 200.0, absf(x)) * 3.0 * sin(x * 0.04) * cos(z * 0.03)


func play() -> void:
	music("hikaye")
	d.hud.fade(0.0, 2.0)
	for i in steps.size():
		await tell(i)
		await wait(0.35)
	await fade(1.0, 1.2)


func live(_dt: float) -> void:
	var k: float = smoothstep(0.0, 34.0, t)
	shot(Vector3(1.5 - k * 0.9, 1.75 + k * 1.0, 4.6 - k * 1.8), Vector3(1.2 + k * 3.0, 0.9 - k * 1.6, -8.0), 48.0)
