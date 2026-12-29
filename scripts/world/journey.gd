extends RefCounted
## Yolda olanları köye taşır (sahne değişirken kaybolmasın diye static).

const ROAD := "res://scenes/world/caravan_road.tscn"
const CAMP := "res://scenes/world/camp.tscn"
const VILLAGE := "res://scenes/world/uygur_village.tscn"
const CARAVAN_CLUE := "Bitig Er karşı duruşa geçince ona vurma: darben sana döner."

static var by_road: bool = false        # köye yoldan mı gelindi
static var helped: bool = false         # kervancıya yardım edildi mi
static var village: Dictionary = {}     # 2D talime gidip dönerken köyün durumu (move_errand.gd)


static func reset() -> void:
	by_road = false
	helped = false
	village = {}
