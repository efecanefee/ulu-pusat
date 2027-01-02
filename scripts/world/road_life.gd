extends Node3D
## Yol boyunca karşılaşılanlar: karşıdan gelen iki atlı yolcu, sürüsüyle bir çoban, havalanan kuşlar ve kervanın ailesi.
## Hiçbiri oyuncuyu durdurmaz; yol canlı görünsün diye vardır.

const Folk := preload("res://scripts/world/folk_body.gd")
const Horse := preload("res://scripts/world/horse_body.gd")
const Beast := preload("res://scripts/world/beast.gd")
const Doves := preload("res://scripts/world/doves.gd")
const Villager := preload("res://scripts/world/villager.gd")
const Balloon := preload("res://scripts/world/balloon.gd")
const Kit := preload("res://scripts/world/world_kit.gd")
const RoadMap := preload("res://scripts/world/road_map.gd")

const RIDERS_AT := 175.0          # yolcuların göründüğü yer
const SHEPHERD_AT := 318.0

var map: RoadMap
var riders: Array = []            # [Horse, s, yana uzaklık, balon]
var shepherd: Villager
var flock: Array[Beast] = []
var birds: Array[Doves] = []
var family: Array[Villager] = []
var _greeted: bool = false


func build(road: RoadMap, caravan: float) -> void:
	map = road
	for d in [["tuccar", {"ipek_mavi": "ipek_yesil"}, 0.0, 3.0, Color(0.55, 0.5, 0.46)], ["kervanci", {"keten_kahve": "kumas_mavi"}, 5.5, 3.6, Color(0.85, 0.8, 0.74)]]:
		var h := Horse.new()
		add_child(h)
		h.build(d[0], d[4])
		h.speed = 1.6
		riders.append([h, RIDERS_AT + float(d[2]), d[3]])
	shepherd = _stand({"model": "genc", "name": "Çoban", "at": [0, 0], "yaw": 0, "swap": {"keten_krem": "kece"}, "greet": "el_salla", "turns": true, "lines": ["Sürüyü köye indiriyorum. Gökyüzünü beğenmedim!"]}, SHEPHERD_AT, 7.4)
	for i in 8:
		var b := Beast.new()
		add_child(b)
		b.build("koyun_kara" if i % 4 == 1 else "koyun", map.point(SHEPHERD_AT - 4.0 + (i % 4) * 3.1, 9.0 + 2.6 * int(i / 4.0) + 0.6 * (i % 3)), 1.3)
		b.ground = func(p: Vector3) -> float: return map.height(p.x, -p.z)
		flock.append(b)
	for d in [[72.0, 4.6, 7], [352.0, -4.8, 8]]:
		var k := Doves.new()
		add_child(k)
		k.build(map.point(d[0], d[1]), d[2])
		k.near = 13.0
		birds.append(k)
	family.append(_stand({"model": "kadin", "at": [0, 0], "yaw": 250, "idle": "otur_is", "swap": {"ipek_gok": "keten_koyu", "sac_kabuk_kadin": "sac_kabuk_umay", "sac_foto_kadin": "sac_foto_umay", "kirpik_foto_kadin": "kirpik_foto_umay", "sac_sari_dip": "sac_kumral_dip"}}, caravan + 2.8, 8.2))
	family.append(_stand({"model": "cocuk", "at": [0, 0], "yaw": 262, "swap": {"keten_krem": "keten_kahve"}}, caravan - 1.4, 4.9))
	var rug: Node3D = Kit.make("hali_kirmizi")
	rug.position = family[0].position + Vector3.UP * 0.03
	rug.scale = Vector3(0.8, 1, 0.7)
	add_child(rug)


func _stand(d: Dictionary, at_s: float, lat: float) -> Villager:
	var v := Villager.new()
	add_child(v)
	v.build(d)
	v.position = map.point(at_s, lat)
	return v


## Teker takılınca kervan ailesi el sallar.
func farewell() -> void:
	family[1].say("Teker yine kırılırsa yine gel!")
	family[1].body.gesture("el_salla")


func live(delta: float, who: Vector3, s: float, fast: bool, quiet: bool) -> void:
	Villager.hush = maxf(0.0, Villager.hush - delta)
	for r in riders:
		var h: Horse = r[0]
		h.visible = s < r[1] + 25.0 and r[1] - s < 230.0
		if s > 45.0 and r[1] > 2.0:                 # oyuncu yola koyulunca onlar da gelir
			r[1] -= h.speed * delta
		h.position = map.point(r[1], r[2])
		h.rotation.y = -atan(RoadMap.slope_x(r[1]))
		h.rider.look.target = who + Vector3(0, 2.2, 0) if absf(r[1] - s) < 14.0 else Vector3.INF
	if not _greeted and riders[0][1] - s < 11.0:
		_greeted = true
		var l := Balloon.make("Yolcu")
		riders[0][0].add_child(l)
		l.position.y = 2.75
		l.words = tr("Yolun açık olsun yiğit! Geride teker kırmış bir kervan var.")
		var tw := create_tween()
		tw.tween_method(func(a: float) -> void:
			l.modulate.a = a
			l.outline_modulate.a = a, 0.0, 1.0, 0.3)
		tw.tween_interval(4.5)
		tw.tween_callback(l.queue_free)
	if absf(s - SHEPHERD_AT) < 60.0:
		shepherd.live(delta, who, quiet, 13.0)
		for b in flock:
			b.live(delta, who, fast)
	for k in birds:
		if absf(k.home.z + s) < 90.0:
			k.live(delta, who)
	for f in family:
		if f.position.distance_to(who) < 40.0:
			f.live(delta, who, true if f.def["model"] == "kadin" else quiet)
