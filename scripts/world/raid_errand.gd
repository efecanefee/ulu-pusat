extends Node
## Köyde sığınak baskını: Serhan'ın konuşmaları bitince kampı anlatır, "Gidelim" denince iz sürülür (trail.gd), sonra kampa girilir (hideout.gd).
## Uygur maçından önce yapılır: kurtarılan tuğcu Bitig Er'in Karşı Duruş'unu anlatır. İsteğe bağlıdır, arena kapısını kapatmaz.

const Journey := preload("res://scripts/world/journey.gd")
const Lines := preload("res://scripts/world/hideout_lines.gd")
const WorldLoader := preload("res://scripts/world/world_loader.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const StoryPlate := preload("res://scripts/world/story_plate.gd")


const CALL := "Serhan seninle konuşmak istiyor."

var village: Node3D
var bearer: Folk                      # kurtarılan Emir (yalnızca baskından dönülen gelişte)
var _mode: String = ""                # "" | oneri | evet | donus
var _ring: Dictionary = {}            # dönüşte konuşanlar: ad -> gövde
var _way: Array = []
var _speaker: String = ""
var _asking: bool = false
var _told: bool = false               # çağrı yazısı gösterildi


func build(to: Node3D) -> void:
	village = to
	village.talk.chosen.connect(_chosen)
	if Journey.raid_back:
		_bearer.call_deferred()


## Serhan'ın söyleyeceği baskın sözü var mı?
func waiting() -> bool:
	var s: Dictionary = village.company.serhan
	return Journey.raid_back or (s["said"] >= s["talks"].size() and not Journey.raid_won())


func busy() -> bool:
	return _mode != ""


func pick_lines(f: Dictionary) -> bool:
	_mode = ""
	if (f != village.company.serhan and not (Journey.raid_back and f == village.company.aziz)) or not waiting():
		return false
	_mode = "donus" if Journey.raid_back else "oneri"
	f["def"]["lines"] = (Lines.BACK_NEWS if Journey.raid_caught else []) + Lines.BACK_AZIZ + Lines.BACK if Journey.raid_back else Lines.OFFER
	return true


func spoke(_d: Dictionary) -> bool:
	match _mode:
		"oneri":
			_asking = true
			village.player.locked = true
			village.talk.ask(Lines.SERHAN, Lines.ASK, [Lines.GO, Lines.LATER])
			return true
		"evet":
			_mode = ""
			village.errand.save()
			village._leaving = true
			village.player.locked = true
			var tw: Tween = create_tween()
			StoryPlate.into(tw, self, "nal_kece", StoryPlate.HOLD, true)      # atların nalına keçe sararlar
			tw.tween_callback(func() -> void: WorldLoader.open(get_tree(), Journey.TRAIL, "Kanyona gidiliyor"))
			return true
		"donus":
			_mode = ""
			for n: String in _ring:
				_ring[n].talking = false
			Journey.raid_back = false
			village.company._path = _way
			village.clues["tugcu"] = true
			village.talk.clues(village.clues.size(), village.clue_total())
			village.errand.open_page("karsi_durus")
			return true
	return false


func _chosen(i: int) -> void:
	if not _asking:
		return
	_asking = false
	village.player.locked = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if i == 0:
		_mode = "evet"
		village.company.serhan["def"]["lines"] = Lines.YES
		village._begin(village.company.serhan)
	else:
		_mode = ""
		village.company.say(village.company.serhan["root"], Lines.NO)


## Kurtarılan tuğcu Serhan'ın yanında durur; tuğunun kılları kesiktir.
func _bearer() -> void:
	var s: Node3D = village.company.serhan["root"]
	var f := Folk.new()
	bearer = f
	village.add_child(f)
	f.build("dost", "nobet")
	f.position = s.position + Vector3(-1.25, 0, -0.55)
	f.rotation.y = s.rotation.y
	village.company.carry_banner(f, f, 0)
	var a: Node3D = village.company.aziz["root"]              # Aziz haberi duymaya gelir; konuşma bitince nöbet turuna yürür
	a.position = s.position + Vector3(1.25, 0, -0.55)
	a.rotation.y = atan2(-1.5, -0.9)
	f.rotation.y = atan2(1.5, -0.9)
	village.player.position = s.position + Vector3(-0.1, 0.15, -2.6)      # Kayra üçünün karşısında başlar
	village.player.yaw = PI
	village.player.face(Vector3(0, 0, 1))
	_way = village.company._path                              # Serhan da haber verilene kadar kapıda bekler
	village.company._path = []
	_ring = {Lines.SERHAN: village.company.serhan["body"], Lines.BEARER: f, Lines.WATCHMAN: village.company.aziz["body"]}
	village.talk.toast("Emir kurtuldu. Serhan'la konuş.")


## Dönüşte üç kişi konuşur: kamera ve ağız sıradaki konuşana döner.
func _turn_to_speaker() -> void:
	var who: String = village.talk.speaker()
	if who == _speaker:
		return
	_speaker = who
	for n: String in _ring:
		_ring[n].talking = n == who
	if _ring.has(who):
		village.player.face(_ring[who].global_position - village.player.global_position)


func _process(_delta: float) -> void:
	if _mode == "donus" and village.talk.active:
		_turn_to_speaker()
	if not _told and village.company.serhan["said"] >= village.company.serhan["talks"].size() and waiting() and not Journey.raid_back and not village.talk.active and not village.errand.page:
		_told = true
		village.talk.toast(CALL)
