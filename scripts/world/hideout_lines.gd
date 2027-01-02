extends RefCounted
## Sığınak baskınının bütün sözleri (hikaye/arkadaslar/baskin_3d_sozleri_v0.1.txt). Taslak: Efecan okuyunca yalnızca bu dosya değişir.
## Kayadaki gözcü Sadık, kafesteki tuğcu Emir: adlar bu iki sabitten gelir.

const SERHAN := "Serhan"
const SCOUT := "Sadık"
const BEARER := "Emir"
const WATCHMAN := "Aziz"             # Çağan'ın kardeşi: kendi ışığını söndürmez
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
const TRAIL := [[WATCHMAN, "Geç kaldınız."], ["Kayra", "Üç kişi gidecektik."], [WATCHMAN, "Siz üçünüz gidin. Ben ışığı tutarım."],
	[SCOUT, "İzlere basma."], ["Kayra", "Ne arıyorum?"]]
const TRAIL_ASK := "Arama. Bak."
const TRAIL_GO := "Bakayım"
const TRAIL_SKIP := "Sen götür"
## Soru, seçenekler, doğruysa, yanlışsa
const HORSES := ["Kaç at?", ["Dört", "Beş", "Altı"], "Beş. Birinin nalı kırık.", "Beş. Kırık nalı iki kere saydın."]
const FRESH := ["Rüzgâr izi yer. Hangisi doymamış?", ["Soldaki", "Sağdaki", "İkisi de"], "Bu gece geçmişler.", "O dünün izi. İçi kum dolmuş."]
## Durakta dördüncü seçenek: Aziz meşaleyi yere indirip izlerin üstünden geçirir.
const CLOSER := "Aziz, ışığı indir"
const CLOSER_HINT := ["Işığa değil, gölgeye bak. Her at kendi sırasında yürür.", "Kum dolan izin gölgesi kalmaz."]
## İkinci duraktan sonra.
const BROTHER := [[WATCHMAN, "Çağan'ın atı sağ arka ayağını sürürdü. Bu izlerin arasında onunki var mı?"], [SCOUT, "Yok. Olsaydı senden saklamazdım."]]
const FORK := "Kafes atın sırtında gitmez."
const FORK_RIGHT := "Duman kokusu. Yaklaştık."
const FORK_WRONG := "Burada yalnız atlar var. Dön."
const SIDE_WAY := "Yanda bir geçit var. Oradan gir."
const AHEAD := "Önden giderim. Beni kayada bulursun."
const PLANT := [[WATCHMAN, "Meşaleyi buraya dikiyorum."], ["Kayra", "Söndür, görürler."], [WATCHMAN, "Söndürmem. Önü kaya, kamptan görünmez. Dönerken yolu bununla buluruz."]]
const TRAIL_MENU := "Duralım mı?"
const AIM_TRAIL := "İzleri takip et."
const LOOK := "E: İze bak"
const STAND := "E: Kalk"

# --- Kampın başında ---
const ARRIVE := [[SCOUT, "Dört nöbetçi. Bir reis. Bir kafes. Soldaki nöbetçi uyukluyor."], [SERHAN, "Işıktan uzak dur, koşma. Bayılt; kimseyi öldürmüyoruz."], ["Kayra", "Neden?"],
	[SERHAN, "Örtülerin altında kimin yüzü var, bilmiyoruz."], [WATCHMAN, "Ortadaki ateş bende. İşaret ver, söndüreyim."],
	["Kayra", "Sen ışık söndürmezdin."], [WATCHMAN, "Kendiminkini."],
	[SCOUT, "Ben kayadayım. Baykuş bir öterse bekle, iki öterse yürü."]]

# --- Nöbetçiler (baş üstü) ---
const CHAT := ["Rüzgâr mı o?", "Ateşe odun at.", "Kafestekine su verdin mi?", "Reis uyumuyor. Sen de uyuma."]
const NOTICE := "Kim var orada?"
const CALM := ["Tilkiymiş.", "Bana öyle geldi.", "Gece insanla oynuyor."]
const SEEN := "Biri var! Kalkın!"

# --- Gözcü kayadan fısıldar ---
const NOW := "(Baykuş iki kez öter.) Şimdi."
const WAIT := "(Baykuş bir kez öter.) Bekle."
const PASS := "(Baykuş iki kez öter.) Ateşe bakıyor. Geç."
const CAUGHT := "Gördüler. Reis kılıcını aldı."

