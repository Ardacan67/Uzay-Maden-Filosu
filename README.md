# Solar System Mining

Ay yüzeyinde maden çıkar, 12 kademeli filonu kur ve her Galaksi Devri ile kalıcı bir Kuantum Çarpanı kazan. Türkçe ve İngilizce, sekiz farklı 3D dünyaya sahip clicker/idle oyunu. Godot 4 ve GDScript ile geliştirildi.

![Giriş menüsü](docs/oyun.png)

## Godot ile çalıştırma

1. İlk kurulumda GitHub Desktop üzerinden **File → Clone repository** ile `Ardacan67/Uzay-Maden-Filosu` deposunu indir.
2. Birleştirme sonrasında `main` dalını seçip **Fetch origin → Pull origin** yap. Henüz birleştirilmemiş bir sürümü denemek için ilgili PR dalını seçebilirsin.
3. Godot Proje Yöneticisi’nde **İçe Aktar** ile kökteki `project.godot` dosyasını aç. Kaynaklar ilk kez içe aktarıldıktan sonra **F5** ile başlat.

Test edilen sürüm **Godot 4.8 Standard**. Ek eklenti gerekmiyor. Sonraki güncellemelerde oyunu durdurup GitHub Desktop’tan son değişiklikleri çek, Godot’ta değişen kaynakları yeniden yükle ve F5’e bas.

## Kayıtlar ve gezegenler

- **Devam Et** son oynanan yuvayı açar. **Yeni Oyun** ile üç yuvadan birini seç. Dolu yuvayı değiştirmek için onay gerekir. **Kayıtlar** ekranında gezegen, kredi ve son kayıt saati gösterilir. Önceki sürümdeki kayıt birinci yuvadadır.
- Ay’da başlarsın. Farklı tesis türlerinin sayısı 2, 4, 6, 8, 9, 10 ve 12’ye ulaştığında sırasıyla Merkür, Venüs, Mars, Jüpiter, Satürn, Uranüs ve Neptün açılır. Gezegen adının iki yanındaki oklarla seyahat et. Filo ve üretim tüm gezegenlerde ortaktır. Gaz devlerindeki üsler kurgusal yüzer platformlardır.
- **Fare tekerleğini** oyun alanında ileri veya geri kaydırarak 1× ile 5× arasında yakınlaş. Ekrandaki − ve + düğmeleri de aynı işi yapar. Satın aldığın tesisin görseline tıklayarak tesisi yakından incele. Fiyatına tıklayarak yükselt.
- Ayarlar menüsündeki müzik düğmesi, efektlerden bağımsız çalışır.

![Mars üzerinde eritme rafinerisi](docs/refinery.png)

## İlk tur

- Ana menüden **Ayarlar** ile dili ve tam ekranı değiştir. **F11** tam ekranı açıp kapatır. **Esc** oyun ile ana menü arasında geçiş yapar. Godot editörü oyunu gömülü çalıştırıyorsa tam ekran için ayrı pencere modunu kullan.

- Ay’ı döndürmek için sol tuşu basılı tutup sürükle. Kazmak için Ay’a kısa tıkla veya **Boşluk** tuşuna bas. Başlangıçta her vuruş 5 kredi verir. %5 ihtimalle 5 kat kritik vuruş yaparsın.
- 30 kredinin 25’iyle **Lazer Sondaj** al. Otomatik üretim saniyede 2 krediyle başlar. Her yeni tesis türü gezegende bir üs kurar ve sonraki kademeyi açar. Aynı türü tekrar almak mevcut tesisi yükseltir.
- Mağazada **x1**, **x10** veya bütçene göre **MAX** seç. Satırdaki fiyat ve ek üretim seçili adede göre değişir. Her tesis seviyesinde fiyat %15 artar. Üretim 25, 50 ve 100. seviyelerde, sonrasında her 100 seviyede ikiye katlanır.
- İlk altı kademenin ardından **Derin Uzay** sekmesindeki altı tesise geç. **Geliştirmeler** sekmesinde tıklama gücü, kritik şansı, otomasyon, kritik hasar, cevher aktarımı ve derin uzay lojistiği var. Tıklama başına saniyelik gelirin %2’sini ek olarak alırsın. Cevher aktarımı bu payı artırır.
- İlk **Galaksi Devri** için tur boyunca 250 milyon kredi kazan ve Kobalt Kruvazörü al. Sonraki hedefler 5 milyar ve 100 milyar. Harcamalar ilerlemeyi azaltmaz. Gereken tesis her turda bir kademe ilerler, son tesiste sabitlenir.
- Hedefi tutturduğunda 1, hedefin 10 katında 2, 100 katında 3 kuantum puanı kazanırsın. Kalıcı çarpan puan biriktikçe daha yavaş artar. Onay verirsen tesisler ve geliştirmeler sıfırlanır, 30 kredi ile yeniden başlarsın.
- Eski kayıtlarda puanlar ve seviyeler korunur. Yeni dengeyle çarpan yeniden hesaplanır. Eski sürüm tur sayısını kaydetmediği için yeni hedef dizisi ilk hedeften başlar.

## Kayıt ve web

Oyun her 5 saniyede bir, satın alımlarda ve odağı kaybettiğinde kaydeder. Filo çevrimdışıyken 8 saate kadar tam üretim yapar. Kayıtlar Git deposunun dışında tutulur.

