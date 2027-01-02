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
	"kurk": ["kurk", 0.95, true], "yele": ["yele", 0.65, true],
	"ipek_kirmizi": ["ipek_kirmizi", 0.6, true], "ipek_mavi": ["ipek_mavi", 0.6, true], "ipek_yesil": ["ipek_yesil", 0.6, true],
	"keten_kahve": ["keten_kahve", 0.95, true], "keten_krem": ["keten_krem", 0.95, true], "yun_koyu": ["yun_koyu", 0.95, true],
	"kumas_kara": ["kumas_kara", 0.95, true], "kece_kara": ["kece_kara", 0.95, true], "kece": ["kece", 0.95, true],
	"altin": ["altin", 0.38, true], "altin_serit": ["altin_serit", 0.6, true], "deri": ["deri", 0.68, true], "zirh": ["zirh", 0.55, true],
	"keten_kizil": ["keten_kizil", 0.92, true], "keten_boz": ["keten_boz", 0.95, true], "deri_onluk": ["deri_onluk", 0.62, true], "ten_demirci": ["ten_demirci", 0.62, false],
	"ipek_tuccar": ["ipek_tuccar", 0.58, true], "yaka_tuccar": ["yaka_tuccar", 0.62, true], "kece_mavi": ["kece_mavi", 0.97, true],
	"ipek_al": ["ipek_al", 0.6, true], "ipek_cimen": ["ipek_cimen", 0.6, true],
	"serit_katip": ["serit_katip", 0.6, true], "serit_fenerci": ["serit_fenerci", 0.6, true], "serit_ic": ["serit_ic", 0.7, true],
	"pul_al": ["pul_al", 0.45, true], "pul_demir": ["pul_demir", 0.48, true], "kapitone": ["kapitone", 0.95, true], "ipek_lacivert": ["ipek_lacivert", 0.6, true], "pul_tunc": ["pul_tunc", 0.42, true],
	"arslan": ["arslan", 0.34, true], "pelerin_al": ["keten_kizil", 0.9, true],
	"serit_kadin": ["serit_kadin", 0.6, true], "serit_nine": ["serit_nine", 0.95, true], "ipek_gok": ["ipek_gok", 0.6, true],
	"bork_katip": ["bork_katip", 0.95, true], "taki": ["taki", 0.4, true],
	"kece_umay": ["kece_umay", 0.95, true], "serit_umay": ["serit_umay", 0.95, true], "gumus": ["gumus", 0.36, true], "deri_kizil": ["deri_kizil", 0.6, true],
	"keten_koyu": ["keten_koyu", 0.95, true], "kurk_koyu": ["kurk_koyu", 0.95, true], "yun_kayra": ["yun_kayra", 0.95, true], "gogusluk": ["gogusluk", 0.55, true],
	"kaya": ["kaya", 0.95, false], "yazit": ["yazit", 0.95, false], "tas": ["tas", 0.95, false], "tugla": ["tugla", 0.92, false], "ot": ["ot", 0.95, true],
	"at_doru": ["at_doru", 0.62, false], "at_toynak": ["at_toynak", 0.7, false], "demir": ["demir", 0.45, true],
}
const HAIR := preload("res://assets/world/shaders/sac.gdshader")
const HAIR_TIPS := preload("res://assets/world/shaders/sac_uc.gdshader")
const HAIR_MASS := preload("res://assets/world/shaders/sac_kabuk.gdshader")
const MANE := preload("res://assets/world/shaders/yele.gdshader")
const EYE := preload("res://assets/world/shaders/goz.gdshader")
## Saç ve kürk telleri: [kaplama, renk, parlaklık]; _kep = saç dibindeki yumuşak kenarlı katman, _dip = örgü
const STRAND := {
	"sac": ["sac_tel", Color(0.115, 0.085, 0.072), 1.0], "sac_kep": ["sac_kep", Color(0.085, 0.062, 0.052), 0.0], "sac_dip": ["sac_dip", Color(0.125, 0.092, 0.078), 0.8],
	"sac_yumusak": ["sac_tel", Color(0.170, 0.124, 0.100), 0.80], "sac_yumusak_kep": ["sac_kep", Color(0.115, 0.083, 0.068), 0.0],
	"kirpik_sakal": ["sac_dip", Color(0.165, 0.110, 0.082), 0.8], "kirpik_sac": ["sac_dip", Color(0.125, 0.090, 0.072), 0.6],
	"puskul": ["sac_tel", Color(0.50, 0.045, 0.035), 0.7],
	"sac_ak": ["sac_tel", Color(0.80, 0.76, 0.69), 0.45], "sac_ak_kep": ["sac_kep", Color(0.80, 0.74, 0.65), 0.0], "sac_ak_dip": ["sac_dip", Color(0.84, 0.79, 0.71), 0.45],
	"sac_kir": ["sac_tel", Color(0.70, 0.69, 0.67), 0.45], "sac_kir_kep": ["sac_kep", Color(0.58, 0.56, 0.54), 0.0], "sac_kir_dip": ["sac_dip", Color(0.70, 0.69, 0.67), 0.45],
	"sac_sari": ["sac_tel", Color(0.56, 0.43, 0.27), 0.8], "sac_sari_kep": ["sac_kep", Color(0.40, 0.30, 0.18), 0.0], "sac_sari_dip": ["sac_dip", Color(0.53, 0.405, 0.25), 0.7],
	"sac_kizil": ["sac_tel", Color(0.27, 0.12, 0.065), 0.9], "sac_kizil_kep": ["sac_kep", Color(0.19, 0.085, 0.05), 0.0], "sac_kizil_dip": ["sac_dip", Color(0.25, 0.11, 0.06), 0.8],
	"sac_kumral_dip": ["sac_dip", Color(0.25, 0.178, 0.135), 0.8],
	"kurk_tel_boz": ["kurk_tel", Color(0.42, 0.50, 0.60), 0.35],
	"kurk_tel": ["kurk_tel", Color(0.62, 0.62, 0.64), 0.35], "kirpik": ["sac_dip", Color(0.03, 0.02, 0.018), 0.2], "kirpik_kas": ["sac_dip", Color(0.10, 0.07, 0.055), 0.2], "kirpik_ak": ["sac_dip", Color(0.75, 0.72, 0.66), 0.2],
}
## Kaplamasız malzemeler: [renk, pürüzlülük, kabartması ödünç alınan kaplama ("" = düz)]
const PLAIN := {
	"yun_ak": [Color(0.66, 0.60, 0.50), 1.0, "keten_krem"], "yun_kara": [Color(0.10, 0.08, 0.07), 1.0, "keten_krem"],
	"tuy": [Color(0.42, 0.19, 0.08), 0.75, ""], "tuy_kara": [Color(0.045, 0.05, 0.055), 0.45, ""], "tuy_gri": [Color(0.42, 0.44, 0.50), 0.6, ""],
	"ibik": [Color(0.62, 0.05, 0.03), 0.6, ""], "gaga": [Color(0.62, 0.42, 0.14), 0.6, ""], "deri_koyu": [Color(0.07, 0.055, 0.05), 0.6, ""],
	"bag": [Color(0.30, 0.05, 0.04), 0.8, ""], "sarik_ak": [Color(0.72, 0.65, 0.52), 1.0, "keten_krem"], "sarik_kirmizi": [Color(0.42, 0.075, 0.055), 1.0, "keten_krem"],
	"kul": [Color(0.09, 0.08, 0.08), 1.0, ""], "saz": [Color(0.52, 0.38, 0.19), 0.9, ""], "kor": [Color(0.12, 0.03, 0.01), 1.0, ""],
}
const SHADE_FAR := 16.0          # bundan uzaktaki insanın gölgesi seçilmez
const HAIR_FAR := 6.0            # bu uzaklıktan (m) sonra saç ve kürk seyrek çizilir
const STRANDS := ["ot"]
const METAL := {"altin": 0.75, "demir": 0.7, "taki": 0.35, "gumus": 0.7, "arslan": 0.75, "pul_demir": 0.5, "pul_tunc": 0.55}

