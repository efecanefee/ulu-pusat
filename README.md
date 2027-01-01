<p align="center">
  <img src="assets/ui/logo.png" alt="Ulu Pusat" width="560">
</p>

<p align="center">
  <b>Türk boylarının destanında geçen, fizik tabanlı 1v1 arena dövüş oyunu.</b><br>
  Trambolin zemin · fizikle sallanan kılıç · yedi boy · 3D yolculuk · üç farklı son
</p>

<p align="center">
  <img src="https://img.shields.io/badge/s%C3%BCr%C3%BCm-2.8.1-b8860b" alt="Sürüm 2.8.1">
  <img src="https://img.shields.io/badge/Godot-4.8-478cbf" alt="Godot 4.8">
  <img src="https://img.shields.io/badge/platform-Windows-555555" alt="Platform: Windows">
  <img src="https://img.shields.io/badge/durum-geli%C5%9Ftiriliyor-8b2e16" alt="Durum: geliştiriliyor">
</p>

<p align="center">
  <a href="#oyun-hakkında">Oyun</a> ·
  <a href="#görüntüler">Görüntüler</a> ·
  <a href="#öne-çıkanlar">Öne çıkanlar</a> ·
  <a href="#kontroller">Kontroller</a> ·
  <a href="#son-değişiklikler">Son değişiklikler</a> ·
  <a href="#eklenecekler">Eklenecekler</a> ·
  <a href="#kullanılan-teknolojiler">Teknolojiler</a> ·
  <a href="#kurulum">Kurulum</a>
</p>

<p align="center">
  <img src="docs/gorseller/ana_menu.jpg" alt="Ana menü: davul arenanın üstünde bekleyen savaşçı ve boyların sancakları" width="100%">
</p>

---

## Oyun hakkında

**Ulu Pusat**'ta savaşçılar dev bir kam davulunun derisi gibi gerilmiş, esneyen bir arenada dövüşür.
Gövde, kollar ve bacaklar gerçekten savrulur, kılıç ağırlığıyla sallanır, vuruşun gücü kılıcın hızından
gelir. Zıplamayı doğru anda yapan daha yükseğe çıkar.

Hikâyeyi Ulu Bozkır'da bir ozan anlatır. Kayra, efsanevi kılıç **Pusat**'ı alır ve yedi boyun Başbuğluk
Toyu'na katılır. Öncüleri ve şampiyonları yener, tamga toplar ve sonunda Kut Arenası'nda Kara Tolun'un
karşısına çıkar. Gücü bırakmak mı, kuşanmak mı? Seçim oyuncunun.

Dövüşler 2D arenalarda, hikâyenin açılışı ve boylar arasındaki yolculuk 3D dünyada geçer.

## Görüntüler

| | |
|:---:|:---:|
| ![Göktürk arenasında maç](docs/gorseller/mac_gokturk.jpg)<br>Göktürk arenası, yazıt taşları arasında | ![Karluk arenasında maç](docs/gorseller/mac_karluk.jpg)<br>Karluk dağ kalesi |
| ![Selçuklu arenasında maç](docs/gorseller/mac_selcuklu.jpg)<br>Selçuklu avlusu | ![Final maçı](docs/gorseller/final.jpg)<br>Final: Kut Arenası |
| ![Boy seçimi ekranı](docs/gorseller/boy_secimi.jpg)<br>Boy seçimi | ![Teçhizat ekranı](docs/gorseller/techizat.jpg)<br>Teçhizat |

<p align="center">
  <img src="docs/gorseller/ozan.jpg" alt="Hikâyeyi anlatan ozan, bozkırdaki obalara bakıyor" width="100%"><br>
  Hikâye, resimli sahnelerle ozanın ağzından anlatılır
</p>

### 3D yolculuk

| | |
|:---:|:---:|
| ![Kum fırtınasında atlılardan kaçış](docs/gorseller/3d_kovalamaca.jpg)<br>Kum fırtınasında kovalamaca | ![Gece Uygur köyü, fenerler, pazar ve kanal](docs/gorseller/3d_uygur_koyu.jpg)<br>Uygur köyü, gece |
| ![Gece kampında gölgede ilerleyen Kayra](docs/gorseller/3d_baskin.jpg)<br>Sığınak baskını | ![Gün batımında Umay ve Kayra, ok hedefinin yanında](docs/gorseller/3d_acilis.jpg)<br>3D hikâye açılışı |
| ![Kervan yolunda at sırtında yolculuk](docs/gorseller/3d_kervan_yolu.jpg)<br>Kervan yolu | ![Kızıl kanyon](docs/gorseller/3d_kanyon.jpg)<br>Kanyon geçidi |

