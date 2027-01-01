extends RefCounted
## Zorluk ayarı (Ayarlar > Zorluk): Kolay / Normal / Zor. Değer Settings.difficulty'de saklanır.
## Bütün zorluk sayıları burada; dengeyi değiştirmek için yalnızca bu tabloları düzenle.

const NAMES := ["Kolay", "Normal", "Zor"]
const DEFAULT := 1

## Destan'da yapay zekâ seviyesine eklenen pay (0 = ilk öncü, 1 = son şampiyon).
const CAMPAIGN_AI_OFFSET := [-0.15, 0.55, 0.85]
## Serbest maçta yapay zekâ seviyesi.
const FREE_AI_LEVEL := [0.2, 0.95, 1.3]
## Oyuncunun savuruşu rakibe ne kadar yönelir (1 = tam kilit, 0 = yalnızca baktığı yöne).
## 2027-01-01: vuruş hissi bütün zorluklarda 1.0'daki gibi (tam kilit, uzun atılma); zorluk rakipten gelir.
const SWING_ASSIST := [1.0, 1.0, 1.0]
## Savuruş başında rakibe doğru atılma: menzil (px) ve hız.
const LUNGE_RANGE := [340.0, 340.0, 340.0]
const LUNGE_SPEED := [320.0, 320.0, 320.0]
## Savuruş hazırlığında rakip yön değiştirirse kılıç da dönsün mü (Kolay'da evet).
const RETARGET := [true, true, true]
## Art arda savurma yorgunluğu: tuşa durmadan basınca hazırlık uzar (rakip görüp savunur). 0 = yok.
const SPAM_FATIGUE := [0.0, 0.0, 0.0]
## Yapay zekânın savunma/karşılık şanslarına eklenen pay.
const AI_DEFENSE_BONUS := [0.0, 0.11, 0.18]
## Rakibin, oyuncunun tekrar ettiği saldırıyı öğrenme hızı (enemy_ai.gd okuma). 0 = öğrenmez.
const LEARN_RATE := [0.4, 1.0, 1.3]


## Yapay zekâ ayarlarına zorluğun savunma payını ekler.
static func boost_ai(s: Dictionary) -> Dictionary:
	var b: float = float(AI_DEFENSE_BONUS[level()])
	s["learn_rate"] = float(LEARN_RATE[level()])
	for k in ["block_chance", "parry_chance", "punish_chance", "counter_chance"]:
		if s.has(k):
			s[k] = clampf(float(s[k]) + b, 0.0, 0.9)
	return s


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
	sword.set("spam_fatigue", float(SPAM_FATIGUE[l]))
