extends "res://scripts/world/opening/akin.gd"
## Tanıtım filmi için baskın filminin tek bir çekimini oynatır (tanitim_cekim.gd kullanır).

## Çekim: [filmdeki sırası, süre, öndeki kayıtsız süre, hareketin kayması]. Kayıt = süre + başta ve sonda 0,5 sn.
const SHOTS := {"c06": [2, 3.39, 1.0, 1.0], "c07": [3, 1.70, 0.0, 0.0], "c08": [7, 1.70, 0.0, 0.0], "c09": [5, 1.70, 0.3, 0.3],
	"c10": [9, 3.39, 0.0, 0.0], "c11": [10, 3.39, 0.0, -0.55], "c12": [11, 3.39, 0.0, 0.0], "c13": [13, 3.90, 0.0, -0.5]}
const EYE := Vector3(-0.9, 0.60, -15.5)     # c10'un kamerası

var which: String = "c06"
var rolling: bool = false                   # bu kare kayda girer
var over: bool = false
var warm: bool = false                      # kayıttan hemen önceki kareler: çizilir, kaydedilmez
var local: float = 0.0
var _no: int = 0


func _cut(sec: float, each: Callable) -> void:
	_no += 1
	var want: Array = SHOTS[which]
	if over:
		return
	if _no != want[0]:
		await super(0.05, each)                               # öteki çekimler yalnızca sahneyi hazırlar
		return
	if which == "c07":
		for a: Array in _riders:
			(a[0] as Horse).position.z -= 0.6
	elif which == "c09":
		for i in 3:
			(_riders[i][0] as Horse).position = Vector3([0.6, 3.2, -2.6][i], 0, -66.0 - 3.5 * i)
	elif which == "c10":
		_lone()
	d.hud.visible = false
	d.hud.fade(0.0, 0.01)
	await tick
	await tick
	var t0: float = t + 0.1                                  # ilk kareler kaydedilmez: hareket izi otursun
	var whole: float = want[2] + want[1] + 1.0
	while t - t0 < whole - 0.0001:
		var s: float = t - t0
		local = s - want[2]
		if which == "c10":
			_ride(s)
		else:
			each.call(s + (want[3] - want[2]), clampf((s + want[3] - want[2]) / maxf(sec, whole), 0.0, 1.0))
		if which == "c06" and local > 3.3:                      # sıra tamam, atlar boşanır
			for i in _riders.size():
				_go(_riders[i][0], lerpf(2.0, 9.5, clampf((local - 3.3 - 0.03 * i) / 0.9, 0.0, 1.0)))
		_arms()
		rolling = local >= -0.0001
		warm = not rolling and local > -0.06
		await tick
	rolling = false
	over = true


## c10: gece, iki yanan çadırın arasından tek kara atlı.
func _lone() -> void:
	_gate.visible = true
	_only([0])
	for f: Folk in _crowd:
		f.visible = false
	for b: Beast in _sheep:
		b.visible = false
	var h: Horse = _riders[0][0]
	h.position = Vector3(EYE.x + 1.25, 0, EYE.z - 3.25 * 9.0)
	h.rotation.y = 0.0
	_riders[0][3] = Vector3(-0.50, 1.30, 0.10)
	_riders[0][4] = Vector3(-0.45, 0.80, -0.10)
	_spot.position = Vector3(-2.6, 2.4, EYE.z - 4.5)
	_spot.light_energy = 2.2
	_spot.omni_range = 9.0
	var mm := MultiMesh.new()                               # atlının ardından gelip kadrajı kapatan duman kümeleri
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.7
	q.material = puff_material(Color(0.30, 0.09, 0.025))
	q.material.render_priority = 20                          # alevlerin önünde çizilir
	mm.mesh = q
	mm.instance_count = 54
	_veil.multimesh = mm
	_veil.custom_aabb = AABB(Vector3.ONE * -20.0, Vector3.ONE * 40.0)
	add_child(_veil)


var _veil := MultiMeshInstance3D.new()


## Duman sağdan, atın geçtiği yerden açılıp sola ve yukarı yayılır; her karede aynı çıkar.
func _billow(s: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in _veil.multimesh.instance_count:
		var at := Vector3(rng.randf_range(-2.9, 2.9), rng.randf_range(-1.7, 1.7), rng.randf_range(-0.7, 0.5))
		var late: float = 2.45 + 0.20 * (2.9 - at.x) / 2.0 + 0.16 * (at.y + 1.7) + rng.randf_range(0.0, 0.15)
		var g: float = smoothstep(late, late + 0.75, s)
		var from := Vector3(1.9, -1.2, -1.6)
		var spin: float = rng.randf_range(0.0, TAU) + s * rng.randf_range(-0.5, 0.5)
		_veil.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * maxf(0.01, g * rng.randf_range(0.8, 1.15))), EYE + Vector3(0.3, 0.15, -2.9) + from.lerp(at, sqrt(g)) + Vector3.UP * 0.25 * (s - late) * g))
		_veil.multimesh.set_instance_color(i, Color(0.11, 0.085, 0.08, minf(1.0, 1.6 * g)))
		_veil.multimesh.set_instance_custom_data(i, Color(spin, 0, 0, 0))


func _ride(s: float) -> void:
	_go(_riders[0][0], 9.0)
	_billow(s)
	shot(EYE + _shake(s, 0.010 * smoothstep(1.2, 3.0, s) * (1.0 - smoothstep(3.3, 4.0, s))), EYE + Vector3(0.75, 0.42, -6.0), 37.8)
