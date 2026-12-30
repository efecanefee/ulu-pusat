extends Node
## Köyde sığınak baskını: Serhan'ın konuşmaları bitince kampı anlatır, "Gidelim" denince iz sürülür (trail.gd), sonra kampa girilir (hideout.gd).
## Uygur maçından önce yapılır: kurtarılan tuğcu Bitig Er'in Karşı Duruş'unu anlatır. İsteğe bağlıdır, arena kapısını kapatmaz.

const Journey := preload("res://scripts/world/journey.gd")
const Lines := preload("res://scripts/world/hideout_lines.gd")
const WorldLoader := preload("res://scripts/world/world_loader.gd")
const Folk := preload("res://scripts/world/folk_body.gd")


const CALL := "Serhan seninle konuşmak istiyor."

var village: Node3D
var _mode: String = ""                # "" | oneri | evet | donus
var _aziz: Dictionary                 # haberi duymaya nöbetinden gelir
var _post: Vector3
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
	if f != village.company.serhan or not waiting():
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
			WorldLoader.open(get_tree(), Journey.TRAIL, "Kanyona gidiliyor")
			return true
		"donus":
			_mode = ""
			Journey.raid_back = false
			if not _aziz.is_empty():                       # haberi aldı, nöbetine döner
				_aziz["root"].position = _post
				_aziz["root"].rotation.y = _aziz["turn"]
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
	village.add_child(f)
	f.build("dost", "nobet")
	f.position = s.position + Vector3(-1.1, 0, 0.5)
	f.rotation.y = s.rotation.y
	village.company.carry_banner(f, f, 0)
	for p: Dictionary in village.folk:
		if p["def"]["id"] == "aziz":
			_aziz = p
			_post = p["root"].position
			p["root"].position = f.position + Vector3(-0.5, 0, 1.25)
			p["root"].rotation.y = atan2(0.5, -1.25)
	village.talk.toast("Emir kurtuldu. Serhan'la konuş.")


func _process(_delta: float) -> void:
	if not _told and village.company.serhan["said"] >= village.company.serhan["talks"].size() and waiting() and not Journey.raid_back and not village.talk.active and not village.errand.page:
		_told = true
		village.talk.toast(CALL)