static var _mats: Dictionary = {}
static var _scenes: Dictionary = {}


static func material(name: String) -> Material:
	var key: String = name.get_slice(".", 0)
	if _mats.has(key):
		return _mats[key]
	var m: Material
	if key == "golge":                                 # görünmez, yalnızca gölge düşürür
		var gm := StandardMaterial3D.new()
		gm.cull_mode = BaseMaterial3D.CULL_DISABLED
		m = gm
	elif key == "yaprak":
		var sm := ShaderMaterial.new()
		sm.shader = LEAF
		sm.set_shader_parameter("tex", load(TEX % "yaprak"))
		sm.set_shader_parameter("kabartma", load(TEX % "yaprak_n"))
		m = sm
	elif key == "yele":
		var ym := ShaderMaterial.new()
		ym.shader = MANE
		ym.set_shader_parameter("doku", load(TEX % "yele"))
		ym.set_shader_parameter("kabartma", load(TEX % "yele_n"))
		m = ym
	elif key.begins_with("sac_kabuk_"):                 # görselden gelen saçın kütlesi
		var km := ShaderMaterial.new()
		km.shader = HAIR_MASS
		km.set_shader_parameter("foto", load(TEX % key.replace("sac_kabuk_", "tel_")))
		if key == "sac_kabuk_inal":                     # kısa ve mat saç
			km.set_shader_parameter("parlak", 0.25)
			km.set_shader_parameter("guc", 0.50)
		m = km
	elif "_foto_" in key:                               # aynı saçın telleri: renk görselden
		m = _photo_hair(key)
	elif STRAND.has(key):
		var hm := ShaderMaterial.new()
		hm.shader = HAIR_TIPS if key.begins_with("kirpik") else HAIR
		hm.set_shader_parameter("tel", load(TEX % STRAND[key][0]))
		hm.set_shader_parameter("renk", STRAND[key][1])
		hm.set_shader_parameter("parlak", STRAND[key][2])
		hm.set_shader_parameter("uclu", STRAND[key][0] != "sac_dip")
		hm.set_shader_parameter("kokten", STRAND[key][0] == "sac_tel")
		hm.set_shader_parameter("cizgi", key.begins_with("kirpik"))
		hm.set_shader_parameter("uc", 0.55 if STRAND[key][0] == "kurk_tel" else 0.90)
		if key == "puskul":
			hm.set_shader_parameter("salin", 1.0)            # mızrak püskülü ve tuğ sallanır
		if key.ends_with("_kep"):
			hm.set_shader_parameter("esik", 0.985)          # saç çizgisi bütünüyle yumuşak geçişte
		if not key.begins_with("kirpik") and not key.ends_with("_dip"):
			var tips := ShaderMaterial.new()          # yumuşak uçlar ayrı geçişte
			tips.shader = HAIR_TIPS
			for u in ["tel", "renk", "parlak", "kokten", "uc", "salin"]:
				tips.set_shader_parameter(u, hm.get_shader_parameter(u))
			tips.render_priority = -1 if key.ends_with("_kep") else 0
			hm.next_pass = tips
		m = hm
	elif key.begins_with("goz"):
		var em := ShaderMaterial.new()
		em.shader = EYE
		if key == "goz_ela":
			em.set_shader_parameter("iris_boy", 0.41)
			em.set_shader_parameter("iris_ic", Color(0.21, 0.145, 0.07))
			em.set_shader_parameter("iris_dis", Color(0.095, 0.075, 0.042))
			em.set_shader_parameter("ak", Color(0.43, 0.38, 0.35))
		m = em
	elif key.begins_with("yuz_"):
		m = _face(key)
	elif key.ends_with("_kat"):
		m = _folds(key.trim_suffix("_kat"))
	elif key == "celik":
		m = _steel()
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
			if key != "kor":                      # dokusu olmayanlar da üç yönden sarılan ince bir doku ve kabartma alır
				var woven: bool = pl[2] != ""
				s.albedo_color = Color(pl[0].r * 1.3, pl[0].g * 1.3, pl[0].b * 1.3) if woven else Color(pl[0].r * 1.9, pl[0].g * 1.9, pl[0].b * 1.9)
				s.albedo_texture = load(TEX % ("dokuma" if woven else "sac_dip"))
				s.normal_enabled = true
				s.normal_texture = load(TEX % ("keten_krem_n" if woven else "sac_dip_n"))
				s.normal_scale = 0.8
				s.uv1_triplanar = not key.begins_with("sarik")
				if s.uv1_triplanar:
					s.uv1_scale = Vector3.ONE * (3.0 if woven else 6.0)
			if key == "deri_koyu":                # koyu deri, derinin kendi dokusunu taşır
				s.albedo_texture = load(TEX % "deri")
				s.normal_texture = load(TEX % "deri_n")
				s.albedo_color = Color(0.40, 0.36, 0.35)
				s.uv1_triplanar = false
				_wear(s, load(TEX % "deri_o"), false)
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
			if ResourceLoader.exists(TEX % (d[0] + "_o")):
				_wear(s, load(TEX % (d[0] + "_o")), METAL.has(key))
			if key in STRANDS:
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				s.alpha_scissor_threshold = 0.35
				s.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
				s.alpha_antialiasing_edge = 0.25
			if key.begins_with("ten_"):
				_skin(s)
			if key.begins_with("ipek") or key == "ot":
				s.backlight_enabled = true                          # ince kumaş ve ot arkadan ışık geçirir
				s.backlight = Color(0.18, 0.15, 0.10)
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


