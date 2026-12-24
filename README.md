# Uzay Maden Filosu

Asteroiti kaz, altı kademeli filonu kur ve her Galaksi Devri ile kalıcı bir Kuantum Çarpanı kazan. Türkçe, tek ekranlı 2D clicker/idle oyunu. Godot 4 ve GDScript ile geliştirildi.

![Orion Kuşağı ve filo mağazası](docs/oyun.png)

## Godot ile çalıştırma

1. İlk kurulumda GitHub Desktop üzerinden **File → Clone repository** ile `Ardacan67/Uzay-Maden-Filosu` deposunu indir.
2. Birleştirme sonrasında `main` dalını seçip **Fetch origin → Pull origin** yap. Henüz birleştirilmemiş bir sürümü denemek için ilgili PR dalını seçebilirsin.
3. Godot Proje Yöneticisi’nde **İçe Aktar** ile kökteki `project.godot` dosyasını aç. Kaynaklar ilk kez içe aktarıldıktan sonra **F5** ile başlat.

Test edilen sürüm **Godot 4.7.2 Standard**. Ek eklenti gerekmiyor. Sonraki güncellemelerde oyunu durdurup GitHub Desktop’tan son değişiklikleri çek, Godot’ta değişen kaynakları yeniden yükle ve F5’e bas.

## İlk tur

- Farenin sol tuşuyla asteroite tıkla veya **Boşluk** tuşuna bas. Başlangıçta her vuruş 5 kredi verir. %5 ihtimalle 5 kat kritik vuruş yaparsın.
- 30 kredinin 25’iyle **Lazer Sondaj** al. Otomatik üretim saniyede 2 krediyle başlar. Her yeni tesis türü bir sektör ve sonraki tesisin kilidini açar.
- Mağazada **x1**, **x10** veya bütçene göre **MAX** seç. Satırdaki fiyat ve ek üretim seçili adede göre değişir. Her tesis seviyesinde fiyat %15 artar. Üretim 25, 50 ve 100. seviyelerde, sonrasında her 100 seviyede ikiye katlanır.
- **Geliştirmeler** sekmesinde tıklama gücünü, kritik şansını ve otomasyon hızını artır. Tıklama başına ayrıca saniyelik gelirin %5’ini alırsın.
- Bir turda toplam 10 milyon kredi kazandığında **Galaksi Devri** açılır. Harcamalar ilerlemeyi azaltmaz. 10M, 40M ve 90M eşiklerinde sırasıyla +0.5, +1 ve +1.5 kalıcı çarpan kazanırsın. Onay verirsen tesisler ve geliştirmeler sıfırlanır, 30 kredi ile yeniden başlarsın.
- **Esc** açık pencereyi kapatır. Ayarlardan sesi ve hareketi kapatabilir, elle kayıt alabilirsin.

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
```

Testler oyuncu kaydına dokunmaz. Oxanium yazı tipinin SIL Open Font License metni [art/OFL.txt](art/OFL.txt) içindedir.
