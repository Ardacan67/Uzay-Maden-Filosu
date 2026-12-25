# Derin Uzay Madenciliği

Ay yüzeyinde maden çıkar, 12 kademeli filonu kur ve her Galaksi Devri ile kalıcı bir Kuantum Çarpanı kazan. Türkçe ve İngilizce, 3D Ay sahnesine sahip clicker/idle oyunu. Godot 4 ve GDScript ile geliştirildi.

![Giriş menüsü](docs/oyun.png)

## Godot ile çalıştırma

1. İlk kurulumda GitHub Desktop üzerinden **File → Clone repository** ile `Ardacan67/Uzay-Maden-Filosu` deposunu indir.
2. Birleştirme sonrasında `main` dalını seçip **Fetch origin → Pull origin** yap. Henüz birleştirilmemiş bir sürümü denemek için ilgili PR dalını seçebilirsin.
3. Godot Proje Yöneticisi’nde **İçe Aktar** ile kökteki `project.godot` dosyasını aç. Kaynaklar ilk kez içe aktarıldıktan sonra **F5** ile başlat.

Test edilen sürüm **Godot 4.7.2 Standard**. Ek eklenti gerekmiyor. Sonraki güncellemelerde oyunu durdurup GitHub Desktop’tan son değişiklikleri çek, Godot’ta değişen kaynakları yeniden yükle ve F5’e bas.

## İlk tur

- Ana menüden **Ayarlar** ile dili ve tam ekranı değiştir. **F11** tam ekranı açıp kapatır. **Esc** oyun ile ana menü arasında geçiş yapar. Godot editörü oyunu gömülü çalıştırıyorsa tam ekran için ayrı pencere modunu kullan.

- Ay’ı döndürmek için sol tuşu basılı tutup sürükle. Kazmak için Ay’a kısa tıkla veya **Boşluk** tuşuna bas. Başlangıçta her vuruş 5 kredi verir. %5 ihtimalle 5 kat kritik vuruş yaparsın.
- 30 kredinin 25’iyle **Lazer Sondaj** al. Otomatik üretim saniyede 2 krediyle başlar. Her yeni tesis türü Ay yüzeyinde bir üs kurar ve sonraki kademeyi açar. Aynı türü tekrar almak mevcut tesisi yükseltir.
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

## Ay yüzeyi

![Ay üssü ve ilk altı tesis](docs/ay.png)

Ay dokuları [NASA Scientific Visualization Studio, CGI Moon Kit](https://svs.gsfc.nasa.gov/4720/) çalışmasından alınmıştır. Görselleştirme Ernie Wright, NASA Goddard. Renk haritası LRO/LROC (NASA/GSFC/Arizona State University), yükseklik verisi LRO/LOLA (NASA/GSFC/MIT). Yükseklik haritası oyun için küçültülüp normalize edildi. Krater gölgelendirmesi görsel okunabilirlik için güçlendirildi. Tesisler ve yıldız alanı kurgusaldır.
