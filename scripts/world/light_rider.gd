extends Node3D
## Aziz fırtınada: at üstünde meşalesiyle köyden çıkmıştır. Kayra yaklaşınca karşıdan gelir, yanından geçer,
## Kara Tamgalı atlıları ışığıyla peşine takar; sonra dolanıp kapıda Kayra'ya yetişir. Meşalesi hiç sönmez.

const Horse := preload("res://scripts/world/horse_body.gd")
const RoadMap := preload("res://scripts/world/road_map.gd")
const Balloon := preload("res://scripts/world/balloon.gd")
const Torch := preload("res://scripts/world/torch.gd")
const TorchArm := preload("res://scripts/world/torch_arm.gd")
const Kit := preload("res://scripts/world/world_kit.gd")
const Lines := preload("res://scripts/world/serhan_lines.gd")

const COAT := Color(0.62, 0.56, 0.50)
const MEET := 62.0                 # Kayra bu kadar yaklaşınca sürmeye başlar
const FAR := 48.0                  # atlıları bu kadar uzağa çeker

var map: RoadMap
var body: Horse
var voice: Balloon
var s: float
var lat: float = 2.4
var speed: float = 0.0
var state: String = "bekler"       # bekler | gelir | ceker | doner
var _torch: Node3D
var _glow: MeshInstance3D
var _gm: StandardMaterial3D
var _t: float = 0.0


func build(road: RoadMap, at_s: float) -> void:
	map = road
	s = at_s
	body = Horse.new()
	add_child(body)
	body.build("nobetci", COAT)
	body.hoof_db = -16.0
	body.rider.skeleton().add_child(TorchArm.new())
	_torch = Torch.new()
	body.rider.add_child(_torch)
	_torch.build()
	_gm = StandardMaterial3D.new()                          # kumun içinden de seçilen ışık lekesi
	_gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_gm.disable_fog = true
	_gm.albedo_texture = Kit.soft_dot()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 5.0
	q.material = _gm
	_glow = MeshInstance3D.new()
	_glow.mesh = q
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	voice = Balloon.make(Lines.WATCHMAN, "nobetci")
	voice.position.y = 2.95
	body.add_child(voice)
	body.position = map.point(s, lat)


## p: Kayra'nın yeri [s, yan, hız]; free_side: Serhan'ın olmadığı yan. Durumu değişince yenisini, yoksa "" döndürür.
func live(delta: float, p: Vector3, free_side: float) -> String:
	_t += delta
	var gap: float = s - p.x
	var was: String = state
	var way: float = -1.0                                  # yoldaki yönü: -1 Kayra'ya doğru
	var want: float = 0.0
	visible = gap < 260.0
	match state:
		"bekler":
			if gap < MEET and p.z > 2.0:
				state = "gelir"
		"gelir":
			want = 9.0
			lat = move_toward(lat, clampf(p.y + free_side * 2.5, -3.6, 3.6), 2.0 * delta)
			if gap < 3.0:
				state = "ceker"
		"ceker":
			want = 10.0
			lat = move_toward(lat, 0.0, 1.5 * delta)
			if gap < -FAR:
				state = "doner"
				speed = 6.0
		"doner":                                           # kumun içinden dolanıp Kayra'nın yanına yetişir
			way = 1.0
			want = clampf(p.z + (1.5 - gap) * 0.9, 0.0, 15.5)
			lat = move_toward(lat, clampf(p.y + free_side * 2.4, -3.8, 3.8), 2.0 * delta)
	speed = move_toward(speed, want, 8.0 * delta)
	s += way * speed * delta
	body.rider.look.target = map.point(p.x, p.y) + Vector3.UP * 2.2 if absf(gap) < 40.0 and state != "ceker" else Vector3.INF
	body.position = map.point(s, lat)
	body.speed = speed
	var along: float = -atan(RoadMap.slope_x(s)) + (PI if way > 0.0 else 0.0)
	body.rotation.y = along + 1.1 if state == "bekler" else lerp_angle(body.rotation.y, along, 1.0 - exp(-4.0 * delta))
	return state if state != was else ""


## Kayra'nın yanına döndü mü?
func back(ps: float) -> bool:
	return state == "doner" and s > ps - 5.0


func _process(_delta: float) -> void:
	if not visible:
		return
	_torch.follow(body.rider.skeleton(), body.rider)
	var cam: Camera3D = get_viewport().get_camera_3d()
	var far: float = cam.global_position.distance_to(body.global_position) if cam else 50.0
	_glow.global_position = body.rider.head_point() + Vector3(0, 0.45, 0)
	_glow.scale = Vector3.ONE * clampf(far / 45.0, 0.35, 2.2)
	_gm.albedo_color = Color(1.0, 0.56, 0.22, clampf(far / 70.0, 0.10, 0.75) * (0.92 + 0.08 * sin(_t * 9.0)))
