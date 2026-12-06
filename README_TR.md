# SON EKLER (6 Aralık 2026 gece)

- Kılıç savurma sesi eski hâline döndü.
- Kendi müziğin: assets/audio/music içine aynı adla .ogg/.mp3/.wav (bkz. OKU_BENI.txt).
- Hikâye seslendirmesi: assets/voice/<sahne>_<sayfa>.ogg varsa sayfa açılınca çalar, müzik kısılır (bkz. assets/voice/OKU_BENI.txt).

# SON GÜNCELLEME (6 Aralık 2026 akşam): Steam hazırlığı tamamlandı

- Hikâye: bütün sahnelerin kitap tarzında resmi var; yazı paneli büyük ve okunaklı, uzun sayfalar kendiliğinden bölünüyor. İngilizce hikâye: data/story/hikaye_en.txt.
- Başarımlar (15) ve istatistikler: ana menü > Başarımlar. Kayıt user://achievements.cfg.
- Ses: kopuz ve kam davulu benzetimiyle müzikler (assets/audio/music: bozkir, savas, kut, hikaye) ve yeni efektler.
- Arayüz: menü ekranlarında kapak arka planı, kavim kartlarında ve turnuva haritasında boyların arena resimleri, boyalı logo.
- Windows .exe: Project > Export > Windows Desktop (export_presets.cfg hazır, simge assets/ui/icon.ico). Ayrıntı: proje dosyalarında steam/STEAM_HAZIRLIK.md.

# ULU PUSAT — Prototip

## Ayarlar menüsü ve gamepad

- **Ayarlar** (ana menü ve Esc menüsünde): genel ses, müzik, efekt sesi; tam ekran, pencere boyutu
  (1280x720 - 2560x1440), dikey eşitleme; tuş atama (sola, sağa, zıpla, dalış, savur) ve "Tuşları sıfırla".
  Kayıt `user://settings.cfg`. Kod: `scripts/managers/settings.gd` (otomatik yüklenir), `scripts/ui/settings_panel.gd`.
- **Gamepad:** sol çubuk ya da yön tuşları hareket, A zıpla, B ya da çubuk aşağı dalış, X ya da sağ tetik savur
  (basılı tut = güç topla), RB ya da sol tetik savun, Start duraklat. Menülerde A seç, yön tuşları gezin.
- **Dil / Language:** Ayarlar'da Türkçe / English. Arayüz çevirisi `data/lang/en.txt` ("Türkçe = English" satırları,
  ekledikçe oyun kendiliğinden kullanır). Hikâye için `data/story/hikaye_en.txt` varsa İngilizcede o okunur
  (henüz yok). Kalan: sayı içeren yazılar, ders/teçhizat/boy açıklamaları ve hikâyenin çevirisi.
- **Boyalı arenalar:** `assets/arena/<boy>.png` varsa arena o resmi gösterir.

## Saç ve sakal: karakterler birbirinden ayrılır

- Her savaşçının saçı (kısa, uzun, örgü) ve sakalı (yok, bıyık, sakal) olabilir; renkler de değişir.
- **Kayra** örgülü (kitap kapağındaki gibi). **Kadınlar** (Umay, Künay, şampiyon Aybike, öncü Bilgesu) uzun saçlı
  ya da örgülü, sakalsız. **Kara Tolun** ak saçlı ve sakallı. Diğer rakiplerin saçı/sakalı adına göre sabit;
  serbest maçta her maç rastgele.
- Hikâye çizimlerinde de: Kutluğ ak sakallı, Bilge İnal kır sakallı, beyler bıyıklı.
- Kadın adları listesi: `scripts/progression/campaign.gd` → `FEMALE_NAMES`.

## Aşama 9 devam: vuruş efektleri, boy arenaları, menü görünümü

- **Kılıç izi:** hızlı savuruşta bıçağın arkasında solan beyaz şerit (dolu güçte turuncu). Kapatmak için kılıçta
  `Trail Enabled`.
- **Vuruş parlaması:** isabette genişleyen halka ve dört köşeli ışık (kılıç kılıca çarpınca mavi).
- **İniş tozu:** sert yere inişte ayakların altından toz kalkar (`Landing Dust Speed`).
- **Boylara özel arenalar** (`scripts/arena/arena_backdrop.gd`): Göktürk yazıt taşları, Uygur fenerli şehir
  meydanı, Hun atlı ordugâhı, Kıpçak taş heykelli tepe, Peçenek nehir geçidi, Karluk dağ kalesi, Selçuklu
  çinili avlu; final bulutların üstünde Kut Arenası; antrenman gece obası. Destan'da turnuvanın boyu,
  serbest maçta rakibin boyu. Çarpışma ve oynanış aynı.
- **Ana menü:** kitap kapağı sağda, bulanık hâli arka planda.
- **Menü görünümü:** tüm düğmeler koyu zemin, altın kenarlı; yazılar gölgeli (`assets/ui/ulu_theme.tres`,
  Proje Ayarları > GUI > Theme).

## Aşama 9 başladı: kitap resimleri hikâyede, karakterler daha özenli

- **Hikâye resimleri:** kitap için Figma'da yapılan 14 resim `assets/story/*.jpg` olarak hikâye sahnelerine kondu.
  Resimli sayfada resim tüm ekranı kaplar, yavaşça yakınlaşır; yazı altta koyu gölgenin üstünde durur.
  Resmi olmayan sahneler kodla çizilmeye devam eder.
- **Karakterler:** kol ve bacaklarda kenar çizgisi ve ışık, omuzdan bele daralan gölgeli gövde, yüzde göz, kaş,
  burun, kulak ve ağız. Fizik değişmedi.

---

## Yeni hikâye (v1.0), 17 yeni sahne, Gizli Son

- **Yeni metin:** `data/story/hikaye.txt` artık onaylanan v1.0 hikâye (Gizli Son sahneleri `intro_gizli` ve
  `ending_c` dahil).
