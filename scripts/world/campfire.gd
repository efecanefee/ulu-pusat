extends Node3D
## Yanan ateş: odunlar, alev, kıvılcım, duman, titreyen ışık ve çıtırtı.

const Kit := preload("res://scripts/world/world_kit.gd")

var light: OmniLight3D
var power: float = 3.2
var _t: float = randf() * 50.0
var _sh: ShaderMaterial
var _haunt: float = 0.0
var _flames: Array[MeshInstance3D] = []


func build(strength: float = 3.2, reach: float = 9.0, sound_db: float = -8.0) -> void:
	power = strength
	add_child(Kit.make("yol/kamp_atesi"))
	var sh := ShaderMaterial.new()
	sh.shader = preload("res://assets/world/shaders/alev.gdshader")
	_sh = sh
	for i in 3:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.72, 1.05) * [1.0, 0.72, 0.6][i]
		mi.mesh = q
		mi.position = [Vector3(0, 0.55, 0), Vector3(0.15, 0.42, 0.10), Vector3(-0.16, 0.38, 0.06)][i]
		mi.material_override = sh
		mi.set_instance_shader_parameter("sira", float(i) * 3.7)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_flames.append(mi)
	add_child(_sparks())
	light = OmniLight3D.new()
	light.position = Vector3(0, 0.75, 0)
	light.light_color = Color(1.0, 0.55, 0.24)
	light.light_energy = power
	light.omni_range = reach
	light.omni_attenuation = 1.1
	light.light_size = 0.2
	light.shadow_enabled = true
	light.shadow_bias = 0.06
	light.set_meta("golge", true)
	add_child(light)
	var a := AudioStreamPlayer3D.new()
	a.stream = looped("ates")
	a.unit_size = 3.0
	a.max_distance = 18.0
	a.volume_db = sound_db
	if AudioServer.get_bus_index("SFX") != -1:
		a.bus = "SFX"
	a.autoplay = true
	add_child(a)


## Döngülü ses: .import ayarına güvenmez.
static func looped(sound: String) -> AudioStreamWAV:
	var w: AudioStreamWAV = (load("res://assets/audio/sfx/%s.wav" % sound) as AudioStreamWAV).duplicate()
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(w.get_length() * w.mix_rate) - 4
	return w


func _sparks() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 26
	p.lifetime = 1.9
	p.position.y = 0.35
	p.visibility_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 5, 4))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.2
	m.direction = Vector3.UP
	m.spread = 22.0
	m.gravity = Vector3(0.15, 0.9, 0)
	m.initial_velocity_min = 0.5
	m.initial_velocity_max = 1.5
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.1
	m.scale_min = 0.5
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.75, 0.35, 1.0))
	g.set_color(1, Color(1.0, 0.15, 0.02, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.022, 0.022)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(4.0, 3.0, 2.0)
	mat.albedo_texture = Kit.soft_dot()
	q.material = mat
	p.draw_pass_1 = q
	return p


## Alevi maviye çevirir (0 = olağan ateş, 1 = hatıra).
func haunt(k: float) -> void:
	_haunt = k
	_sh.set_shader_parameter("dip", Color(1.0, 0.35, 0.05).lerp(Color(0.05, 0.22, 1.0), k))
	_sh.set_shader_parameter("oz", Color(1.0, 0.82, 0.42).lerp(Color(0.45, 0.80, 1.0), k))
	light.light_color = Color(1.0, 0.55, 0.24).lerp(Color(0.30, 0.52, 1.0), k)


func _process(delta: float) -> void:
	_t += delta
	light.light_energy = power * (1.0 + 0.10 * sin(_t * 9.1) + 0.07 * sin(_t * 15.7 + 1.0) + 0.05 * sin(_t * 27.0))
	light.position = Vector3(0.03 * sin(_t * 7.0), 0.75 + 0.03 * sin(_t * 11.0), 0.03 * cos(_t * 8.0))
