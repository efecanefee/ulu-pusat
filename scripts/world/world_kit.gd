extends RefCounted
## 3D dünyanın parça kutusu: modelleri (assets/world/uygur/*.glb) yükler ve malzemelerini ada göre takar.
## GLB'lerde resim yoktur; bütün modeller aynı kaplamaları paylaşır (assets/world/tex). Böylece ekran kartı belleği az dolar.

const MODELS := "res://assets/world/%s.glb"
const TEX := "res://assets/world/tex/%s.webp"
const LEAF := preload("res://assets/world/shaders/yaprak.gdshader")

## Malzeme adı -> [kaplama, pürüzlülük, çift yüzlü]
const DEFS := {
	"kerpic": ["kerpic", 0.95, false], "ahsap": ["ahsap", 0.8, false], "comlek": ["comlek", 0.55, false],
	"toprak": ["toprak", 0.95, false], "fener": ["fener_kagidi", 0.8, false],
	"kumas_kirmizi": ["kumas_kirmizi", 0.95, true], "kumas_mavi": ["kumas_mavi", 0.95, true], "kumas_krem": ["kumas_krem", 0.95, true],
	"hali_kirmizi": ["hali_kirmizi", 0.95, true], "hali_mavi": ["hali_mavi", 0.95, true],
	"ten_genc": ["ten_genc", 0.62, false], "ten_orta": ["ten_orta", 0.62, false], "ten_yasli": ["ten_yasli", 0.68, false], "ten_kadin": ["ten_kadin", 0.58, false],
	"goz": ["goz", 0.12, false],
	"kurk": ["kurk", 0.95, true], "yele": ["yele", 0.65, true],
	"ipek_kirmizi": ["ipek_kirmizi", 0.6, true], "ipek_mavi": ["ipek_mavi", 0.6, true], "ipek_yesil": ["ipek_yesil", 0.6, true],
	"keten_kahve": ["keten_kahve", 0.95, true], "keten_krem": ["keten_krem", 0.95, true], "yun_koyu": ["yun_koyu", 0.95, true],
	"kumas_kara": ["kumas_kara", 0.95, true], "kece_kara": ["kece_kara", 0.95, true], "kece": ["kece", 0.95, true],
	"altin": ["altin", 0.38, true], "altin_serit": ["altin_serit", 0.6, true], "deri": ["deri", 0.68, true], "zirh": ["zirh", 0.55, true],
	"kaya": ["kaya", 0.95, false], "ot": ["ot", 0.95, true],
	"at_doru": ["at_doru", 0.62, false], "at_toynak": ["at_toynak", 0.7, false], "demir": ["demir", 0.45, true],
}
const HAIR := preload("res://assets/world/shaders/sac.gdshader")
## Saç ve kürk telleri: [kaplama, renk, parlaklık]; _kep = saç dibindeki yumuşak kenarlı katman, _dip = örgü
const STRAND := {
	"sac": ["sac_tel", Color(0.165, 0.115, 0.090), 1.0], "sac_kep": ["sac_kep", Color(0.115, 0.080, 0.064), 0.0], "sac_dip": ["sac_dip", Color(0.185, 0.130, 0.100), 0.8],
	"sac_ak": ["sac_tel", Color(0.80, 0.76, 0.69), 0.45], "sac_ak_kep": ["sac_kep", Color(0.80, 0.74, 0.65), 0.0], "sac_ak_dip": ["sac_dip", Color(0.84, 0.79, 0.71), 0.45],
	"kurk_tel": ["kurk_tel", Color(1, 1, 1), 0.35],
}
## Kaplamasız malzemeler: [renk, pürüzlülük, kabartması ödünç alınan kaplama ("" = düz)]
const PLAIN := {
	"yun_ak": [Color(0.66, 0.60, 0.50), 1.0, "keten_krem"], "yun_kara": [Color(0.10, 0.08, 0.07), 1.0, "keten_krem"],
	"tuy": [Color(0.42, 0.19, 0.08), 0.75, ""], "tuy_kara": [Color(0.045, 0.05, 0.055), 0.45, ""], "tuy_gri": [Color(0.42, 0.44, 0.50), 0.6, ""],
	"ibik": [Color(0.62, 0.05, 0.03), 0.6, ""], "gaga": [Color(0.62, 0.42, 0.14), 0.6, ""], "deri_koyu": [Color(0.07, 0.055, 0.05), 0.6, ""],
	"bag": [Color(0.30, 0.05, 0.04), 0.8, ""], "sarik_ak": [Color(0.72, 0.65, 0.52), 1.0, "keten_krem"], "sarik_kirmizi": [Color(0.42, 0.075, 0.055), 1.0, "keten_krem"],
	"kul": [Color(0.09, 0.08, 0.08), 1.0, ""], "saz": [Color(0.52, 0.38, 0.19), 0.9, ""], "kor": [Color(0.12, 0.03, 0.01), 1.0, ""],
}
const STRANDS := ["yele", "ot"]
const METAL := {"altin": 0.75, "demir": 0.7}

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
	elif STRAND.has(key):
		var hm := ShaderMaterial.new()
		hm.shader = HAIR
		hm.set_shader_parameter("tel", load(TEX % STRAND[key][0]))
		hm.set_shader_parameter("renk", STRAND[key][1])
		hm.set_shader_parameter("parlak", STRAND[key][2])
		m = hm
	else:
		var s := StandardMaterial3D.new()
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if key == "at_goz":
			s.albedo_color = Color(0.03, 0.018, 0.012)
			s.roughness = 0.06
		elif PLAIN.has(key):
			var pl: Array = PLAIN[key]
			s.albedo_color = pl[0]
			s.roughness = pl[1]
			if pl[2] != "" and ResourceLoader.exists(TEX % (pl[2] + "_n")):
				s.normal_enabled = true
				s.normal_texture = load(TEX % (pl[2] + "_n"))
			if key == "kor":
				s.emission_enabled = true
				s.emission = Color(1.0, 0.22, 0.03)
				s.emission_energy_multiplier = 3.0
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
			if METAL.has(key):
				s.metallic = METAL[key]
				s.metallic_specular = 0.5
			if key in STRANDS:
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				s.alpha_scissor_threshold = 0.35
				s.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
				s.alpha_antialiasing_edge = 0.25
			if key.begins_with("ten_"):
				s.subsurf_scatter_enabled = true
				s.subsurf_scatter_strength = 0.18
				s.subsurf_scatter_skin_mode = true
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


