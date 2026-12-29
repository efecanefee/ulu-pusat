extends Node3D
## Köyün günlük yaşamı: yürüyen ve çalışan halk, oynayan çocuklar, hayvanlar, güvercinler, ateş başı ve sesler.
## Yön (yaw) derece: 0 güney, 90 doğu, 180 kuzey, 270 batı. path: [x, y, bekleme sn] duraklarından oluşan döngü.

const Villager := preload("res://scripts/world/villager.gd")
const Beast := preload("res://scripts/world/beast.gd")
const Doves := preload("res://scripts/world/doves.gd")
const Campfire := preload("res://scripts/world/campfire.gd")
const Journey := preload("res://scripts/world/journey.gd")

const Serhan := preload("res://scripts/world/serhan_lines.gd")
## Serhan'ın adamları: güney kapısında, pazarda ve arena kapısının yanında nöbet tutarlar.
const GUARDS := [
	{"model": "gozcu", "name": Serhan.SCOUT, "face": "gozcu", "at": [-2.3, -18.4], "yaw": 60, "idle": "nobet", "hold": "mizrak", "lines": Serhan.GUARD_1},
	{"model": "muhafiz", "name": Serhan.RIGHT_HAND, "face": "muhafiz", "at": [-4.3, -2.6], "yaw": 70, "idle": "nobet", "hold": "mizrak", "lines": Serhan.GUARD_2},
	{"model": "nobetci", "name": Serhan.WATCHMAN, "face": "nobetci", "at": [-1.9, 11.0], "yaw": 25, "idle": "nobet", "hold": "mizrak", "lines": Serhan.GUARD_3},
]
const CROWD := [
	# yürüyenler
	{"model": "kadin", "walk": "tasi", "idle": "tasi_dur", "hold": "sepet", "speed": 1.15, "path": [[-1.6, -13.4], [-1.7, -9.0], [-1.5, -4.0], [4.3, -4.0], [4.1, -6.4], [3.6, -8.8, 3.0], [3.4, -13.4], [1.0, -13.9]],
		"lines": ["Yol ver yolcu, elma dökülmesin.", "Bitig Er de her sabah buradan elma alır. Hep aynı sayıda.", "Kılıcın ses mi çıkarıyor, bana mı öyle geldi?"]},
	{"model": "genc", "walk": "tasi", "idle": "tasi_dur", "hold": "kup", "speed": 1.25, "swap": {"keten_kizil": "kece_mavi"}, "path": [[-8.1, -13.6, 2.5], [-8.2, -6.0], [-8.1, 3.6], [-8.6, 7.4, 4.0], [-8.1, 3.6], [-8.2, -6.0]],
		"lines": ["Su taşımaktan kol kalmadı. Dövüşmek kolaydır herhalde.", "Kanal kurursa köy de kurur derler."]},
	{"model": "katip", "speed": 0.8, "swap": {"ipek_al": "ipek_cimen", "serit_katip": "serit_fenerci"}, "path": [[4.0, 8.0, 3.0], [3.9, 3.4], [3.8, -1.6, 2.0], [3.9, 3.4]], "greet": "selam",
		"lines": ["Hoş geldin yolcu. Arena kapısı kuzeyde, acele etme.", "Ben o meydanda dövüştüm. Kırk yıl önce, tek bir vuruşla kaybettim."]},
	{"model": "tuccar", "speed": 1.05, "swap": {"ipek_mavi": "ipek_kirmizi"}, "path": [[-1.6, 7.6], [-1.6, 1.6, 2.0], [-1.7, -9.0], [-1.5, -1.6]],
		"lines": ["Kervan gecikti. Kum yüzünden diyorlar.", "O sırtındaki satılık mı? Değil... Bakışından belli."]},
	# çalışanlar
	{"model": "genc", "at": [6.6, 9.0], "yaw": 215, "idle": "supur", "hold": "supurge", "lines": ["Kum gelir, süpürürüm. Yine gelir, yine süpürürüm.", "Kolay gelsin diyen de kalmadı."]},
	{"model": "nine", "at": [-3.5, -7.6], "yaw": 80, "idle": "otur_is", "lines": ["Yün eğiriyorum yavrum. Bu ip senin kınına da olur.", "Annen seni böyle ince mi gönderdi yola?", "Bitig Er'in annesi de burada otururdu."]},
	{"model": "kadin", "at": [5.9, -1.3], "yaw": 285, "idle": "otur_is", "swap": {"ipek_gok": "keten_koyu", "sac_kabuk_kadin": "sac_kabuk_umay", "sac_foto_kadin": "sac_foto_umay", "kirpik_foto_kadin": "kirpik_foto_umay", "sac_sari_dip": "sac_kumral_dip"}, "lines": ["Halının deseni köyün haritasıdır. Kırmızı olan kanal.", "Bakması parasız, basması yasak."]},
	{"model": "tuccar", "at": [-7.5, 0.4], "yaw": 80, "idle": "dur", "swap": {"ipek_mavi": "ipek_yesil"}, "lines": ["Kumaş! Turfan kumaşı! Eskimez, solmaz!", "Dövüşçüye indirim yok. Geri gelen az oluyor."], "greet": "el_salla"},
	{"model": "kervanci", "at": [9.5, 1.0], "yaw": 275, "idle": "dur", "swap": {"keten_kahve": "yun_kayra"}, "lines": ["Baharat mı, tuz mu? Tuz savaştan önce ucuzdu.", "Bitig Er buradan alışveriş etmez. Hep izler, hep."]},
	# alışveriş edenler, sohbet edenler
	{"model": "genc", "at": [-4.9, 0.7], "yaw": 262, "idle": "konus", "swap": {"keten_krem": "keten_kahve"}, "lines": ["Bu paraya iki top verirdin geçen yıl!"]},
	{"model": "kadin", "at": [6.2, 5.0], "yaw": 125, "idle": "dinle", "swap": {"ipek_gok": "keten_boz", "sac_kabuk_kadin": "sac_kabuk_umay", "sac_foto_kadin": "sac_foto_umay", "kirpik_foto_kadin": "kirpik_foto_umay", "sac_sari_dip": "sac_kumral_dip"}, "lines": ["Sen şu yeni gelen dövüşçü müsün? Daha uzun sanmıştım."], "greet": "selam"},
	{"model": "nine", "at": [5.4, -5.6], "yaw": 95, "idle": "konus", "swap": {"yun_kayra": "keten_koyu"}, "lines": ["Gençler hep acele eder. Bitig Er de acele edenleri yener."]},
	{"model": "kervanci", "at": [6.7, -5.7], "yaw": 275, "idle": "dinle", "swap": {"keten_kahve": "keten_krem", "keten_kizil": "kece_mavi"}, "lines": ["Hıh. Bu ayki üçüncü dövüşçü."]},
	# ateş başı
	{"model": "tuccar", "at": [6.6, -16.9], "yaw": 65, "idle": "otur_konus", "swap": {"ipek_mavi": "keten_kahve"}, "lines": ["...sonra atlılar kumun içinden çıktı. Yüzleri yoktu!", "Otur, ısın. Ateş herkesindir."]},
	{"model": "genc", "at": [8.2, -14.9], "yaw": 0, "idle": "otur", "swap": {"keten_krem": "yun_koyu"}, "lines": ["O Kara Tamgalıları sen de gördün mü?"]},
	{"model": "kervanci", "at": [9.3, -16.9], "yaw": 295, "idle": "otur", "swap": {"keten_kahve": "kumas_kara"}, "lines": ["Kırk yıldır aynı masalı anlatır. Her seferinde atlılar çoğalır."]},
	# oynayan çocuklar
	{"model": "kiz", "speed": 2.9, "path": [[-0.6, -14.6], [2.6, -14.4], [4.2, -16.6], [2.2, -18.6], [-0.4, -17.8]], "lines": ["Yakalayamazsın!", "Kayra gibi kaç! ...Kayra kim ki?"]},
	{"model": "cocuk", "speed": 2.9, "swap": {"keten_krem": "keten_kahve"}, "path": [[2.2, -18.6], [-0.4, -17.8], [-0.6, -14.6], [2.6, -14.4], [4.2, -16.6]], "lines": ["Ben Bitig Er'im! Vur bakalım!", "O kılıç gerçek mi?"]},
]
## Yolda tekeri takılan kervancı köye varmıştır: güney kapısında karşılar.
const TRADER := {"model": "kervanci", "at": [-3.5, -12.2], "yaw": 120, "idle": "dur", "greet": "el_salla", "turns": true, "lines": ["Tekerimi takan yolcu! Köye senin sayende vardım.", "Söylediğimi unutma: karşı duruşunda vurma."]}
## Yardım edilmediyse aynı yerde onu bekleyen biri vardır.
const WAITING := {"model": "kadin", "at": [-3.5, -12.2], "yaw": 150, "idle": "dur", "swap": {"ipek_gok": "keten_kahve"}, "turns": true, "lines": ["Kocam bu akşam gelecekti. Yolda bir kervan gördün mü?", "Fenerini söndürmedim. Belki geç kalmıştır."]}
const BEASTS := [
	["tavuk", -9.4, 5.6, 1.3], ["tavuk", -9.9, 6.6, 1.3], ["horoz", -9.2, 6.4, 1.2], ["tavuk", 9.7, -11.6, 1.2], ["tavuk", 10.2, -12.3, 1.2],
	["koyun", 10.6, 7.4, 1.0], ["koyun_kara", 11.2, 6.2, 0.9], ["koyun", -9.9, -13.2, 1.0], ["koyun", -10.4, -14.6, 0.9],
]

