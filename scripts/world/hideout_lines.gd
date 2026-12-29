extends RefCounted
## Sığınak baskınının bütün sözleri. GEÇİCİ: asıl metin Efecan onaylayınca yalnızca bu dosya değişir.

const SERHAN := "Serhan"
const CAPTIVE := "Kervan yamağı"
const CHIEF := "Kara Tamgalı reis"

# --- Köyde teklif ---
const OFFER := [[SERHAN, "İzi buldum. Kanyonda küçük bir kamp. Kara Tamgalılar."], ["Kayra", "Kaç kişi?"],
	[SERHAN, "Dört nöbetçi, bir reis. Bir de esir. Kervandan bir yamak."], ["Kayra", "Seninkilerden biri mi?"], [SERHAN, "Değil. Ama onları görmüş olabilir."]]
const ASK := "Gece bitmeden gireriz. Geliyor musun?"
const GO := "Gidelim"
const LATER := "Sonra"

# --- Kampın başında ---
const ARRIVE := [[SERHAN, "Ateşten uzak dur, eğil, arkalarından yaklaş."], ["Kayra", "Kılıç çekmeyecek miyiz?"],
	[SERHAN, "Yüzleri örtülü. Altında kimin olduğunu bilmiyorum. Bayılt, öldürme."], [SERHAN, "Ben kayalıktayım. Esiri çıkarırsan alırım."]]

# --- Nöbetçiler (baş üstü, kısa) ---
const NOTICE := ["Kim var orada?", "Bir ses duydum.", "Rüzgâr mı o?"]
const CALM := ["Rüzgârmış.", "Kimse yok."]
const SEEN := "Orada! Biri var!"

# --- Esir ---
const FREED := [[CAPTIVE, "Sen kimsin? Sesin onlardan değil."], ["Kayra", "Serhan'la geldim. Kalkabilir misin?"],
	[CAPTIVE, "Serhan mı? Atlılardan biri uykusunda onun adını söyledi."], ["Kayra", "Nerede şimdi?"], [CAPTIVE, "Kuzeye gittiler. On kişi, belki on bir. Yüzleri örtülüydü."],
	[CAPTIVE, "Bir de şunu duydum: Bitig Er karşı durunca ona yarım vurma. Ya tam vur ya bekle."]]

# --- Reis ---
const CHIEF_QUIET := [[CHIEF, "Nöbetçilerim uyuyor. Demek kapıdan değil, gölgeden geldin."], ["Kayra", "Uyandırma. Sen yetersin."]]
const CHIEF_CAUGHT := [[CHIEF, "Ayak sesini kanyonun başından duydum. Hazırım."], ["Kayra", "Ben de."]]

# --- Dönüş ---
const BACK := [[SERHAN, "Yamak uyuyor. Çorbayı bitirmeden uyudu."], ["Kayra", "Anlattı mı?"], [SERHAN, "On kişi, belki on bir. Ben sayıyı biliyorum."],
	["Kayra", "Kuzeye gidiyorlar."], [SERHAN, "Biz de."]]
const BACK_CAUGHT := [[SERHAN, "Biraz gürültülü oldu."], ["Kayra", "Biraz."]]

# --- Yazılar ---
const AIM_CAPTIVE := "Kafesteki esire ulaş."
const AIM_CHIEF := "Reisin çadırına git."
const KEYS := "C: çömel · E: arkadan bayılt"
