extends Resource
## Kavim (boy) tanımı (GDD §3, hikâye taslağı §5). data/tribes/*.tres dosyalarında durur.
## Dört değer 100 tabanlıdır (100 = Göktürk / nötr). Fiziğe şöyle bağlanır:
##   Güç          → itme gücü: vurduğun rakip ne kadar savrulur (puan değişmez: 1 / 2).
##   Denge        → savrulma direnci (vurulunca daha az savrulursun) ve kendini toparlama gücü.
##   Hava kontrolü→ havada yatay itme ve takla hızı.
##   Savunma      → savunurken ne kadar itildiğin ve kılıcı savunmaya kaldırma hızı.
## Hiçbir değer ±%25'i geçmemeli (hikâye taslağı §7.5).

enum Headgear { POINTED_HELMET, FUR_CAP, ORNATE_CAP, MASK_HELMET, HEADBAND, FELT_HELMET, HAWK_HELMET, WOLF_HELMET }

@export var id: String = "gokturk"
@export var display_name: String = "Göktürkler"
## Seçim ekranında tek satır tanıtım.
@export var tagline: String = ""
@export_multiline var history: String = ""
@export_multiline var in_game: String = ""
@export var playstyle: String = ""
@export var recommended: bool = false

@export_range(75, 125) var power: int = 100
@export_range(75, 125) var balance: int = 100
@export_range(75, 125) var air_control: int = 100
@export_range(75, 125) var defense: int = 100

@export var body_color: Color = Color(0.3, 0.72, 0.95)
@export var accent_color: Color = Color(0.85, 0.7, 0.3)
@export var headgear: Headgear = Headgear.POINTED_HELMET


## Değerleri bir savaşçıya uygular (pusatsız). Pusatlarla birlikte: FighterStats.apply().
func apply_to(fighter: Node) -> void:
	var stats: GDScript = load("res://scripts/equipment/fighter_stats.gd")
	stats.call("apply", fighter, self, [], 0)