## Rengini Efecan'ın görselinden alan saç teli (kaynak/insan/kisi/foto_sac.py).
static func _photo_hair(key: String) -> ShaderMaterial:
	var fine: bool = key.begins_with("kirpik")
	var h: ShaderMaterial = material("kirpik_sac" if fine else "sac_yumusak").duplicate()
	h.set_shader_parameter("foto", load(TEX % ("tel_" + key.get_slice("_foto_", 1))))
	h.set_shader_parameter("fotolu", true)
	h.set_shader_parameter("renk", Color(0.86, 0.88, 0.90) if fine else Color(0.72, 0.74, 0.76))
	if h.next_pass:
		var tips: ShaderMaterial = h.next_pass.duplicate()
		for u in ["foto", "fotolu", "renk"]:
			tips.set_shader_parameter(u, h.get_shader_parameter(u))
		h.next_pass = tips
	return h


## Aşınma haritası (kaynak/insan/tex_kat.py): çukurlarda kir ve gölge, sırtlarda cilalı parlaklık. R gölge, G pürüzlülük, B maden.
static func _wear(s: StandardMaterial3D, orm: Texture2D, metal: bool) -> void:
	s.roughness = 1.0
	s.roughness_texture = orm
	s.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	s.ao_enabled = true
	s.ao_texture = orm
	s.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	s.ao_light_affect = 0.35
	if metal:
		s.metallic = 1.0
		s.metallic_texture = orm
		s.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE


