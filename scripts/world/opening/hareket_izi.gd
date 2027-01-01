extends CompositorEffect
## Hareket izi: hızlı geçen at, kılıç ve kamera sarsıntısı sinema karesi gibi yumuşar. Yalnızca Forward+ çizicide çalışır.

const FILE := preload("res://assets/world/shaders/hareket_izi.glsl")

var power: float = 0.5                        # 0.5 = kare süresinin yarısı (180 derece örtücü)
var _rd: RenderingDevice
var _shader: RID
var _pipe: RID
var _near: RID


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	needs_motion_vectors = true
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return
	_shader = _rd.shader_create_from_spirv(FILE.get_spirv())
	_pipe = _rd.compute_pipeline_create(_shader)
	var s := RDSamplerState.new()
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_near = _rd.sampler_create(s)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		for r: RID in [_near, _shader]:
			if r.is_valid():
				_rd.free_rid(r)


func _render_callback(_type: int, data: RenderData) -> void:
	if _rd == null or not _pipe.is_valid():
		return
	var b: RenderSceneBuffersRD = data.get_render_scene_buffers()
	var size: Vector2i = b.get_internal_size()
	if size.x == 0:
		return
	if not b.has_texture(&"iz", &"kopya"):
		b.create_texture(&"iz", &"kopya", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT, RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, true, false)
	var color: RID = b.get_color_layer(0)
	var copy: RID = b.get_texture_slice(&"iz", &"kopya", 0, 0, 1, 1)
	var list: int = _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipe)
	for turn in 2:                                # 0: izi kopyaya çiz, 1: geri yaz
		var u: Array[RDUniform] = []
		for k in 3:
			var n := RDUniform.new()
			n.binding = k
			n.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE if k == 0 else RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
			if k > 0:
				n.add_id(_near)
			n.add_id([copy if turn == 0 else color, color if turn == 0 else copy, b.get_velocity_layer(0)][k])
			u.append(n)
		var p := PackedFloat32Array([size.x, size.y, power, float(turn)]).to_byte_array()
		_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_shader, 0, u), 0)
		_rd.compute_list_set_push_constant(list, p, p.size())
		_rd.compute_list_dispatch(list, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
		_rd.compute_list_add_barrier(list)
	_rd.compute_list_end()
