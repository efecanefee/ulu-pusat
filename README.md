<p align="center">
  <img src="assets/ui/logo.png" alt="Ulu Pusat" width="560">
</p>

<p align="center">
  <b>Türk boylarının destanında geçen, fizik tabanlı 1v1 arena dövüş oyunu.</b><br>
  Trambolin zemin · fizikle sallanan kılıç · yedi boy · üç farklı son
</p>

<p align="center">
  Godot 4.7 · GDScript · Windows · Sürüm 1.0.0
</p>

---

## Oyun hakkında

**Ulu Pusat**'ta savaşçılar dev bir kam davulunun derisi gibi gerilmiş, esneyen bir arenada dövüşür.
Her şey fizikle işler: savaşçının gövdesi ve kolları-bacakları gerçekten savrulur, kılıç ağırlığıyla
sallanır, vuruşun gücü kılıcın hızından gelir. Zıplamayı doğru anda yapan daha yükseğe çıkar, havada
takla atan rakibinin üstünden iner.

Hikâye, Ulu Bozkır'da bir ozanın ağzından anlatılır. Kayra, efsanevi kılıç **Pusat**'ı alır ve
yedi boyun Başbuğluk Toyu'na katılır. Her turnuvada öncüleri ve şampiyonu yener, tamga toplar ve
sonunda Kut Arenası'nda Kara Tolun'un karşısına çıkar. Gücü bırakmak mı, kuşanmak mı? Seçim oyuncunun.

## Özellikler

- **Destan modu:** 7 boy × 4 maç + final = 29 maç. Öncülerle 10, şampiyonlarla ve finalde 20 puanlık maçlar.
- **Üç son:** Destan Sonu, Karanlık Son ve iki son da görüldükten sonra açılan **Gizli Son**.
- **Resimli hikâye:** her sahne kitap tarzında boyalı resimlerle anlatılır, isteğe bağlı seslendirme desteği var.
- **Yedi boy, yedi oynanış:** Göktürkler, Hunlar, Uygurlar, Kıpçaklar, Peçenekler, Karluklar, Selçuklular.
  Her boyun güç, denge, hava hâkimiyeti ve savunma değerleri farklıdır, her birinin kendi arenası vardır.
- **Teçhizat:** şampiyonları yendikçe açılan zırh, kabza ve miğferler. Ağır zırh daha dayanıklı ama daha
  ağırdır: trambolinde daha çok gömülür, daha alçak zıplar.
- **Fizik dövüş:** trambolin zemin, yan rampalar, gerçek ragdoll uzuvlar, savuruş, güç toplama,
  savunma, kılıç kılıca çarpışma, vuruş sonrası ağır çekim.
- **Yapay zekâ:** yaklaşır, aldatır, havadan saldırır, savunmadan sonra karşılık verir.
  Her boyun şampiyonu farklı tarzda dövüşür.
- **Antrenman modu:** 7 derslik eğitimle oyunu adım adım öğretir.
- **Serbest maç:** istediğin boyla, rastgele bir rakibe karşı.
- **15 başarım** ve istatistikler.
- **Ayarlar:** ses, müzik, efekt seviyesi, tam ekran, çözünürlük, dikey eşitleme, tuş atama.
- **Gamepad desteği** ve **Türkçe / English** dil seçeneği (arayüz ve hikâye).

## Kontroller

| Eylem | Klavye ve fare | Gamepad |
|---|---|---|
| Sola / sağa | A / D | Sol çubuk, yön tuşları |
| Zıpla (trambolinde doğru anda bas) | W | A |
| Havada dalış | S | B, çubuk aşağı |
| Kılıç savur | Space ya da sol tık | X ya da sağ tetik |
| Güç topla | Space / sol tık basılı tut, bırakınca vurur | X / sağ tetik basılı tut |
| Savun | Sağ tık | RB ya da sol tetik |
| Duraklat | Esc | Start |

Tuşlar oyundaki **Ayarlar** menüsünden değiştirilebilir.

## Oynamak ve geliştirmek

**Oyunu açmak:** [Godot 4.7](https://godotengine.org/download) ile `project.godot` dosyasını aç ve F5'e bas.
Oyun ana menüden başlar.

**Windows .exe almak:** Godot'ta *Project > Export > Windows Desktop > Export Project*.
Ayarlar hazır (`export_presets.cfg`): tek dosyalık `build/windows/UluPusat.exe` oluşur.
İlk seferde Godot dışa aktarma şablonlarını indirmeni ister.

## Kendi müziğini ve seslendirmeni ekle

**Müzik** `assets/audio/music` klasöründedir. Bir parçayı değiştirmek için kendi dosyanı aynı adla koy
(.ogg, .mp3 ya da .wav). İkinci sürüm `<ad>_2` diye eklenirse oyun sürümleri sırayla çalar.

| Dosya | Nerede çalar |
|---|---|
| `bozkir` | Ana menü, boy seçimi, harita, teçhizat, antrenman |
| `savas`, `savas_2` | Maçlar (sırayla) |
| `kut` | Final maçı |
| `hikaye` | Hikâye sayfaları |
| `hikaye_huzunlu` | Hüzünlü sahneler: itiraf, final zaferi ve sonlar |

**Seslendirme:** hikâyenin bir sayfasını `assets/voice/<sahne>_<sayfa>.ogg` adıyla kaydedersen
(örneğin `intro_1.ogg`), o sayfa açılınca kendiliğinden çalar ve müzik biraz kısılır. Dosyası olmayan
sayfa sessiz geçer. Tam ad listesi: [`assets/voice/OKU_BENI.txt`](assets/voice/OKU_BENI.txt).
İngilizce seslendirme `assets/voice/en` klasörüne konur.

**Hikâye metni** düz yazı dosyasındadır: `data/story/hikaye.txt` (İngilizcesi `hikaye_en.txt`).
Burada değiştirilen her şey doğrudan oyuna geçer.

## Klasörler

```
assets/      resimler (arena, savaşçı parçaları, hikâye), ses, müzik, seslendirme, arayüz
data/        boylar, teçhizat, antrenman dersleri, hikâye metni, İngilizce çeviri
scenes/      oyun sahneleri (ana menü, maç, antrenman, hikâye, harita...)
scripts/     oyun kodu (karakter, dövüş, yapay zekâ, arena, ilerleme, arayüz)
tests/       fizik ve oynanış deneme sahneleri
```

Ayrıntılı geliştirme notları ve değişiklik geçmişi: [README_TR.md](README_TR.md)

## Tarih notu

Boyların görünüşü tarihî kaynaklardan esinlenir (Avrupa Hunları, Göktürk yazıtları, Turfan Uygurları,
Kıpçak yüz maskeli miğferleri, Büyük Selçuklu dönemi). Kurt başlı miğfer gibi bazı ögeler oyun için
yorumlanmış kurgudur. Ulu Bozkır ve karakterler hayal ürünüdür.

---

© 2026 Efecan. Tüm hakları saklıdır.