- Masaüstü kaydı `user://filo_v1.json`, yedeği `user://filo_v1.json.bak` içindedir. Godot’ta **Proje → Kullanıcı Veri Klasörünü Aç** ile ulaşabilirsin.
- Web sürümü aynı siteye ait `localStorage` içinde `uzay_maden_filosu_v1` anahtarını ve Godot’un kullanıcı dosyalarını kullanır. Web ile masaüstü arasında otomatik eşitleme yoktur.
- Web derlemesi için Godot sürümünle eşleşen dışa aktarma şablonlarını yükle, `build` klasörünü oluştur ve **Web** ön ayarıyla `build/index.html` dosyasına aktar. Klasörü HTTP üzerinden sun.

## Geliştirme ve test

Ekonomi `scripts/economy.gd`, kayıt `scripts/storage.gd`, ekran çizimi `scripts/hud.gd`, uzay animasyonu `scripts/space.gd` ve oyun akışı `scripts/main.gd` içinde.

```sh
godot --headless --editor --import
godot --headless --script tests/economy_test.gd
godot --headless --script tests/moon_test.gd
```

Testler oyuncu kaydına dokunmaz. Oxanium yazı tipinin SIL Open Font License metni [art/OFL.txt](art/OFL.txt) içindedir.

## Görsel kaynakları

Gezegen ve Güneş dokuları [Solar System Scope](https://www.solarsystemscope.com/textures/) tarafından [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) ile yayımlandı. [GemB1123 derlemesinden](https://github.com/GemB1123/gemb-planet-textures) alınan 1024×512 sürümleri oyun içi ışıklandırmayla gösterilir. Boyut, yörünge ve süreler oynanış için ölçeklendirildi.

Ay dokuları [NASA Scientific Visualization Studio, CGI Moon Kit](https://svs.gsfc.nasa.gov/4720/) çalışmasından alınmıştır. Görselleştirme Ernie Wright, NASA Goddard. Renk haritası LRO/LROC (NASA/GSFC/Arizona State University), yükseklik verisi LRO/LOLA (NASA/GSFC/MIT). Yükseklik haritası oyun için küçültülüp normalize edildi. Krater gölgelendirmesi görsel okunabilirlik için güçlendirildi. Tesisler ve yıldız alanı kurgusaldır.

### Ay kolonisi
Ay’a iniş yapıldıktan sonra WASD ile hareket edilir. Q alçaltır, E yükseltir. Sol tuşla sürüklemek kamerayı döndürür. Tekerlek yakınlaştırır. Satın alınan tesisin simgesi kamerayı tesise taşır.

Her astronot 3 kW güç, 4 L/s oksijen, günde 2 tarım ve 1 protein porsiyonu ile 1 yatak kullanır. En düşük karşılama oranı yaşanabilirliği belirler. Her yaşam alanı 4 yatak sağlar. Tam kapasitede her astronot gelire %10 ekler. Eksik kaynaklar bu bonusu yaşanabilirlik oranında azaltır. Görsel sınır 48 astronot ve 25 konuttur. Kaynak hesabı tüm nüfusu kapsar.

Astronot modeli [assetfactory – Astronaut rigged and animated](https://sketchfab.com/3d-models/astronaut-rigged-and-animated-f45039084a674080b42f5e171fd4f04c) için model dosyasında [Sketchfab Standard](https://sketchfab.com/licenses) lisansı belirtilmiştir. Model projenin genel lisansına dahil değildir.

### Yerleşim ve model kaynakları
Ay yüzeyinde kamera 0,25× seviyesine kadar uzaklaşır. Astronot simgesine tıklamak ilk astronotu takip eder. WASD ile serbest kameraya dönülür. Tesisler seviyeleriyle birlikte ayrı sıralara yayılır. Görsel sınırlar 15 panel dizisi, 3 tarım serası, 6 hayvancılık serası ve diğer üretim tesislerinin her biri için 4 birimdir.

Aşağıdaki modeller oyun için Godot kaynaklarına dönüştürüldü. Her biri kendi lisansına tabidir.

- [Solar Panel low poly](https://sketchfab.com/3d-models/solar-panel-low-poly-be81ba18edb04e03a68954d1ae680a6d) — adventurer, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Paneller ölçeklendirildi ve taşıyıcılara takıldı.
- [Greenhouse Park FBX Free](https://sketchfab.com/3d-models/greenhouse-park-fbx-free-b4fde1d1b8bc4cdd9002ddad4dbfb9c9) — Nicholas-3D, [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). Ticari olmayan kullanım içindir. Dış arazi ve çalılar çıkarıldı. Malzemeler birleştirildi, dokular küçültüldü ve cam değiştirildi. Hayvancılık sürümünde masa ve bitkilerin yerine bölmeler eklendi.
- [Hospital Bed](https://sketchfab.com/3d-models/hospital-bed-ca42ed2eaf2a489980b2f86550096932) — mythicalbat-, [Sketchfab Standard](https://sketchfab.com/licenses). Yatak parçaları malzemeye göre birleştirildi ve konuta uyarlandı.

### Astronot kontrolü
Ay yüzeyindeki bir astronota tıklayarak gözünden bakabilirsin. Fareyle yönel, WASD ile yürü ve Shift basılıyken koş. Boşluk ile düşük yerçekiminde zıpla. F ile yüzey kamerasına dön. Esc ayarları açar ve tekrar basıldığında kapatır. Ana menüye geçmek için Ayarlar içindeki Ana Menü düğmesini kullan.

Astronot görünümünde sadece üst bilgi çubuğu kalır. Tarım serasının turuncu işaretli iki kapısı arasındaki koridordan yürüyerek geçebilirsin. Koloni sakinleri tesislerde kısa molalar verip kendi yaşam alanlarına döner. Tarım serasının bitki ve masa yerleşimi orta geçit açmak için değiştirildi. Birinci şahıs eldivenleri assetfactory astronot modelinin ön kol ve el geometrisinden alındı.
