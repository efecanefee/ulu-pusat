extends Node3D
## Yakındaki Bezier otlar: oyuncunun çevresinde 3 metrelik öbekler. Uzakta öbekler yere iner, yerini kart otlar alır.
## Düşük görüntü kalitesinde kapalıdır.

const BLADES := 64
const PARTS := 4

static var _tuft: ArrayMesh


static func tuft() -> ArrayMesh:
	if _tuft:
		return _tuft
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: int = 0
	for i in BLADES:
		var r: float = 0.42 * pow(rng.randf(), 0.8)
		var a: float = rng.randf() * TAU
		var c := Color(rng.randf(), clampf(1.0 - r * 1.5 + rng.randf_range(-0.25, 0.25), 0.0, 1.0), rng.randf(), rng.randf())
		for k in PARTS + 1:
			var t: float = float(k) / PARTS
			for s: float in [0.0, 1.0]:
				st.set_color(c)
				st.set_uv(Vector2(s, t))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(cos(a) * r, t * 0.6, sin(a) * r))
			if k > 0:
				var q: int = base + k * 2
				for j: int in [q - 2, q - 1, q + 1, q - 2, q + 1, q]:
					st.add_index(j)
		base += (PARTS + 1) * 2
	_tuft = st.commit()
	_tuft.custom_aabb = AABB(Vector3(-1.1, -0.1, -1.1), Vector3(2.2, 1.0, 2.2))
	return _tuft


## spots: Transform3D listesi (öbeğin kökü). cell: çizim parçasının boyu.
func build(spots: Array, cell: float = 40.0) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/bozkir_otu.gdshader")
	var groups: Dictionary = {}
	for t: Transform3D in spots:
		var g := Vector2i(int(floorf(t.origin.x / cell)), int(floorf(t.origin.z / cell)))
		if not groups.has(g):
			groups[g] = []
		groups[g].append(t)
	for g: Vector2i in groups:
		var mid := Vector3((g.x + 0.5) * cell, groups[g][0].origin.y, (g.y + 0.5) * cell)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tuft()
		mm.instance_count = groups[g].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(groups[g][i].basis, groups[g][i].origin - mid))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.position = mid
		n.material_override = m
		n.visibility_range_end = 34.0 + cell * 0.75
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