- **Yeni sahneler (kodla çizildi):** kırık hatıra (rüya ve tam hâli), rüya, ustanın hatırası, yedi boyun savaşı,
  yoldaki adam, Baş-Kam'ın gölgesi, itiraf, Kara Tolun'un yüzü, Umay'ın oku, iki ozan sonu, buzdaki mühür ve
  Gizli Son'un 4 sahnesi. Rüya ve hatıra sahneleri soluk mavi-mor, dalgalı ve kenarları kararmış.
  Küçük ekler: ozanın yüzü gölgede, ocak taşlarında izler, kurdun boynunda kiriş düğümü, zırhta çatlak mühür.
- **Son seçimi:** başlık "Ulu Pusat elinde"; düğmeler "Gücü bırak (Destan Sonu)" ve "Gücü kuşan (Karanlık Son)".
- **Gizli Son:** görülen sonlar `[meta] seen_endings` içinde saklanır ve yeni destanda silinmez. Destan ve
  Karanlık Son'un ikisi de görüldüyse yeni destanda açılışın ilk iki sayfası yerine `intro_gizli` gelir ve
  seçim ekranında üçüncü düğme **"Tahtı da bırak"** çıkar.

---

## Daha sakin tempo, ölçülü savrulma

- **Tempo:** maç ve antrenman %85 hızda akar (`scripts/managers/game_speed.gd` → `SCALE`). Her şey birlikte
  yavaşlar, his aynı kalır. 1.0 = eski hız.
- **Savrulma sınırlı:** bir vuruş rakibe en fazla 520 px/s hız verir (dolu güçte 720). İtme 6 → 4.
  Boy ve teçhizat farkları birlikte en fazla ±%40 etkiler. Darbenin yalnızca %30'u gövdeyi döndürür.
  Ayarlar kılıçta: `Knockback Multiplier`, `Max Knockback Speed`, `Knockback Spin`.
- **Hata önleyici:** hiçbir savaşçı 1500 px/s hızı ve saniyede 16 radyan dönüşü geçemez (duvardan geçme,
  arenadan fırlama, çılgınca dönme olmaz).
- Vuruş duraklaması biraz uzun (0.09 → 0.11 sn): darbe daha "oturur".

---

## Görsel hikâye, otomatik ders geçişi, oyuncu/rakip ayrımı

- **Hikâye ekranları artık görsel:** üstte sahne (Kayra, Umay, Kutluğ, Bilge İnal, Kara Tolun, obalar, ateş,
  bozkurt, Kut Arenası...), altta yazı. Çizimler kodla yapılır (`scripts/ui/story_art.gd`). Kendi çizimini
  koymak istersen `assets/story/` klasörüne sahne adıyla PNG koy (liste: `assets/story/OKU_BENI.txt`).
- **Hikâye metinleri `data/story/hikaye.txt` dosyasında.** Oyun bu dosyayı doğrudan okur: Not Defteri ile aç,
  değiştir, kaydet, F5. Kurallar dosyanın başında yazıyor.
