extends RefCounted
## Sığınak baskınının bütün sözleri (hikaye/arkadaslar/baskin_3d_sozleri_v0.1.txt). Taslak: Efecan okuyunca yalnızca bu dosya değişir.
## Kayadaki gözcü Sadık, kafesteki tuğcu Emir: adlar bu iki sabitten gelir.

const SERHAN := "Serhan"
const SCOUT := "Sadık"
const BEARER := "Emir"
const CHIEF := "Reis"
const GUARD := "Nöbetçi"

# --- Köyde öneri ---
const OFFER := [[SERHAN, "Sadık kanyonda taze iz bulmuş. Bir de araba tekeri."], ["Kayra", "Kara Tamgalılar mı?"], [SERHAN, "Onlar. Arabanın yanında yalın ayak izi var. Birini götürüyorlar."],
	["Kayra", "Kaç kişi gidiyoruz?"]]
const ASK := "Üç. Fazlasını duyarlar. Yol senin, karar senin."
const GO := "Gidelim"
const LATER := "Sonra"
const YES := [[SERHAN, "Atın nalına keçe sar. Çanımı nasıl susturduysam öyle."]]
const NO := "Buradayım. Ama o iz sabaha kalmaz."

# --- İz sürme (trail.gd) ---
const TRAIL := [[SCOUT, "İzlere basma."], ["Kayra", "Ne arıyorum?"]]
const TRAIL_ASK := "Arama. Bak."
const TRAIL_GO := "Bakayım"
const TRAIL_SKIP := "Sen götür"
## Soru, seçenekler, doğruysa, yanlışsa
const HORSES := ["Kaç at?", ["Dört", "Beş", "Altı"], "Beş. Birinin nalı kırık.", "Beş. Kırık nalı iki kere saydın."]
const FRESH := ["Rüzgâr izi yer. Hangisi doymamış?", ["Soldaki", "Sağdaki", "İkisi de"], "Bu gece geçmişler.", "O dünün izi. İçi kum dolmuş."]
const FORK := "Kafes atın sırtında gitmez."
const FORK_RIGHT := "Duman kokusu. Yaklaştık."
const FORK_WRONG := "Burada yalnız atlar var. Dön."
const SIDE_WAY := "Yanda bir geçit var. Oradan gir."
const AHEAD := "Önden giderim. Beni kayada bulursun."
const TRAIL_MENU := "Duralım mı?"
const AIM_TRAIL := "İzleri takip et."
const LOOK := "E: İze bak"
const STAND := "E: Kalk"

# --- Kampın başında ---
const ARRIVE := [[SCOUT, "Dört nöbetçi, bir reis, bir kafes. Soldaki uyukluyor."], [SERHAN, "Işıktan uzak dur, koşma. Bayılt, öldürme."], ["Kayra", "Neden?"],
	[SERHAN, "Örtünün altında kimin yüzü var, bilmiyoruz."]]

# --- Nöbetçiler (baş üstü) ---
const CHAT := ["Rüzgâr mı o?", "Ateşe odun at.", "Kafestekine su verdin mi?", "Reis uyumuyor. Sen de uyuma."]
const NOTICE := "Kim var orada?"
const CALM := "Tilkiymiş."
const SEEN := "Biri var! Kalkın!"

# --- Gözcü kayadan fısıldar ---
const NOW := "Şimdi."
const WAIT := "Bekle. Dönüyor."
const PASS := "Sağdaki ateşe bakıyor. Geç."
const CAUGHT := "Gördüler. Reis kılıcını aldı."

# --- Esir ---
const FREED := [["Kayra", "Seni neden böyle giydirmişler?"], [BEARER, "Boyların kapısını bana açtıracaklardı. Tuğcuyu gören kapıyı açar."],
	[SERHAN, "Seni gömdüm sanıyordum."], [BEARER, "Boş mezara taş dikmişsindir, Serhan."], [SERHAN, "On bir kişiydiler."],
	[BEARER, "Biliyorum. Önümde duran onlardı. Ölmediler."]]
## İki saniye sessizlikten sonra:
const FREED_END := [[BEARER, "Kum dinince kalktılar, Kara Tamgalılarla gittiler. Adlarını tek tek bağırdım. Hiçbiri dönmedi."], ["Kayra", "Neden?"],
	[BEARER, "Bilmiyorum. Yaralı da değildiler, bağlı da."], [SERHAN, "Yaşıyorlar."], [SERHAN, "Emir'i kayaya ben çıkarırım. Sen arkamızı kolla."]]

# --- Reis ---
const CHIEF_QUIET := [[CHIEF, "O kapıyı ben kapattım."], ["Kayra", "Ben açtım."]]
const CHIEF_CAUGHT := [[CHIEF, "Ayak sesini kanyonun ağzından duydum. Gel."], ["Kayra", "Duyduysan kaçsaydın."]]

# --- Dönüş ---
const BACK := [[BEARER, "Bitig Er'i bir kere izledim. Karşı duruşa geçince yarım vuruş işlemez."], [BEARER, "Ya sonuna kadar ger ya hiç vurma."],
	["Kayra", "O elindeki sopa ne?"], [BEARER, "Yedi boyun tuğu. Her boy bir tutam at kılı bağlardı. Reis hepsini kesti."],
	[BEARER, "Sen meydanlara çık. Ben de kazandığın her yerden bir tutam isteyeceğim."], ["Kayra", "Sevinmedin."],
	[SERHAN, "Yaşıyorlar ve eve dönmediler. Hangisine sevineyim, bilemedim."], ["Kayra", "Buluruz."], [SERHAN, "Buluruz. Bugün biri döndü. Bugünlük yeter."]]

# --- Yazılar ---
const AIM_CAPTIVE := "Kafesteki esire ulaş."
const AIM_CHIEF := "Reisin çadırına git."
const KEYS := "C: çömel · Shift: koş (ses çıkarır)"