<sub>Görüntüler farklı geliştirme sürümlerinden alındı. Güncel sürümde bazı ayrıntılar değişmiş olabilir.</sub>

## Öne çıkanlar

- **Destan modu:** yedi turnuva ve büyük final, toplam 29 maç. Turnuva maçları üç raunt üzerinden oynanır,
  iki raunt alan kazanır.
- **3D hikâye açılışı:** Destan, on sahnelik 3D bir açılışla başlar. Ayarlardan resimli açılış da seçilebilir.
- **3D yolculuk (deneme):** at sırtında kervan yolu, kum fırtınasında kovalamaca, at üstünde okçuluk ve
  gezilebilen Uygur köyü. Köyde ipucu toplanır, yeni hareket öğrenilir, iz sürülür ve gece bir sığınağa
  baskın yapılır. Şimdilik ana menüdeki ayrı düğmeden açılır.
- **Üç son:** Destan Sonu, Karanlık Son ve ikisini de görünce açılan Gizli Son.
- **Resimli hikâye:** Kayra'nın yol arkadaşlarıyla geçen 51 sahne dahil, boyalı ve gerçekçi resimlerle anlatım.
- **Kendi huyu olan şampiyonlar:** her şampiyonun okunabilir bir dövüş huyu, bir açığı ve ikinci evresi var.
- **Öğrenen rakipler:** aldatır, sahte hamle yapar, havadan saldırır, tekrar ettiğin hamleyi okur.
- **Boya özel atışmalar:** maç öncesinde ve maç içinde her boyun kendi sözleri.
- **Seçimlerin etkisi:** şampiyonlardan sonra verdiğin kararlar maçlara ve sona küçük izler bırakır.
- **Teçhizat:** şampiyonları yendikçe açılan zırh, kabza ve miğferler. Ağır zırh dayanıklıdır ama
  trambolinde daha çok gömülür.
- **Boylara özel arenalar:** her arenanın kendi düzeneği ve töresi (kuralı) var.
- **Ayrıca:** 7 derslik antrenman, serbest maç, üç zorluk, 15 başarım, gamepad desteği, tuş atama.

### Yedi boy, yedi hareket

| Boy | Özel hareket | Ne yapar? |
|---|---|---|
| Göktürkler | Kurt Adımı | Rakibe hızla atılıp dürter |
| Hunlar | Yer Sarsan | Kılıcı davula vurur, yakındaki rakibi havaya sıçratır |
| Uygurlar | Yan Kayış | Kısa bir an vurulmaz, rakibin arkasına geçer |
| Kıpçaklar | Çift Kesik | Arka arkaya iki hızlı vuruş |
| Peçenekler | Şahin Sıçrayışı | Yükselir, rakibin üstüne dalar |
| Karluklar | Kalkan Karşılığı | Kısa karşılama duruşu, o an vuran sersemler |
| Selçuklular | Mızrak Dürtüşü | Uzayan kılıçla uzaktan dürter |

## Kontroller

| Eylem | Klavye ve fare | Gamepad |
|---|---|---|
| Sola / sağa | A / D | Sol çubuk, yön tuşları |
| Zıpla (trambolinde doğru anda bas) | W | A |
| Yerde alçak kaçış, havada dalış | S | B, çubuk aşağı |
| Kılıç savur | Space ya da sol tık | X ya da sağ tetik |
| Güç topla | Savurma tuşunu basılı tut, bırakınca vurur | X / sağ tetik basılı tut |
| Savun | Sağ tık ya da Shift | RB ya da sol tetik |
| Sahte hamle | Savururken savun | Savururken savun |
| Boy hareketi | E | Y |
| Duraklat | Esc | Start |

Klavye tuşları **Ayarlar** menüsünden değiştirilebilir.

**3D bölümlerde** yürümek ve at sürmek için W / A / S / D, koşmak için Shift, konuşmak için E kullanılır.
Ok atmak için sol tık basılı tutulup bırakılır, baskında C ile çömelinir, V ile göz hizası kamerasına geçilir.

## Son değişiklikler

**2.5 - 2.8**
- 3D yolculuk ana sürüme katıldı: kervan yolu, kum fırtınası, Uygur köyü, iz sürme ve sığınak baskını
- Destan'ın başında on sahnelik 3D açılış
- Kaçarken atlılara ok atma
- Yeniden yazılan hikâye metni ve Umay'ın üç yeni sahnesi
- Daha hızlı kılıç, daha güçlü vuruş hissi
- Görüntü kalitesi ve yazı boyutu ayarları
- Godot 4.8'e geçiş

**2.4.0**
- Kayra'nın yol arkadaşlarıyla 51 yeni resimli sahne
- Şampiyonlara okunabilir dövüş huyları ve açıklar
- Boy seçimlerinin maçlarda küçük etkileri
- Yerde alçak kaçış

