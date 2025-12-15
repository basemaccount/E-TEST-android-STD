# Atık Tanıma Flutter Uygulaması Mimarisi

Bu belge, Flutter ile geliştirilen atık tanıma uygulamasının mimarisini, tasarım kararlarını ve özelliklerini özetlemektedir.

## 1. Genel Bakış

Uygulamanın temel amacı, kullanıcının mobil cihazının kamerasıyla veya galerisinden seçtiği bir atık fotoğrafını analiz ederek, atığın türünü (Organik, Geri Dönüştürülebilir, Tehlikeli vb.) tespit etmektir. Bu, TFLite kullanılarak entegre edilen bir makine öğrenmesi modeli ile gerçekleştirilir.

## 2. Uygulanan Özellikler ve Tasarım

### 2.1. Kullanıcı Arayüzü (UI) ve Deneyim (UX)

- **Modern Tasarım:** Uygulama, Google'ın Material 3 tasarım prensiplerine uygun olarak geliştirilmiştir. `Card` widget'ları, yuvarlatılmış köşeler ve gölgelerle modern ve temiz bir görünüm sağlanmıştır.
- **Tema Desteği:** `provider` paketi kullanılarak aydınlık (light) ve karanlık (dark) mod arasında geçiş yapma özelliği eklenmiştir. Tema renkleri, `ColorScheme.fromSeed` kullanılarak tek bir ana renkten (yeşil) türetilmiştir.
- **Özel Fontlar:** `google_fonts` paketi entegre edilerek `Oswald` ve `Roboto` gibi okunaklı ve estetik fontlar başlıklar ve metinler için kullanılmıştır.
- **Duyarlı Arayüz:** Arayüz, farklı ekran boyutlarına uyum sağlayacak şekilde tasarlanmıştır. `SingleChildScrollView` sayesinde içerik ekrana sığmadığında kaydırma özelliği aktif olur.

### 2.2. Çekirdek İşlevsellik

- **Resim Seçme:** `image_picker` paketi kullanılarak kullanıcının hem galeriden bir resim seçmesine hem de doğrudan kamerayı kullanarak yeni bir fotoğraf çekmesine olanak tanınmıştır.
- **Asenkron İşlemler:** Resim seçme ve analiz işlemleri sırasında kullanıcı arayüzünün kilitlenmemesi için `async/await` yapısı kullanılmıştır. Butonlar, bir işlem devam ederken (`_isPicking`, `_isAnalyzing`) devre dışı bırakılarak mükerrer tıklamalar önlenmiştir.
- **Makine Öğrenmesi Entegrasyonu (TFLite):
**
  - **Model Yükleme:** Uygulama başlangıcında (`initState`), `tflite_flutter` paketi aracılığıyla `assets` klasöründe bulunan `model.tflite` modeli ve `labels.txt` etiket dosyası asenkron olarak yüklenir.
  - **Analiz Simülasyonu:** Gerçek bir modelin entegrasyonunu kolaylaştırmak için `_analyzeImage` fonksiyonu içerisinde bir simülasyon mantığı kurulmuştur. Bu mantık, 2 saniyelik sahte bir gecikme sonrası `labels.txt` dosyasından rastgele bir sonuç seçer ve ekranda gösterir.
  - **Hata Yönetimi:** Model veya etiket dosyaları yüklenemediğinde kullanıcı bilgilendirilir.

### 2.3. Durum Yönetimi (State Management)

- **Provider:** Uygulama genelindeki tema değişikliği durumu, basit ve etkili bir çözüm olan `provider` ve `ChangeNotifier` kullanılarak yönetilmektedir.
- **Lokal State:** `HomePage` içerisindeki resim, analiz sonucu ve yüklenme durumu gibi geçici veriler, `StatefulWidget`'ın kendi `setState` mekanizması ile yönetilmiştir. Bu, ilgili sayfanın kendi içindeki durumlar için en verimli yaklaşımdır.

## 3. Geliştirme Süreci ve Sorun Giderme

- **Flutter Sürüm Yükseltme:** Geliştirme sürecinin başında, modern araçları kullanabilmek için Flutter SDK'sı `3.35.2`'den `3.38.4` sürümüne yükseltilmiştir.
- **Android Lisansları:** `flutter doctor` ile tespit edilen eksik Android lisansları, `flutter doctor --android-licenses` komutu çalıştırılarak kabul edilmiştir.
- **Paket Uyumluluğu:** Flutter SDK'sı yükseltildikten sonra `tflite_flutter` paketinin eski sürümünden kaynaklanan bir derleme hatası (`UnmodifiableUint8ListView`) tespit edilmiştir. Bu sorun, `pubspec.yaml` dosyasında paketin sürümü `^0.12.1`'e yükseltilerek ve `flutter pub get` çalıştırılarak çözülmüştür.

## 4. Proje Yapısı

```
/lib
  main.dart       # Uygulamanın ana giriş noktası, tüm UI ve iş mantığı
/assets
  model.tflite    # Makine öğrenmesi modeli (placeholder)
  labels.txt      # Model etiketleri (placeholder)
pubspec.yaml      # Proje bağımlılıkları ve asset bildirimleri
blueprint.md    # Bu dosya
```

## 5. Mevcut Plan (İskelet Tamamlandı)

Bu aşama itibarıyla uygulamanın tüm iskeleti tamamlanmıştır. Uygulama derlenmekte, çalışmakta ve tüm temel özellikleri (UI, resim seçme, sahte analiz) barındırmaktadır. 

**Sıradaki Adımlar (Kullanıcı Tarafından Yapılacaklar):**
1.  `assets/model.tflite` dosyasını gerçek, eğitilmiş bir model ile değiştirmek.
2.  `assets/labels.txt` dosyasını modele uygun etiketlerle güncellemek.
3.  `lib/main.dart` içindeki `_analyzeImage` fonksiyonunda bulunan sahte analiz mantığını, gerçek resim ön işleme ve model tahmin kodları ile değiştirmek.
