extends Resource
## Pusat (ekipman) tanımı (hikâye taslağı §7.5). data/equipment/*.tres dosyalarında durur.
## Üç yuva: zırh, kabza, miğfer. Kılıç her zaman Pusat'tır; yalnızca kabzası değişir.
## Değerler yüzde puandır (+15 = %15 daha iyi). Kural: artıların toplamı eksilerin toplamına eşit.
## Boy değerleriyle toplanır; hiçbir özellik ±%25'i geçemez (FighterStats uygular).
## Puan değerleri (1 / 2) hiçbir pusatla değişmez.

enum Slot { ARMOR, HILT, HELMET }

@export var id: String = "oba_zirh"
@export var display_name: String = "Oba zırhı"
@export var slot: Slot = Slot.ARMOR
## "hafif", "orta", "ağır"
@export var weight: String = "orta"
## Hangi boyun şampiyonundan gelir ("" = oba, başlangıç parçası).
@export var tribe_id: String = ""
@export_multiline var description: String = ""
## Görünüş: zırh deseni (0 oba, 1 deri, 2 pullu), kabza (0 oba, 1 hafif, 2 ağır) ya da
## miğfer başlığı (-1 = boyun kendi başlığı, diğerleri TribeData.Headgear).
@export var style: int = 0
## Özel yetenek (scripts/equipment/gear_abilities.gd): "" yok, "double_jump", "scale_shield",
## "quick_chain", "guard_breaker", "wolf_howl", "fearless", "falcon_dive".
@export var ability: String = ""

@export_group("Etkiler (yüzde puan)")
## Havada yatay itme ve takla.
@export var air_control: int = 0
## Yerde yürüme hızı ve ivmesi.
@export var move_speed: int = 0
## Savrulma direnci: vurulunca daha az savrulma.
@export var knockback_resist: int = 0
## Savunma sağlamlığı: savunurken daha az itilme.
@export var guard_sturdiness: int = 0
## Savuruş hızı.
@export var swing_speed: int = 0
## Güç biriktirme süresi (eksi = daha çabuk dolar, yani iyi).
@export var charge_time: int = 0
## İtme gücü: vurduğun rakibin savrulması.
@export var knockback_power: int = 0
## Menzil: bıçak boyu.
@export var reach: int = 0
## Doğrulma hızı (kendini toparlama).
@export var recover_speed: int = 0
## Savunmaya geçiş hızı.
@export var guard_speed: int = 0
## Kütle (ağır zırh trambolinde daha çok çöker).
@export var mass: int = 0

const STAT_KEYS := ["air_control", "move_speed", "knockback_resist", "guard_sturdiness", "swing_speed",
	"charge_time", "knockback_power", "reach", "recover_speed", "guard_speed", "mass"]
const STAT_NAMES := {
	"air_control": "Hava kontrolü", "move_speed": "Hareket hızı", "knockback_resist": "Savrulma direnci",
	"guard_sturdiness": "Savunma sağlamlığı", "swing_speed": "Savuruş hızı",
	"charge_time": "Güç biriktirme süresi", "knockback_power": "İtme gücü", "reach": "Menzil",
	"recover_speed": "Doğrulma hızı", "guard_speed": "Savunmaya geçiş", "mass": "Kütle",
}


## Sıfır olmayan etkiler: [[ad, değer], ...]
func get_effects() -> Array:
	var out: Array = []
	for k in STAT_KEYS:
		var v: int = get(k)
		if v != 0:
			out.append([STAT_NAMES[k], v, k])
	return out
