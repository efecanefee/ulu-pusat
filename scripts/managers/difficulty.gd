extends RefCounted
## Zorluk ayarı (Ayarlar > Zorluk): Kolay / Normal / Zor. Değer Settings.difficulty'de saklanır.
## Bütün zorluk sayıları burada; dengeyi değiştirmek için yalnızca bu tabloları düzenle.

const NAMES := ["Kolay", "Normal", "Zor"]
const DEFAULT := 1

## Destan'da yapay zekâ seviyesine eklenen pay (0 = ilk öncü, 1 = son şampiyon).
const CAMPAIGN_AI_OFFSET := [-0.15, 0.3, 0.55]
## Serbest maçta yapay zekâ seviyesi.
const FREE_AI_LEVEL := [0.2, 0.65, 1.05]
## Oyuncunun savuruşu rakibe ne kadar yönelir (1 = tam kilit, 0 = yalnızca baktığı yöne).
const SWING_ASSIST := [1.0, 0.55, 0.3]
## Savuruş başında rakibe doğru atılma: menzil (px) ve hız.
const LUNGE_RANGE := [340.0, 190.0, 110.0]
const LUNGE_SPEED := [320.0, 240.0, 180.0]
## Savuruş hazırlığında rakip yön değiştirirse kılıç da dönsün mü (Kolay'da evet).
const RETARGET := [true, false, false]


static func level() -> int:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return DEFAULT
	var st: Node = tree.root.get_node_or_null("Settings")
	if st == null:
		return DEFAULT
	return clampi(int(st.get("difficulty")), 0, NAMES.size() - 1)


static func campaign_ai_level(base: float) -> float:
	return clampf(base + float(CAMPAIGN_AI_OFFSET[level()]), 0.0, 1.4)


static func free_ai_level() -> float:
	return float(FREE_AI_LEVEL[level()])


## Oyuncunun kılıcına zorluğun yardım ayarlarını uygular (rakibin kılıcı tam kilitli kalır).
static func apply_to_player_sword(sword: Object) -> void:
	if sword == null:
		return
	var l := level()
	sword.set("aim_assist", float(SWING_ASSIST[l]))
	sword.set("swing_lunge_range", float(LUNGE_RANGE[l]))
	sword.set("swing_lunge_speed", float(LUNGE_SPEED[l]))
	sword.set("swing_retarget", bool(RETARGET[l]))