var people: Array[Villager] = []
var beasts: Array[Beast] = []
var doves: Doves
var smith: Node3D                 # demircinin gövdesi: çekiç sesi vuruşuna uyar
var _clang: AudioStreamPlayer3D
var _last_beat: float = 0.0


func build() -> void:
	Villager.hush = 0.0
	var all: Array = GUARDS + CROWD
	if Journey.by_road:
		all.append(TRADER if Journey.helped else WAITING)
	for d: Dictionary in all:
		var v := Villager.new()
		add_child(v)
		v.build(d)
		people.append(v)
	for b in BEASTS:
		var n := Beast.new()
		add_child(n)
		n.build(b[0], Villager.at(b[1], b[2]), b[3])
		beasts.append(n)
	doves = Doves.new()
	add_child(doves)
	doves.build(Villager.at(0.7, 8.6), 9)
	var f := Campfire.new()
	f.position = Villager.at(8.0, -16.4)
	add_child(f)
	f.build(2.2, 7.5)
	_loop("su", Villager.at(1.2, 1.0) + Vector3.UP * 0.2, -13.0, 5.0)
	_loop("su", Villager.at(1.2, -9.0) + Vector3.UP * 0.2, -13.0, 5.0)
	_loop("ugultu", Villager.at(-5.5, 2.5) + Vector3.UP * 1.5, -17.0, 7.0)
	_loop("ugultu", Villager.at(7.5, 0.0) + Vector3.UP * 1.5, -17.0, 7.0)
	_loop("cirit", Villager.at(-11.5, -11.0) + Vector3.UP * 0.4, -25.0, 9.0)
	_loop("cirit", Villager.at(12.5, 10.0) + Vector3.UP * 0.4, -25.0, 9.0)
	_clang = AudioStreamPlayer3D.new()
	_clang.unit_size = 4.0
	_clang.max_distance = 34.0
	_clang.volume_db = -11.0
	if AudioServer.get_bus_index("SFX") != -1:
		_clang.bus = "SFX"
	add_child(_clang)