- **Antrenman:** ders geçilince 2.5 sn sonra kendiliğinden sonraki derse geçer (N'ye basmak gerekmez).
- **Oyuncu ve rakip karışmaz:** oyuncunun başında altın renkli **SEN** ve ok; rakibin başında adı.
  Rakip aynı boydansa daha koyu tonda ve gümüş süslü; Destan'da her rakibin rengi adına göre biraz farklı.
- **Teçhizat görünür:** hafif deri zırh kol ve uyluklarda kahverengi, ağır pullu zırh kol ve bacaklarda metal görünür
  (miğfer ve kabza zaten görünüyordu).

---

## Aşama 8: Destan (Başbuğluk Toyu) ve hikâye

Oyun artık **ana menüyle** açılır: **Destan**, Serbest maç, Antrenman, Teçhizat.

- **Destan:** ozanın anlattığı açılış (Perde 0–4) → yemin edeceğin boyu seç → **turnuva haritası**.
  7 turnuva: önce kendi boyun, sonra Peçenek → Uygur → Kıpçak → Hun → Karluk → Göktürk → Selçuklu
  (senin boyun listeden çıkar). Her turnuvada 3 öncü (10 puan) + Boy Şampiyonu (20 puan). En sonda
  **Kara Tolun** (20 puan). Toplam 29 maç. Kaybedersen aynı maçı tekrar oynarsın.
- **Şampiyonu yenince:** o boyun tamgası + teçhizatı açılır. Teçhizat **her yerde** yalnızca böyle açılır
  (test için `equipment.gd` → `PROTOTYPE_ALL_UNLOCKED = true`). Tamgalar Pusat'ın gizli gücünü artırır.
- **"Pusat"** yalnızca Bilge İnal'in verdiği efsanevi kılıçtır; ödüllerin adı **teçhizat**.
- **Zorluk** turnuva sırasıyla artar (rakibin boyuyla değil). Şampiyonların tarzı farklı: Kangar Alp zıplar,
  Bitig Er karşı vurur, Kurtbay saldırgan, Dağbars güç biriktirir, Aybike savunur, Işbara Alp dengeli,
  Ilgaz Bey havadan gelir. Ayarlar: `scripts/progression/campaign.gd` → `ai_settings()`.
- **Hikâye ekranları** turnuvalar arasında (ara olaylar, 4. boydan sonra Büyük Sır), finalden önce ve sonra.
  Final: 10 puandan sonra kara duman (daha saldırgan), 5 sn sonra **Umay'ın oku** Kara Tolun'u 2.5 sn sersemletir.
  Zaferden sonra seçim: **Destan Sonu** ya da **Karanlık Son**.
- Kayıt `user://progress.cfg` içinde `[campaign]`. Ana menüdeki "Yeni destan" ilerlemeyi ve açılan teçhizatı sıfırlar.

| Dosya | Görevi |
|---|---|
| `scripts/progression/campaign.gd` | Maç zinciri, şampiyonlar, öncüler, zorluk, kayıt |
| `scripts/progression/story_data.gd` | Hikâye metinleri (değiştirmesi kolay) |
| `scenes/main/main_menu.tscn`, `scripts/ui/main_menu.gd` | Ana menü |
| `scenes/main/story.tscn`, `scripts/ui/story_screen.gd` | Hikâye ekranı ve son seçimi |
| `scenes/main/campaign_map.tscn`, `scripts/ui/campaign_map.gd` | Turnuva haritası |

---

## Oyun hissi iyileştirmeleri

1. **Tuş hafızası:** W yere değmeden 0.15 sn önce basılsa da yere değince zıplar (`Jump Buffer Time`);
   kenardan/trambolinden ayrıldıktan 0.1 sn sonrasına kadar hâlâ zıplanır (`Coyote Time`).
   Savuruş sürerken basılan Space/sol tık 0.2 sn hatırlanır, savuruş bitince sıradaki başlar (`Swing Buffer Time`).
2. **Daha çabuk savuruş:** hazırlık en fazla 0.25 sn (önce 0.45), vuruş 0.18 sn (önce 0.22), kılıç daha sert döner.
3. **Gevşeme:** kollar/bacaklar yalnızca puanlık vuruşta (savunmasız, ≥300 px/s) ve 0.3 sn gevşer (önce her değişte 0.6 sn).
4. **Takla:** havada dönüş daha hızlı (tork 22→30, en yüksek dönüş 9→11.5); iniş yardımı daha geç
   (0.35→0.22 sn) ve kendiliğinden doğrulma 0.8 sn sonra, böylece taklayı sen bitirirsin.
5. **Rakibe çeşit** (`EnemyAI` → Çeşitlilik): aldatma (adım atıp geri çıkar, %20), havadan saldırı (%20),
   savuruşundan geri kaçıp karşı vuruş (%50), savunduktan sonra hemen karşı vuruş (%60).

---

## Uzun bacaklar, kırmızı kenar, uzun ağır çekim

- **Yerçekimi eski hâlinde** (`Gravity Multiplier = 1.0`).
- **Bacaklar ve kollar uzun:** bacak parçası 16 → 21, kol parçası 13 → 16. Ayaklar yine fizik kutusunun
  altında; gövde ve baş 10 birim yukarıda çizilir (`FighterArt.BODY_LIFT`). Fizik gövdesi değişmedi,
  zıplama aynı. Kol ve bacak parçaları ağırlıksız olduğu için zıplamayı etkilemez.
- **Vurulunca yalnızca dış silüet kırmızı** yanar, 0.45 sn: bütün parçaların arkasına biraz büyütülmüş
  kırmızı bir kopya çizilir (`HurtOutline`), parçaların iç çizgileri ve birleşme yerleri kırmızı olmaz.
  Savunmayla karşılanan vuruşta yanmaz.
- Savaşçılar artık arenanın önünde çizilir (z 10); arkadaki kol ve bacak arka planın arkasında kaybolmaz.
- **Ağır çekim daha uzun:** düşürme 1.8 sn, güçlü vuruş yaklaşık 1.1 sn (ilk hâlinin 3 katı).

---

## Ağır çekim ve kamera yakınlaşması

- Güçlü vuruştan ve düşürmeden sonraki ağır çekim uzatıldı (güncel süreler yukarıda).
- **Her vuruşta kamera biraz yakınlaşır** ve vuruş noktasına doğru kayar, sonra yavaşça geri açılır.
  Ağır çekimde daha çok yakınlaşır (%20). Kamera arena dışını göstermez.
- Ayarlar: `HitFeedback` düğümünde **Yakınlaşma** grubu (`Zoom Hit`, `Zoom Slowmo`, `Zoom Follow`),
  maç süresi `MatchManager` → `Knockdown Slowmo Time`.

---

## Ağırlık ve boy farkları oynanışta hissedilir

- **Zıplama hissi temel hâlinde** (kol-bacak düzeltmesindeki gibi). Boy değerleri ve hafif zırh zıplamayı,
  yerçekimini ve trambolin fırlatmasını **değiştirmez**; kimse eskisinden yükseğe uçmaz.
- **Yalnızca ağır zırh ağırlaştırır:** Hun pullu zırhı (kütle +%15) trambolinde daha çok çöker, yaklaşık
  %22 daha hızlı düşer, yaklaşık %15 daha alçak zıplar ve havada daha az döner/yön değiştirir.
- **Boy ve pusat değerlerinin etkisi 2 katı** (`FEEL = 2.0`): hava kontrolü, dönüş, hareket hızı, savrulma,
  itme gücü vb. Örn. hava 88 olan Hun havada yaklaşık %24 daha az kontrol eder.
- Ayarlar `scripts/equipment/fighter_stats.gd` başında: `FEEL`, `WEIGHT_GRAVITY`, `WEIGHT_JUMP`.

---

## Aşama 7: Pusatlar (ekipman)

Kavim seçim ekranında **Pusatlar (P)** ya da Esc menüsünde **Pusatlar**. Üç yuva var: **zırh, kabza,
miğfer**. Kılıç her zaman Pusat'tır, yalnızca kabzası değişir. Her yuvada nötr bir "oba" parçası
ve boyların armağanları var. Her pusat bir şeyi artırır, bir şeyi **aynı ölçüde** azaltır (+25 / −25);
boy değerleriyle birlikte hiçbir özellik ±%25'i geçmez. Puanlar (1 / 2) hiçbir pusatla değişmez.

| Pusat | Yuva | Artı | Eksi |
|---|---|---|---|
| Peçenek hafif deri zırhı | Zırh (hafif) | Hava +15, hareket +10 | Savrulma direnci −15, savunma sağlamlığı −10 (kütle −%15: trambolinde daha az çöker) |
| Hun ağır pullu zırhı | Zırh (ağır) | Savrulma direnci +15, savunma sağlamlığı +10 | Hava −15, hareket −10 (kütle +%15: daha çok çöker, hızlı düşer, alçak zıplar) |
| Uygur hafif kabzası | Kabza (hafif) | Savuruş hızı +15, güç %10 daha çabuk dolar | İtme gücü −15, menzil −10 |
| Karluk ağır kabzası | Kabza (ağır) | İtme gücü +15, menzil +10 | Savuruş hızı −15, güç %10 daha geç dolar |
| Göktürk kurt başlı miğferi | Miğfer (hafif) | Doğrulma +15, savunmaya geçiş +10 | Savrulma direnci −15, hareket −10 |
| Kıpçak yüz maskeli miğferi | Miğfer (ağır) | Savrulma direnci +15, savunmaya geçiş +10 | Doğrulma −15, hava −10 |
| Selçuklu çakır kanatlı miğferi | Miğfer (orta) | Savunma sağlamlığı +15, savuruş hızı +10 | Hava −15, doğrulma −10 |

Pusatlar görünüşü de değiştirir: deri yelek / metal pullar, ince ya da topuzlu kabza, miğfer şekli.
**Prototip:** şimdilik bütün pusatlar açık; Aşama 8'de her pusat o boyun şampiyonu yenilince açılacak.
Pusat'ın gizli gücü (hikâye §7.6: her tamga başına itme gücü ve doğrulma +%2) kodda hazır, ekranda görünmez.

| Dosya | Görevi |
|---|---|
| `data/equipment/*.tres` | Pusatlar (Godot'da çift tıklayıp değerleri değiştirebilirsin) |
| `scripts/equipment/equipment_data.gd` | Pusat tanımı |
| `scripts/equipment/equipment.gd` | Liste, kuşanılanlar, açılanlar, tamga sayısı (kayıt) |
| `scripts/equipment/fighter_stats.gd` | Boy + pusat + gizli güç → fizik ayarları, ±%25 sınırı |
| `scenes/main/equipment.tscn`, `scripts/ui/equipment_screen.gd` | Pusat ekranı |

Ayrıca düzeltme: kılıcın vuruş alanı artık gerçekten 16 px kalınlığında (`Hit Width`); önceki
ayar kod tarafından eziliyordu.

---

## Kol ve bacaklar (fiziksel, "aktif ragdoll")

Savaşçıların artık başı, iki kolu ve iki bacağı var. Gövde ve kontroller aynı (40x80'lik fizik gövdesi);
kol ve bacaklar gövdeye eklemle bağlı **ayrı fizik parçalarıdır** (üst kol + ön kol, uyluk + baldır).
Her parçanın "kası" onu duruşa çeker: yürürken adım atar, havada dizler toplanır, bir kol kılıcı tutar,
boştaki kol havada dengeye açılır, savunmada iki el kabzaya gelir. **Vurulunca kaslar 0.6 sn gevşer**:
kol ve bacaklar savrulur. Kılıç kola ya da bacağa gelirse vuruş sayılır (puan kuralları aynı).
Parçalar zemine değmez; yalnızca kılıçlar onlara çarpar.
Kol ve bacaklar neredeyse ağırlıksızdır (0.15 kg, yerçekimi yok): zıplama ve takla hissi eskisi gibi kalır.
Figür fizik kutusundan %30 büyük çizilir (ayaklar kutunun altında, baş üstüne taşar; başa gelen kılıç da
vuruş sayılır). Büyüklük: `scripts/ui/fighter_art.gd` > `VIS_SCALE`.

Ayarlar: `Fighter` > `Ragdoll Enabled` (kapalıysa kol/bacak yalnızca çizim olur), `Limbs Enabled`
(kapalıysa eski dikdörtgen). Gevşeme gücü ve süresi `scripts/character/ragdoll.gd` başında.

| Dosya | Görevi |
|---|---|
| `scripts/character/ragdoll.gd` | Parçaları ve eklemleri kurar, kaslara hedef açıyı verir |
| `scripts/character/limb_segment.gd` | Tek parça: kas torku, çizim |
| `scripts/ui/fighter_art.gd` | Baş, gövde ve (ragdoll kapalıyken) çizilen kol/bacak |

---

## Aşama 6: Kavim seçimi (oyunun açılış ekranı, F5)

Oyun artık **kavim seçim ekranıyla** açılır. Yedi boy kart olarak dizilir: Göktürk, Hun, Uygur, Kıpçak,
Peçenek, Karluk, Selçuklu. Bir karta tıklayınca (ya da ←/→) altta boyun değerleri, **Tarihte** (gerçek bilgi) ve
**Oyunda** (kurgu) yazıları görünür. **Maça başla (Enter)** ya da **Antrenmana başla (T)**.
Seçim kaydedilir; Esc menüsündeki **Kavim değiştir** ile geri dönebilirsin.

Maçta rakip, senin boyun dışındaki boylardan rastgele biridir (adı sağ üstte yazar).
Antrenmandaki kukla nötrdür.

**Değerler** (GDD §3.3, 100 = Göktürk). Puanlar (1 / 2) hiçbir boyda değişmez; farklar fizikte:

| Değer | Neyi değiştirir |
|---|---|
| Güç | İtme gücü: vurduğun rakip ne kadar uzağa savrulur |
| Denge | Savrulma direnci (vurulunca daha az savrulursun) ve kendini toparlama gücü |
| Hava kontrolü | Havada yatay itme ve takla hızı |
| Savunma | Savunurken ne kadar itildiğin ve kılıcı savunmaya ne kadar hızlı kaldırdığın |

| Kavim | Güç | Denge | Hava | Savunma | Başlık |
|---|---:|---:|---:|---:|---|
| Göktürk | 100 | 100 | 100 | 100 | Sivri miğfer (önerilen) |
| Hun | 112 | 92 | 88 | 110 | Kürk börk |
| Uygur | 95 | 105 | 108 | 96 | Süslü başlık |
| Kıpçak | 105 | 94 | 103 | 95 | Yüz maskeli miğfer |
| Peçenek | 90 | 105 | 112 | 90 | Alın bandı |
| Karluk | 96 | 112 | 90 | 108 | Keçe başlık |
| Selçuklu | 104 | 100 | 94 | 102 | Çakır kuşu tepelikli sivri miğfer, örgülü saç |

Değerleri değiştirmek için `data/tribes/*.tres` dosyasına Godot'da çift tıkla (Inspector'da Power,
Balance, Air Control, Defense). Görünüşler geçicidir; gerçek çizimler Aşama 9'da.

| Dosya | Görevi |
|---|---|
| `scenes/main/tribe_select.tscn`, `scripts/ui/tribe_select.gd` | Kavim seçim ekranı |
| `scripts/progression/tribe_data.gd` | Kavim tanımı ve değerleri fiziğe uygulayan `apply_to()` |
| `scripts/progression/tribes.gd` | Kavim listesi, seçimin kaydı (`user://progress.cfg`) |
| `scripts/ui/tribe_art.gd` | Geçici başlık ve kuşak çizimi |

**Ayrıca:** maç 20 puana kadar sürüyor; antrenmandaki "İlk Dövüş" 10 puan.

---

## Yeni puanlama: temiz vuruş (Efecan'ın seçimi)

Denge çubuğu kalktı. **Savunulmayan her vuruş +1 puan**, hızı 750 ve üstü olan **güçlü vuruş +2 puan**
(basılı tutup bırakma ya da havadan S ile dalarak vurma). İlk **20 puana** ulaşan kazanır.
Sağ tık savunmasına ya da kılıca gelen vuruş puan getirmez. Kılıcı sürtmek sayılmaz (en az 300 hız),
tek savuruş tek puan getirir (0.5 sn bekleme). Güçlü vuruşta kısa ağır çekim olur.

Vuruşlar da kolaylaştı: kılıcın vuruş alanı kalınlaştı (8 → 16 px), saldırırken rakibe daha uzaktan ve
daha hızlı atılırsın (340 px, 320 px/sn), savuruş daha aşağıya kadar iner, rakip daha seyrek savunur (%35).

Eski "denge çubuğu biterse yığılır" biçimi duruyor: `CombatSystem` düğümünde `Score Mode` = Knockdowns.
Antrenmanda 5. ders "Açığı Yakala" (3 puan) ve 6. ders "İlk Dövüş" (5 puan) oldu.

---

## Ekler: menü, maç akışı, sesler, okunabilirlik, antrenman modu

**Esc menüsü:** oyun durur. Devam · Yeniden başla · Antrenman moduna geç (antrenmandayken: Maça geç) · Oyundan çık.

**Maç akışı:** maç başında ve her yeni maçta "3 · 2 · 1 · BAŞLA!" geri sayımı; bu sırada kimse kıpırdayamaz.
Biri yere yığılınca kısa ağır çekim olur, skor büyüyüp sararır.

**Sesler (geçici):** vuruş, kılıç çarpışması, trambolin sekmesi, savuruş, güç dolma (ve tam dolma),
yere yığılma, geri sayım. Hepsi programla üretilmiş yer tutucu seslerdir (`assets/audio/sfx/`); aynı adla
başka bir .wav koyarsan o çalar. Asıl ses tasarımı Aşama 9'da.

**Okunabilirlik:** her savaşçının başının üstünde küçük denge çubuğu var (azaldıkça kızarır, yerdeyken
"YERDE" ve kalkış süresi). Biri kılıcını kaldırınca başında sarı **!** çıkar; güç biriktirdikçe turuncuya
döner ve büyür, tam güçte titrer. Ne zaman savunman gerektiğini buradan okursun.

**Antrenman modu** (`scenes/main/training.tscn`; Esc > Antrenman moduna geç):
bir kuklaya karşı sırayla dersler. Her dersin hedefi solda, sayılar (vuruş hızı, hasar, seri) sağda yazar.

| Ders | Hedef | Kukla |
|---|---|---|
| 1. İlk Kılıç | 5 vuruş | Durur |
| 2. Güçlü Darbe | Hızı 750+ olan 3 vuruş (basılı tut, bırak) | Durur |
| 3. Havadan Saldırı | Havadayken 3 vuruş | Durur |
| 4. Savunma | 5 saldırıyı sağ tıkla karşıla | Saldırır, savunmaz |
| 5. Savunmayı Kır | 1 kez yere yık | Hep savunmada |
| 6. İlk Dövüş | 2 kez yere yık | Tam yapay zekâ |
| Serbest Çalışma | Hedef yok | Durur |

Tuşlar: **N** sonraki ders · **B** önceki · **R** dersi baştan al · **T** trambolin · **F1** yardım · **Esc** menü.
Geçilen dersler kaydedilir (`user://progress.cfg`). Hikâye modu ileride bu dersleri "eğitim" bölümü
olarak açacak: dersler `data/training/*.tres` dosyalarında, Godot'da çift tıklayıp metnini ve hedefini
değiştirebilirsin.

| Dosya | Görevi |
|---|---|
| `scripts/ui/pause_menu.gd` | Esc menüsü |
| `scripts/ui/fighter_overhead.gd` | Baş üstü çubuk ve "!" uyarısı |
| `scripts/managers/sfx.gd` | Ses çalar (otomatik yüklenir, adı `Sfx`) |
| `scripts/managers/training_manager.gd` | Antrenman modu |
| `scripts/progression/training_lesson.gd` | Ders tanımı (hedef türü, sayı, kukla davranışı) |

---

## Aşama 5: Rakip yapay zekâsı (maç sahnesinde, F5)

Kırmızı rakip artık kendisi dövüşüyor. Hile yapmaz: senin klavyenin doldurduğu girdilerin aynısını
doldurur (yürü, zıpla, dal, savur, güç biriktir, savun); fizik ve kurallar birebir aynıdır.

| Durum | Ne yapar |
|---|---|
| Yaklaşıyor | Sana yürür; çok yukarıdaysan zıplar, havada üstündeyse dalar |
| Saldırıyor | 150 px içindeyse savurur; bazen güç biriktirir |
| Savunuyor | Sen savururken, kısa bir tepki süresinden sonra belli bir olasılıkla sağ tık savunmasına geçer |
| Gözlüyor | Vuruştan sonra kısa süre geri çekilir |
| Toparlanıyor | Yere yığıldıysa ya da devrildiyse tuşları bırakır, doğrulur |

Rakibin o anki durumu üstteki adının yanında yazar. **K**: yapay zekâyı aç/kapat (kapalıyken **G** ile
rakibi savunmaya alabilirsin).

**Zorluk ayarları** (`Enemy > EnemyAI` düğümü, Inspector): `Reaction Time` (tepki süresi),
`Block Chance` (savunma olasılığı), `Attack Cooldown` (saldırı sıklığı), `Charge Chance` (güç biriktirme),
`Attack Range`.

| Dosya | Görevi |
|---|---|
| `scripts/ai/enemy_ai.gd` | EnemyAI: durum makinesi ve zorluk ayarları |
| `tests/gameplay/ai_test.tscn` | Otomatik test: yaklaşma, vurma, savunma, kapatma |

---

## Aşama 4: Maç (`scenes/main/match.tscn`)

`scenes/main/match.tscn`: sen (mavi) ve kılıçlı rakip (kırmızı). Rakip şimdilik hareket etmez;
yapay zekâ Aşama 5'te gelecek.

**Kurallar:**
- Her vuruş rakibin **denge çubuğunu** (üstteki çubuk) vuruş hızına göre azaltır. Yavaş dokunuş (250 px/s altı) hasar vermez; tam hızlı savuruş 40 götürür.
- Çubuk biterse rakip 1.5 sn **yere yığılır** (kontrolsüz, gözleri "x") ve sen **1 düşürme puanı** alırsın. Kalkınca çubuğu dolar.
- Yerdekine vurmak puan getirmez. Aynı saldıran aynı hedefi 0.3 sn içinde tekrar vuramaz.
- Vurulmazsan çubuğun 1.5 sn sonra yavaşça dolar.
- **Savunma (sağ tık):** gelen hasar %30'a, geri savrulma %35'e düşer. Kılıç kılıca çarparsa hasar yoktur (mavi kıvılcım).
- **İlk 10 düşürme** maçı kazanır.
- Güvenlik: duvarlar ve tabanlar kalın; bir savaşçı yine de arenanın dışına çıkarsa içeri geri konur.

| Tuş | İşlev |
|---|---|
| K / G | Rakip yapay zekâsını aç/kapat · (kapalıyken) rakibi savunmaya al |
| R | Yeni maç |
| Diğerleri | Aşama 2–3'teki gibi (A/D, W, S, fare, sol tık, Space, sağ tık) |

| Dosya | Görevi |
|---|---|
| `scripts/combat/combat_system.gd` | CombatSystem: hasar, savunma, tekrar önleme, puan, kazanma. Ayarlar Inspector'da (`Knockdowns To Win` = 10) |
| `scripts/managers/match_manager.gd` | MatchManager: arayüz, tuşlar, sonuç |
| `scenes/main/match.tscn` | Maç sahnesi |
| `tests/combat/combat_test.tscn` | Otomatik test: tüm kurallar ve 10 puanda maç sonu |

Denge çubuğu ayarları her savaşçının Inspector'ında: `Max Poise`, `Poise Regen`, `Knockdown Time`.

**Otomatik test:** `tests/combat/combat_test.tscn` aç → F6 → `SONUÇ: TÜM KONTROLLER GEÇTİ`.

---

## Aşama 3: Kılıç Laboratuvarı (`scenes/main/sword_lab.tscn`)

`scenes/main/sword_lab.tscn`: kılıçlı oyuncu ve kılıçsız gri bir kukla.

| Girdi | İşlev |
|---|---|
| (boşta) | Kılıç hep rakibe dönük durur; rakip yoksa imlece döner |
| Sol tık | Space ile aynı: rakibe kilitli otomatik savuruş |
| Space / sol tık basılı tut | Güç biriktir: kılıç yukarıda bekler, bıçak parlar ve kıvılcım saçar (tam güçte bir parlama halkası çıkar ve parıltı nabız gibi atar). Tuşu bırakana kadar vurmaz; bırakınca daha hızlı ve sert savurur (0.9 sn'de tam güç) |
| Space | Otomatik savuruş: her seferinde aynı hareket. Kılıç önce başlangıç noktasına varır, sonra vuruş başlar; rakip yakınsa (260 px) karakter ona doğru küçük bir adım atar. Kılıç arkaya kalkar, sonra tepeden öne-aşağı savrulur. İmleçten bağımsız, rakibe odaklı: yay rakibin konumuna (yanda, yukarıda, aşağıda) çevrilir ve kılıç tepeden gelip tam rakibin üstünden geçer. Rakip yoksa son yürüdüğün yöne |
| Sağ tık (basılı) | Savunma: kılıç önünde dik duruşa geçer |
| A/D · W · S | Aşama 2'deki gibi |
| R · T · F1 · Esc | Sıfırla · trambolin modu · panel · çıkış |

**Nasıl çalışır:** Kılıç ayrı bir `RigidBody2D`'dir (`scenes/combat/sword.tscn`, 4 kg, 110 px).
Karakterin elindeki `HandAnchor` noktasına bir `PinJoint2D` ile bağlıdır. Kılıç döndürülmez; hedef
açıya doğru tork uygulanır ve aynı torkun %60'ı ters yönde gövdeye uygulanır (`Reaction Factor`).
Vuruş hissi: vurulan gövde, kılıcın hızına göre geriye savrulur ve döner; oyun çok kısa bir an
yavaşlar (hit-stop), ekran sarsılır, vuruş noktasından kıvılcım çıkar. Hızlı savuruş = daha güçlü etki.
Çok yavaş dokunuşlar (150 px/s altı) vuruş sayılmaz. Aynı temas 0.25 sn içinde tekrar sayılmaz.
Ayarlar: kılıçta `Knockback Multiplier`, `Min Hit Speed`; sahnedeki `HitFeedback` düğümünde
hit-stop, sarsıntı ve kıvılcım. Bu efektler geçicidir; gelişmiş görsel efektler Aşama 9'da yapılacak.

| Dosya | Görevi |
|---|---|
| `scripts/combat/sword.gd` | Kılıç: duruşlar (boşta/saldırı/savunma), tork, vuruş algılama. Ayarlar Inspector'da |
| `scenes/combat/sword.tscn` | Kılıç sahnesi |
| `scripts/character/character_physics.gd` | Kılıcı ele bağlar (`Sword Scene`, `Hand Offset`) |
| `scripts/combat/hit_feedback.gd` | Vuruş hissi: hit-stop, ekran sarsıntısı, kıvılcım |
| `scripts/managers/sword_lab.gd` | Laboratuvar ve panel |
| `tests/combat/sword_test.tscn` | Otomatik test: eklem, saldırı hızı, savunma, vuruş, tekrar sayma |

**Elle test:**
1. Fareyi gezdir: kılıç imleci izlemeli, elden kopmamalı, titrememeli.
2. Kılıcı yukarı kaldır, imleci kuklanın üstüne getirip sol tıkla: kukla vurulmalı ve itilmeli.
3. Havadayken sol tıkla savur: gövde ters yöne dönmeli.
4. Sağ tıkı basılı tut: kılıç dik durmalı.

**Otomatik test:** `tests/combat/sword_test.tscn` aç → F6 → `SONUÇ: TÜM KONTROLLER GEÇTİ`.

**Önemli:** Godot'ta bir dosya açıkken ben diskte değiştirirsem Godot "dosya diskte değişti" diye sorar.
Her zaman **Yeniden Yükle (Reload)** seç. "Kaydet / Üzerine yaz" seçilirse eski hâli geri yazılır.
En kolayı: Godot'ta **Düzenleyici > Düzenleyici Ayarları > Text Editor > Behavior > Files** altında
**Auto Reload Scripts on External Change** kutusunu işaretle ve betik sekmelerini kapat.

---

## Aşama 2: Hareket Laboratuvarı (`scenes/main/movement_lab.tscn`)

`scenes/main/movement_lab.tscn`: bir oyuncu karakteri ve hareketsiz gri bir kukla.

| Tuş | İşlev |
|---|---|
| A / D | Yerde: sağa/sola yürü. Havada: hafif yön ver ve karakteri döndür |
| W | Trambolinden zıpla. Trambolin seni yukarı iterken basarsan daha yükseğe çıkarsın |
| S (basılı tut) | Yalnızca havada: yere daha hızlı inersin. Trambolinin üstündeyken işlevsiz; oradan yükselmek için W |
| (hiçbir tuş) | 0.6 sn hiçbir tuşa basmazsan karakter havada da yerde de kendiliğinden doğrulur |
| R | Sıfırla · T trambolin modu · F1 panel · Esc çıkış |

**Takla ve doğrulma:** Takla atmak serbest, cezası yok. Tuşları bıraktığında karakter
0.6 sn sonra kendiliğinden doğrulur (süre: `Auto Right Delay`). Dikken yerde kendini anında dik tutar.

**Kafa üstü düşme yok:** Düşerken yere çarpmaya ~0.35 sn kala karakter ters ise kedi gibi dönüp
ayaklarının üstüne iner (havadaki takla serbest). Yine de kafa yere değerse hemen ayağa döner.
Ayarlar: Player düğümünde "Kafa üstü düşmeyi önleme" grubu.

**Açılı trambolinler:** Arenanın iki kenarında 45°'lik küçük trambolinler var (`Arena > LeftPad / RightPad`).
Üstlerindeyken W'ye basınca karakter trambolinin baktığı yöne, yani ortaya doğru fırlar.
Açıyı değiştirmek için `scenes/arena/arena.tscn` içinde LeftPad / RightPad düğümünün
**Rotation** değerini değiştir (sol için pozitif, sağ için negatif; ör. 30 ve -30).

| Dosya | Görevi |
|---|---|
| `scripts/character/character_physics.gd` | CharacterPhysics: hareket, zıplama, havada dönüş, denge. Tüm ayarlar Inspector'da |
| `scripts/character/character_controller.gd` | CharacterController: klavyeyi karakter girdisine çevirir (ileride yapay zekâ da aynı girdileri kullanacak) |
| `scenes/arena/trampoline.tscn` | Tek trambolin sahnesi; düz zemin ve açılı kenar trambolinleri bunun kopyaları |
| `scenes/characters/fighter.tscn` | Karakter sahnesi (70 kg, 40x80 px) |
| `scripts/managers/movement_lab.gd` | Laboratuvar: sıfırlama ve panel |
| `tests/gameplay/movement_test.tscn` | Otomatik test: durma, yürüme, frenleme, zıplama, havada dönüş, toparlanma |

**Elle test:**
1. A/D ile yürü, tuşu bırakınca karakter durmalı.
2. W'ye trambolin seni yukarı iterken bas: her seferinde daha yükseğe çıkmalı ama tavana çarpmamalı.
3. Havada A ya da D'yi basılı tut: karakter takla atmalı.
6. Kenardaki açılı trambolinin üstüne çık, W'ye bas: ortaya doğru fırlamalısın.
4. Yan yatmışken tuşları bırak: karakter kısa süre sonra kendiliğinden doğrulmalı.
7. Düşerken S'yi basılı tut: daha hızlı inmelisin. Trambolinin üstündeyken S hiçbir şey yapmamalı.
5. Kuklaya doğru koşup çarp: kukla itilmeli.

**Otomatik test:** `tests/gameplay/movement_test.tscn` aç → F6 → Çıktı panelinde `SONUÇ: TÜM KONTROLLER GEÇTİ`.

Aşama 1 laboratuvarı hâlâ duruyor: `scenes/main/main.tscn` aç → F6.

---

# Aşama 1: Fizik Laboratuvarı

Bu klasör, GDD v0.2 §12 ve §16'daki **Aşama 1** için hazırlanmış Godot 4 projesidir.
Kılıç, menü, kavim ve oyuncu kontrolü bilerek **yoktur**; yalnızca fizik test edilir.

## Ne var?

| Dosya | Görevi |
|---|---|
| `project.godot` | Proje ayarları: 1920x1080 sahne (pencere 1280x720), 60 Hz fizik, yer çekimi 980 px/s² |
| `scenes/main/main.tscn` | Laboratuvar sahnesi: arena, iki gövde, sabit kamera, ölçüm paneli |
| `scenes/arena/arena.tscn` | Arka plan, trambolin, sert taban, duvarlar ve tavan (ArenaBounds) |
| `scenes/characters/test_body.tscn` | Basit dikdörtgen `RigidBody2D` test gövdesi (40x80 px) |
| `scripts/physics/trampoline_system.gd` | Trambolin: **Sekme** ve **Yay** modelleri |
| `scripts/physics/test_body.gd` | Gövde: sıfırlama ve ölçümler (sekme, tepe, çökme) |
| `scripts/managers/physics_lab.gd` | Tuşlar ve ölçüm paneli |
| `tests/physics/mass_bounce_test.tscn` | Otomatik kütle ve sekme testi |

Diğer boş klasörler GDD §9.4'teki yapıyı hazır tutmak içindir.

## İki trambolin modeli

1. **Sekme modeli:** Zemin katı ve sonsuz kütleli, `bounce = 0.8`. Kütlesi ne olursa olsun her
   gövde aynı yüksekliğe seker. GDD §10'daki notu gözle görmeni sağlar.
2. **Yay modeli (varsayılan):** Zemin bir yay gibi davranır. Gövdenin yüzeyin altına inen her kenar
   noktası yukarı itilir. Ağır gövde daha derine çöker ve daha uzun süre temas eder. Eğik düşen gövde
   dönmeye başlar. Ayarlar `Arena > Trampoline` düğümünün Inspector panelindedir
   (sertlik, sönüm, sürtünme, en fazla derinlik).

## Godot'ta açma

1. Godot 4'ü indir (godotengine.org, standart sürüm, .NET gerekmez). Proje 4.7 için hazırlandı, 4.3 ve sonrasında da açılmalı.
2. Zip'i bir klasöre çıkar.
3. Godot'u aç → **İçe Aktar (Import)** → `ULU_PUSAT/project.godot` dosyasını seç → **İçe Aktar ve Düzenle**.
4. Sürüm farkı uyarısı çıkarsa "Dönüştür / Tamam" de.
5. **F5** ile çalıştır.

## Tuşlar

| Tuş | İşlev |
|---|---|
| R | İki gövdeyi başlangıç noktasına geri koy, ölçümleri sıfırla |
| T | Trambolin modelini değiştir (Sekme ↔ Yay) ve sıfırla |
| 1 / 2 | Hafif / Ağır gövdeyi seç (beyaz çerçeve) |
| ↑ / ↓ | Seçili gövdenin kütlesini ±10 kg değiştir |
| C | İki gövdeyi birbirine fırlat (çarpışma testi) |
| J | Seçili gövdeyi zıplat (yalnızca trambolinin üstündeyken, Aşama 2'deki zıplamanın geçici taklidi) |
| F1 | Ölçüm panelini gizle / göster |
| Esc | Çık |

## Neden zıplama bir süre sonra duruyor?

Bu bir hata değil. Trambolin her sekmede biraz enerji kaybeder (sönüm), tıpkı gerçek bir trambolin gibi.
Dışarıdan enerji gelmezse gövde birkaç sekmeden sonra durur. Oyunda zıplamayı canlı tutan şey karakterin
kendi itişi olacak (Aşama 2). Laboratuvarda bunu J tuşuyla deneyebilirsin: gövde zemine değdiği anda J'ye basarsan
her seferinde daha yükseğe çıkar. Sönüm miktarı `Arena > Trampoline > Damping Per Point` ayarındadır;
0 yaparsan gövde neredeyse sonsuza kadar zıplar.

## Elle yapılacak testler

1. **Yer çekimi:** F5 → iki gövde aynı anda düşmeli ve aynı anda yere değmeli (kütle düşme hızını değiştirmez).
2. **Sekme modeli:** T ile Sekme'ye geç. Paneldeki "ilk tepe" iki gövdede yaklaşık aynı olmalı.
3. **Yay modeli:** T ile Yay'a dön. "En derin çökme" Ağır gövdede belirgin şekilde daha büyük olmalı.
4. **Kütle:** 2 → ↑ tuşuna basarak Ağır'ı 300 kg yap, R. Daha derine çökmeli ama sert tabanı delmemeli.
5. **Çarpışma:** C. Gövdeler havada çarpışmalı; hafif olan daha çok geri savrulmalı.
6. **Kararlılık:** Gövdeler durulunca titremeden durmalı, duvarları ve tavanı delmemeli.

## Otomatik test

Editörde `tests/physics/mass_bounce_test.tscn` sahnesini aç → **F6** (Geçerli sahneyi çalıştır).
Pencere yaklaşık 25 saniye boş kalır, sonra kendiliğinden kapanır. Sonuç tablosu alttaki **Çıktı (Output)** panelindedir.
Son satır `SONUÇ: TÜM KONTROLLER GEÇTİ` olmalı.

Komut satırından (daha hızlı):

```
godot --headless --fixed-fps 60 --path C:\yol\ULU_PUSAT res://tests/physics/mass_bounce_test.tscn
```

Test şunları kontrol eder: her kütle seker; hiçbir gövde kararsızlaşmaz veya delip geçmez;
sekme modelinde tepe yüksekliği kütleden bağımsızdır (fark %10'dan az); yay modelinde ağır gövde daha derine çöker.
