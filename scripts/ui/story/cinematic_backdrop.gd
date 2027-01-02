extends Control
## Hikâye ekranının sinematik arka planı:
##   - Görsel (assets/story/<ad>.png|jpg) tüm ekranı kaplar ve çok yavaş yakınlaşıp yana kayar (Ken Burns).
##   - Görsel yoksa story_art.gd ile kodla çizilen sahne gösterilir.
##   - Üstte havada süzülen kıvılcımlar ve ince bozkır tozu (GPUParticles2D).
##   - Altta yazının okunması için koyulaşan gölge.
## set_art("baskam") ile görsel değiştirilir; aynı görsel sürerken hareket kesilmez.

const StoryArt := preload("res://scripts/ui/story_art.gd")

## Ken Burns: bir görsel bu sürede bu kadar yakınlaşır ve kayar.
const KB_TIME := 24.0
const KB_ZOOM := 1.09
const KB_PAN := 46.0

var art_info: Dictionary = {}
var _art_id: String = "-"
var _picture: TextureRect
var _code_art: Control
var _shade: TextureRect
var _embers: GPUParticles2D
var _dust: GPUParticles2D
var _kb: Tween
var _pan_dir: float = 1.0
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(1920, 1080)
	clip_contents = true
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.035, 0.04)
	bg.size = size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_code_art = Control.new()
	_code_art.size = Vector2(1920, 650)
	_code_art.clip_contents = true
	_code_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_code_art.draw.connect(func() -> void:
		StoryArt.draw_scene(_code_art, _art_id, Rect2(Vector2.ZERO, _code_art.size), _time, art_info))
	add_child(_code_art)

	_picture = TextureRect.new()
	_picture.size = Vector2(1920, 1080)
	_picture.pivot_offset = Vector2(960, 420)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.visible = false
	add_child(_picture)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 0.7, 1.0])
	grad.colors = PackedColorArray([Color(0, 0, 0, 0.18), Color(0, 0, 0, 0.05), Color(0.02, 0.015, 0.01, 0.6),
		Color(0.02, 0.015, 0.01, 0.9)])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0, 0)
	gtex.fill_to = Vector2(0, 1)
	gtex.width = 4
	gtex.height = 256
	_shade = TextureRect.new()
	_shade.texture = gtex
	_shade.size = Vector2(1920, 1080)
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	_embers = _make_particles(true)
	_dust = _make_particles(false)


## Kıvılcım (true): aşağıdan yükselen sıcak noktalar. Toz (false): yatay süzülen soluk zerreler.
func _make_particles(embers: bool) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	var m := ParticleProcessMaterial.new()
	m.particle_flag_disable_z = true
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	if embers:
		p.amount = 46
		p.lifetime = 7.0
		p.position = Vector2(960, 1110)
		m.emission_box_extents = Vector3(1000, 20, 1)
		m.direction = Vector3(0.15, -1, 0)
		m.spread = 18.0
		m.initial_velocity_min = 35.0
		m.initial_velocity_max = 80.0
		m.gravity = Vector3(6, -4, 0)
		m.scale_min = 1.6
		m.scale_max = 3.4
		m.turbulence_enabled = true
		m.turbulence_noise_strength = 2.0
		m.turbulence_noise_scale = 3.0
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 0.6, 0.2, 0), Color(1, 0.72, 0.3, 0.9), Color(1, 0.45, 0.15, 0.55),
			Color(0.8, 0.2, 0.05, 0)])
		var gt := GradientTexture1D.new()
		gt.gradient = g
		m.color_ramp = gt
	else:
		p.amount = 70
		p.lifetime = 14.0
		p.position = Vector2(-40, 560)
		m.emission_box_extents = Vector3(20, 560, 1)
		m.direction = Vector3(1, -0.05, 0)
		m.spread = 12.0
		m.initial_velocity_min = 40.0
		m.initial_velocity_max = 95.0
		m.gravity = Vector3(0, 2, 0)
		m.scale_min = 1.0
		m.scale_max = 2.2
		m.turbulence_enabled = true
		m.turbulence_noise_strength = 1.4
		var g2 := Gradient.new()
		g2.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
		g2.colors = PackedColorArray([Color(0.9, 0.82, 0.65, 0), Color(0.9, 0.82, 0.65, 0.22), Color(0.9, 0.8, 0.6, 0.16),
			Color(0.9, 0.8, 0.6, 0)])
		var gt2 := GradientTexture1D.new()
		gt2.gradient = g2
		m.color_ramp = gt2
	p.process_material = m
	p.texture = _dot_texture()
	p.preprocess = p.lifetime  # sahne açıldığında ekran zaten dolu olsun
	p.visibility_rect = Rect2(-1200, -1200, 3400, 2600)
	add_child(p)
	return p


static var _dot: Texture2D


static func _dot_texture() -> Texture2D:
	if _dot:
		return _dot
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 16
	t.height = 16
	_dot = t
	return _dot


## Resmi henüz çizilmemiş sahnelerde geçici görünen eski resim. Yeni dosya assets/story klasörüne konunca kendiliğinden o gösterilir.
const STAND_IN := {"umay_tas": "iz", "umay_iki_tas": "kafes_umay", "umay_yay": "kafes_umay",
	"umay_omuz": "umay_karsi", "ortu_acildi": "serhan_son_destan", "emir_kurtuldu": "serhan_emir"}


static func _has_picture(id: String) -> bool:
	return ResourceLoader.exists("res://assets/story/%s.png" % id) or ResourceLoader.exists("res://assets/story/%s.jpg" % id)


func set_art(id: String) -> void:
	if id == _art_id:
		return
	_art_id = id
	if STAND_IN.has(id) and not _has_picture(id):
		id = STAND_IN[id]
	var tex: Texture2D = null
	for ext in ["png", "jpg"]:
		var path: String = "res://assets/story/%s.%s" % [id, ext]
		if id != "" and ResourceLoader.exists(path):
			tex = load(path) as Texture2D
			break
	_picture.visible = tex != null
	_code_art.visible = tex == null
	if tex:
		_picture.texture = tex
		_start_ken_burns()
	# Yumuşak geçiş.
	var target: CanvasItem = _picture if tex else _code_art
	target.modulate.a = 0.0
	create_tween().tween_property(target, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)


func _start_ken_burns() -> void:
	if _kb:
		_kb.kill()
	_pan_dir = -_pan_dir
	_picture.scale = Vector2.ONE * 1.035
	_picture.position = Vector2(-_pan_dir * KB_PAN * 0.5, 0)
	_kb = create_tween().set_parallel(true)
	_kb.tween_property(_picture, "scale", Vector2.ONE * KB_ZOOM, KB_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_kb.tween_property(_picture, "position:x", _pan_dir * KB_PAN * 0.5, KB_TIME).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_time += delta
	if _code_art.visible:
		_code_art.queue_redraw()