**2.3.0**
- Üç rauntlu maçlar ve şampiyonların ikinci evresi
- Savunmada eriyen denge çubuğu, savuşturma ve sahte hamle
- Boylara özel atışma sözleri, sabit konuşma kutusu
- İki dövüşçüyü de izleyen kamera, daha okunaklı tempo

**2.2**
- Her boya özel hareket (E)
- Daha güçlü teçhizat yetenekleri, yeni kılıç sesleri

**2.0 ve 2.1**
- Zorluk seçimi, boy töreleri, oyun içi sinematikler
- Yeniden boyanmış zırhlar ve savaşçılar, baştan yapılan menüler

Daha eski geliştirme notları: [README_TR.md](README_TR.md)

## Eklenecekler

- [ ] 3D yolculuğun Destan moduna bağlanması
- [ ] Diğer altı boyun yolu ve köyü
- [ ] Anlatıcı seslendirmesi
- [ ] Tanıtım videosu
- [ ] Steam sayfası ve yayın

## Kullanılan teknolojiler

| Alan | Araç |
|---|---|
| Oyun motoru | [Godot 4.8](https://godotengine.org) (Forward+) |
| Programlama | GDScript |
| Fizik | 2D dövüşte Godot 2D fizik: `RigidBody2D` gövdeler, eklemler ve yaylı trambolin zemin. 3D bölümde Jolt |
| Hikâye, çeviri ve veri | Düz metin, JSON ve Godot kaynak dosyaları (`.tres`) |
| Görseller | Figma ve Google Gemini (yapay zekâ destekli görseller) |
| Müzik | Suno |
| Yazı tipleri | Cinzel, Alegreya Sans |
| 3D modeller | Blender, MakeHuman |

## Kurulum

**Oyunu açmak:** Depoyu indir, [Godot 4.8](https://godotengine.org/download) ile `project.godot` dosyasını
aç ve F5'e bas. İlk açılışta dosyaların içe aktarılması uzun sürebilir (20 dakikayı bulabilir).
Vulkan ya da Direct3D 12 destekli bir ekran kartı önerilir. 3D bölümün görüntü kalitesi ayarlardan düşürülebilir.

**Windows .exe almak:** Godot'ta *Project > Export > Windows Desktop > Export Project*. Ayarlar hazırdır,
`build/windows/UluPusat.exe` oluşur. İlk seferde Godot dışa aktarma şablonlarını indirmeni ister.

<details>
<summary><b>Klasörler</b></summary>

```
assets/      resimler, ses, müzik, seslendirme, arayüz
data/        boylar, teçhizat, dersler, hikâye metinleri, çeviri
scenes/      oyun sahneleri
scripts/     oyun kodu (karakter, dövüş, yapay zekâ, arena, 3D dünya, ilerleme, arayüz)
tests/       fizik ve oynanış denemeleri
```

</details>

<details>
<summary><b>Kendi müziğini ve seslendirmeni ekle</b></summary>

- **Müzik:** `assets/audio/music` içine aynı adla kendi dosyanı koy (.ogg, .mp3 ya da .wav).
  Ayrıntı: [müzik notları](assets/audio/music/OKU_BENI.txt)
- **Seslendirme:** bir hikâye sayfasını `assets/voice/<sahne>_<sayfa>.ogg` adıyla kaydedersen o sayfada
  kendiliğinden çalar. Ayrıntı: [seslendirme notları](assets/voice/OKU_BENI.txt)
- **Hikâye metni:** `data/story/hikaye.txt` içinde yapılan değişiklik doğrudan oyuna geçer.

</details>

## Kaynaklar ve lisanslar

- **Yazı tipleri:** Cinzel ve Alegreya Sans, SIL Open Font License 1.1
  ([lisans metni](assets/fonts/OFL_Cinzel_AlegreyaSans.txt)).
- **At modeli (3D bölüm, yukarıdaki yolculuk görüntüleri):** ["Horse"](https://www.blendswap.com/blend/28627), fdoss001.
  Taban ağ: [Tarnyloo](https://www.blendswap.com/blend/17172).
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Ağ, iskelet ve yürüyüşler sadeleştirildi;
  yele, kuyruk, eyer ve koşum yeniden yapıldı.
- **İnsan bedenleri (3D bölüm):** [MakeHuman](http://www.makehumancommunity.org) temel verileri, CC0 1.0.

## Tarih notu

Boyların görünüşü tarihî kaynaklardan esinlenir. Kurt başlı miğfer gibi bazı ögeler oyun için yorumlanmış
kurgudur. Ulu Bozkır ve karakterler hayal ürünüdür.

---

© 2026 Efecan. Kaynaklar bölümünde belirtilenler dışında tüm hakları saklıdır.