# --- Aziz (oyuncunun işaretiyle ateşi söndürür) ---
const READY := "Ateşin arkasındayım. İşaretini bekliyorum."
const COMING := "Gördüm. Bende."
const DARK := "Karanlık senin. Yürü."
const LURED := "Devriye durdu, ateşe bakıyor. Kafes boş."
const READY_TENT := "Çadırın önündeki ateş kaldı. O da bende."
const DARK_TENT := "Söndü. Arkanı ben tutarım."
const FIRE_OUT := "Ateş mi söndü?"
const FIRE_CALM := "Başındaki sızmış, odun atmamış."
const FIRE_TENT := "Bu da mı söndü?"
const FIRE_TENT_CALM := "Odunlar yaş."
## Bayıltılanı gören nöbetçi onu sızmış sanır.
const ASLEEP := "Yine mi uyudun?"
const ASLEEP_AFTER := "Reis görmesin."
const DUMMY := "Kafese örtü yığdık. Uyuyor sanırlar."
const WRONG_SIDE := "Kapısı öbür yanda."
const SIGNAL := "F: Aziz'e işaret ver"

# --- Esir ---
const FREED := [["Kayra", "Seni neden böyle giydirmişler?"],
	[BEARER, "Boyların kapısını bana açtırmak için. Tuğcuyu gören, kapıyı ona açar."],
	[SERHAN, "Seni kaybettik sanıyordum."],
	[BEARER, "Beni kaybetmedin. Sadece yanlış yerde aradın."],
	[SERHAN, "On bir kişiydiler. Hepsi önümdeydi."],
	[SERHAN, "Nasıl öldüler?"],
	[BEARER, "Ölmediler."]]
## İki saniye sessizlikten sonra:
const FREED_END := [[BEARER, "Kum dinince ayağa kalktılar. Kara Tamgalılarla birlikte gittiler."],
	[SERHAN, "Zorla mı götürdüler?"],
	[BEARER, "Hayır. Yaralı değillerdi, bağlı değillerdi. Adlarını tek tek söyledim. Hiçbiri dönüp bakmadı."],
	["Kayra", "Neden onlara katıldılar?"],
	[BEARER, "Bilmiyorum. Gözleri açıktı, ama bakan onlar değildi."],
	[BEARER, "Hepsi böyle değil. Konuşanlar kendi isteğiyle gelmiş. Susanların sesi alınmış."],
	[SERHAN, "Yaşıyorlar."],
	[SERHAN, "Emir'i kayaya ben çıkarırım. Sen arkamızı kolla."]]

# --- Reis ---
const CHIEF_QUIET := [[CHIEF, "O kapıyı ben kapattım."], ["Kayra", "Ben açtım."]]
const CHIEF_CAUGHT := [[CHIEF, "Ayak sesini kanyonun ağzından duydum. Gel."], ["Kayra", "Duyduysan kaçsaydın."]]

# --- Dönüş ---
const BACK := [[BEARER, "Bitig Er'i bir kere izledim. Karşı duruşa geçince yarım vuruş işlemez."], [BEARER, "Ya sonuna kadar ger ya hiç vurma."],
	["Kayra", "O elindeki sopa ne?"], [BEARER, "Yedi boyun tuğu. Her boy bir tutam at kılı bağlardı. Reis hepsini kesti."],
	[BEARER, "Sen meydanlara çık. Ben de kazandığın her yerden bir tutam isteyeceğim."], ["Kayra", "Sevinmedin."],
	[SERHAN, "Yaşıyorlar ve eve dönmediler. Hangisine sevineyim, bilemedim."], ["Kayra", "Buluruz."], [SERHAN, "Buluruz. Bugün biri döndü. Bugünlük yeter."]]

## Yakalanıldıysa kafes başındaki konuşma yapılmamıştır: Emir'in haberi köyde söylenir.
const BACK_NEWS := [[SERHAN, "On bir kişiydiler. Hepsi önümdeydi."], [BEARER, "Ölmediler. Kum dinince ayağa kalktılar. Kara Tamgalılarla birlikte gittiler."]]
## Aziz, Emir'e ağabeyini sorar (köyde, öbür dönüş sözlerinden önce).
const BACK_AZIZ := [[WATCHMAN, "Hepsinin adını söylemişsin. Çağan'ınkini de mi?"], [BEARER, "En çok onunkini. En yakınımda oydu."], [WATCHMAN, "Döndü mü?"],
	[BEARER, "Dönmedi. Ama atı bir an yavaşladı."], [WATCHMAN, "Duymuş."]]

# --- Yazılar ---
const AIM_CAPTIVE := "Kafesteki esire ulaş."
const AIM_CHIEF := "Reisin çadırına git."
const KEYS := "C: çömel · Shift: koş (ses çıkarır) · V: göz hizası"