## Kıvrımlı kumaş: dokumanın üstüne bütün giysiyi saran kabartma ve gölge haritası (ikinci uv) biner.
static func _folds(base: String) -> Material:
	var s: StandardMaterial3D = material(base).duplicate()
	s.detail_enabled = true
	s.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	s.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	s.detail_albedo = load(TEX % "kat")
	s.detail_normal = load(TEX % "kat_n")
	return s


## Bilenmiş mızrak ucu.
static func _steel() -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.60, 0.61, 0.63)
	s.metallic = 0.95
	s.roughness = 0.27
	s.anisotropy_enabled = true
	s.anisotropy = 0.5
	return s


## Başın kendi kaplaması: renk, kabartma ve (gölge + parlaklık) haritası. tools dışında kaynak/insan/yuz.py üretir.
static func _face(key: String) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	s.albedo_texture = load(TEX % key)
	s.normal_enabled = true
	s.normal_texture = load(TEX % (key + "_n"))
	var orm: Texture2D = load(TEX % (key + "_o"))
	s.ao_enabled = true
	s.ao_texture = orm
	s.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	s.ao_light_affect = 0.25
	s.roughness_texture = orm
	s.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	s.metallic_specular = 0.42
	_skin(s)
	return s


static func _skin(s: StandardMaterial3D) -> void:
	s.subsurf_scatter_enabled = true
	s.subsurf_scatter_strength = 0.32
	s.subsurf_scatter_skin_mode = true
	s.subsurf_scatter_transmittance_enabled = true      # kulak, burun ucu arkadan ışıkta kızarır
	s.subsurf_scatter_transmittance_color = Color(0.95, 0.24, 0.12)
	s.subsurf_scatter_transmittance_depth = 0.035
	s.subsurf_scatter_transmittance_boost = 0.15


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
		if name == "zemin":                                # zemin kendine gölge düşürmez
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.name == "golge":                             # insanın bütün gölgesi: on kumaş yerine tek sade parça
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			mi.visibility_range_end = SHADE_FAR
			mi.visibility_range_end_margin = 0.5
		elif (mi.name == "govde" or mi.name == "yuz") and n.find_child("golge", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.name == "tel" or mi.name == "yuztel" or mi.name == "teluzak":       # saç, kürk, göz: gölge hesabına girmez, uzakta seyrek hâli çizilir
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mi.name != "teluzak":
				mi.visibility_range_end = HAIR_FAR
				mi.visibility_range_end_margin = 0.4
			else:
				mi.visibility_range_begin = HAIR_FAR
				mi.visibility_range_begin_margin = 0.4
	return n


static func _dress(mat: String, swap: Dictionary) -> String:
	return swap.get(mat.get_slice(".", 0), mat)


## Kıvılcım ve toz için yuvarlak, kenarı yumuşak nokta.
static func soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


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