## Modeli kurar. Klasörsüz ad = assets/world/uygur; diğerleri "insan/kayra", "at/at" gibi yazılır. solid: "mesh" = birebir çarpışma, "" = çarpışmasız.
## swap: malzeme değişimi, ör. {"ipek_mavi": "ipek_yesil"}; aynı modelden başka kıyafetli insan çıkar.
static func make(name: String, solid: String = "", swap: Dictionary = {}) -> Node3D:
	if not _scenes.has(name):
		_scenes[name] = load(MODELS % (name if "/" in name else "uygur/" + name))
	var n: Node3D = (_scenes[name] as PackedScene).instantiate()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			mi.set_surface_override_material(i, material(_dress(src.resource_name if src else "kerpic", swap)))
		if solid == "mesh":
			mi.create_trimesh_collision()
	return n


static func _dress(mat: String, swap: Dictionary) -> String:
	return swap.get(mat.get_slice(".", 0), mat)


## Kayıtlı malzemeleri bırakır (3D bölümden 2D'ye dönerken bellek boşalsın).
static func clear() -> void:
	_mats.clear()
	_scenes.clear()


## Modelin hareket oynatıcısını bulur ve bütün hareketleri döngüye alır.
static func animations(n: Node3D) -> AnimationPlayer:
	var p: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	for a in p.get_animation_list():
		p.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	return p
