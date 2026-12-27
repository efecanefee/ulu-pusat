extends RefCounted
## 3D dünyanın parça kutusu: modelleri (assets/world/uygur/*.glb) yükler ve malzemelerini ada göre takar.
## GLB'lerde resim yoktur; bütün modeller aynı kaplamaları paylaşır (assets/world/tex). Böylece ekran kartı belleği az dolar.

const MODELS := "res://assets/world/uygur/%s.glb"
const TEX := "res://assets/world/tex/%s.webp"
const LEAF := preload("res://assets/world/shaders/yaprak.gdshader")

## Malzeme adı -> [kaplama, pürüzlülük, çift yüzlü]
const DEFS := {
	"kerpic": ["kerpic", 0.95, false], "ahsap": ["ahsap", 0.8, false], "comlek": ["comlek", 0.55, false],
	"toprak": ["toprak", 0.95, false], "fener": ["fener_kagidi", 0.8, false],
	"kumas_kirmizi": ["kumas_kirmizi", 0.95, true], "kumas_mavi": ["kumas_mavi", 0.95, true], "kumas_krem": ["kumas_krem", 0.95, true],
	"hali_kirmizi": ["hali_kirmizi", 0.95, true], "hali_mavi": ["hali_mavi", 0.95, true],
	"sac": ["ahsap", 0.9, false], "kaftan": ["kumas_kirmizi", 0.95, true],
}

static var _mats: Dictionary = {}
static var _scenes: Dictionary = {}


static func material(name: String) -> Material:
	var key: String = name.get_slice(".", 0)
	if _mats.has(key):
		return _mats[key]
	var m: Material
	if key == "yaprak":
		var sm := ShaderMaterial.new()
		sm.shader = LEAF
		sm.set_shader_parameter("tex", load(TEX % "yaprak"))
		m = sm
	else:
		var s := StandardMaterial3D.new()
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if key == "ten":
			s.albedo_color = Color(0.72, 0.49, 0.35)
			s.roughness = 0.75
		elif DEFS.has(key):
			var d: Array = DEFS[key]
			s.albedo_texture = load(TEX % d[0])
			s.roughness = d[1]
			s.metallic_specular = 0.3
			if d[2]:
				s.cull_mode = BaseMaterial3D.CULL_DISABLED
			if ResourceLoader.exists(TEX % (d[0] + "_n")):
				s.normal_enabled = true
				s.normal_texture = load(TEX % (d[0] + "_n"))
			if key == "fener":
				s.emission_enabled = true
				s.emission_texture = s.albedo_texture
				s.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				s.emission = Color(1.0, 0.82, 0.6)
				s.emission_energy_multiplier = 2.6
		else:
			push_warning("Bilinmeyen malzeme: " + key)
		m = s
	_mats[key] = m
	return m


## Modeli kurar. solid: "mesh" = birebir çarpışma, "" = çarpışmasız.
static func make(name: String, solid: String = "") -> Node3D:
	if not _scenes.has(name):
		_scenes[name] = load(MODELS % name)
	var n: Node3D = (_scenes[name] as PackedScene).instantiate()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			mi.set_surface_override_material(i, material(src.resource_name if src else "kerpic"))
		if solid == "mesh":
			mi.create_trimesh_collision()
	return n


## Kayıtlı malzemeleri bırakır (3D bölümden 2D'ye dönerken bellek boşalsın).
static func clear() -> void:
	_mats.clear()
	_scenes.clear()