## Katı duran kişiler için çarpışma yerleri: [konum, yarıçap].
func solids() -> Array:
	var out: Array = [[Villager.at(8.0, -16.4), 0.6]]
	for v in people:
		if not v.def.has("path"):
			out.append([v.position, 0.32])
	return out


func _loop(sound: String, pos: Vector3, db: float, reach: float) -> void:
	var a := AudioStreamPlayer3D.new()
	a.stream = Campfire.looped(sound)
	a.position = pos
	a.volume_db = db
	a.unit_size = reach
	a.max_distance = 40.0
	if AudioServer.get_bus_index("SFX") != -1:
		a.bus = "SFX"
	a.autoplay = true
	add_child(a)


## who: Kayra'nın yeri; fast: koşuyor mu; quiet: konuşma sürüyor.
func live(delta: float, who: Vector3, fast: bool, quiet: bool) -> void:
	Villager.hush = maxf(0.0, Villager.hush - delta)
	for v in people:
		v.live(delta, who, quiet)
	for b in beasts:
		b.live(delta, who, fast)
	doves.live(delta, who)
	if smith and smith.player.current_animation == "is":
		var beat: float = fmod(smith.player.current_animation_position, 1.0)
		if _last_beat < 0.64 and beat >= 0.64:
			_clang.global_position = smith.global_position + Vector3.UP
			_clang.stream = load("res://assets/audio/sfx/cekic_%d.wav" % randi_range(1, 2))
			_clang.pitch_scale = randf_range(0.96, 1.05)
			_clang.play()
		_last_beat = beat
