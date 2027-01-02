extends Node3D
## Aziz fırtınada: at üstünde meşalesiyle köyden çıkmıştır. Dar geçitte, kuru çalı setinin arkasında bekler ve ışığıyla yolu gösterir.
## Kayra geçince seti boydan boya tutuşturur, ateş atlıların yolunu keser; sonra Kayra'ya yetişir. Meşalesi hiç sönmez.

const Horse := preload("res://scripts/world/horse_body.gd")
const RoadMap := preload("res://scripts/world/road_map.gd")
const Balloon := preload("res://scripts/world/balloon.gd")
const Torch := preload("res://scripts/world/torch.gd")
const TorchArm := preload("res://scripts/world/torch_arm.gd")
const Kit := preload("res://scripts/world/world_kit.gd")
const Lines := preload("res://scripts/world/serhan_lines.gd")

const COAT := Color(0.62, 0.56, 0.50)
const Fire := preload("res://scripts/world/brush_fire.gd")
const MEET := 62.0                 # Kayra bu kadar yaklaşınca seslenir
const LINE := 1.7                  # çalı setinin bu kadar önünde sürer: meşale sağ elinde, set sağında kalır
const FROM := -6.4                 # beklediği yan
const TO := 6.6

var map: RoadMap
var body: Horse
var voice: Balloon
var s: float
var lat: float = FROM
var speed: float = 0.0
var state: String = "bekler"       # bekler | cagirir | yakar | doner
var fire: Fire
var _arm := TorchArm.new()
var _torch: Node3D
var _glow: MeshInstance3D
var _gm: StandardMaterial3D
var _t: float = 0.0


func build(road: RoadMap, brush: Fire) -> void:
	map = road
	fire = brush
	s = brush.s + LINE
	body = Horse.new()
	add_child(body)
	body.build("nobetci", COAT)
	body.hoof_db = -16.0
	body.rider.skeleton().add_child(_arm)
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


## p: Kayra'nın yeri [s, yan, hız]; free_side: Serhan'ın olmadığı yan; passed: Serhan da seti geçti. Durumu değişince yenisini, yoksa "" döndürür.
func live(delta: float, p: Vector3, free_side: float, passed: bool) -> String:
	_t += delta
	var gap: float = s - p.x
	var was: String = state
	var want: float = 0.0
	var yaw: float = PI * 0.5 - atan(RoadMap.slope_x(s))       # bekler ve yakarken yola enine durur
	visible = gap < 260.0
	match state:
		"bekler":
			if gap < MEET and p.z > 2.0:
				state = "cagirir"
		"cagirir":
			if p.x > fire.s + 1.6 and passed:
				state = "yakar"
		"yakar":
			want = 9.5
			lat += speed * delta
			fire.touch(lat + 0.9)
			if lat > TO:
				fire.touch(99.0)
				state = "doner"
		"doner":                                           # ateşi arkada bırakıp Kayra'nın yanına yetişir
			want = clampf(p.z + (1.5 - gap) * 0.9, 0.0, 15.5)
			lat = move_toward(lat, clampf(p.y + free_side * 2.4, -3.8, 3.8), 2.6 * delta)
			s += speed * delta
			yaw = PI - atan(RoadMap.slope_x(s))
	speed = move_toward(speed, want, (16.0 if state == "yakar" else 8.0) * delta)
	_arm.low = move_toward(_arm.low, 1.0 if state == "yakar" else 0.0, 4.0 * delta)
	_torch.rotation.x = 1.15 * _arm.low * smoothstep(0.0, 1.0, _arm.low)
	body.rider.lean = lerpf(body.rider.lean, -0.30 if state == "yakar" else 0.0, 1.0 - exp(-7.0 * delta))
	body.rider.look.target = map.point(p.x, p.y) + Vector3.UP * 2.2 if absf(gap) < 40.0 and state != "yakar" else Vector3.INF
	body.position = map.point(s, lat)
	body.speed = speed
	body.rotation.y = yaw if state == "bekler" else lerp_angle(body.rotation.y, yaw, 1.0 - exp(-5.0 * delta))
	return state if state != was else ""


## Kovalamaca baştan denenince yerine döner.
func reset() -> void:
	state = "bekler"
	s = fire.s + LINE
	lat = FROM
	speed = 0.0
	fire.douse()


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
