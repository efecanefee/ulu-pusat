extends RefCounted
## 3D bölümlerin görüntü kalitesi: 0 Düşük, 1 Orta, 2 Yüksek (Settings.graphics).
## Düşük: basit mesafe sisi, yalnızca ay/güneş gölgesi, tende ışık geçirgenliği yok. Orta: hacimli sis, temas gölgesi, suda düzlem yansıması,
## yumuşak gölge, tende ışık geçirgenliği. Yüksek: hepsinin daha incesi, bütün fenerlerin gölgesi ve dolaylı ışık.

const InView := preload("res://scripts/world/in_view.gd")

const NAMES := ["Düşük", "Orta", "Yüksek"]
const DEFAULT := 1
## Temas gölgesi (Godot 4.8): ot, çakıl, ayak ve kumaş kıvrımı gibi küçük şeylerin dibine güneş/ay gölgesi düşürür.
## Hangi kalitelerde açık: [Düşük, Orta, Yüksek]. Yavaşlatırsa buradan kapatılır.
const CONTACT := [false, true, true]
const CONTACT_LENGTH := [0, 1, 2]                 # 0 kısa, 1 orta, 2 uzun
const CONTACT_THICKNESS := [0.01, 0.01, 0.02]
const CONTACT_KEY := "rendering/lights_and_shadows/contact_shadow/"


## Hacimli sis ve ekran yansıması yalnızca Forward+ modunda var; eski kartlarda Godot basit moda düşer.
static func advanced() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


static func apply(level: int, env: Environment, moon: DirectionalLight3D, lamps: Array, vp: Viewport) -> void:
	var q: int = clampi(level, 0, 2) if advanced() else 0
	env.fog_enabled = q == 0
	env.volumetric_fog_enabled = q >= 1
	env.ssao_enabled = q >= 1
	env.ssil_enabled = q >= 2
	env.ssr_enabled = q >= 2
	env.glow_enabled = true
	InView.reach = [13.0, 24.0, 24.0][q]
	ProjectSettings.set_setting(CONTACT_KEY + "shadow_length", CONTACT_LENGTH[q])
	ProjectSettings.set_setting(CONTACT_KEY + "surface_thickness", CONTACT_THICKNESS[q])
	ProjectSettings.set_setting(CONTACT_KEY + "enabled", CONTACT[q])      # proje ayarı kapalı durur: 2D ekranlara maliyeti olmasın
	if q >= 1:
		RenderingServer.environment_set_volumetric_fog_volume_size(96 if q == 2 else 64, 96 if q == 2 else 48)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][q], true)
	RenderingServer.sub_surface_scattering_set_quality([RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED, RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_LOW, RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM][q])
	vp.positional_shadow_atlas_size = [1024, 2048, 4096][q]
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q == 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = [35.0, 50.0, 70.0][q]
	for i in lamps.size():
		var l: OmniLight3D = lamps[i]
		var important: bool = l.get_meta("golge", false)
		l.shadow_enabled = important and (q == 2 or (q == 1 and i % 2 == 0))
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q == 0 and advanced() else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 0.75 if q == 0 else 1.0


## 2D ekranlara dönerken pencere ayarlarını eski hâline getirir.
static func restore(vp: Viewport) -> void:
	ProjectSettings.set_setting(CONTACT_KEY + "enabled", false)
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 1.0
