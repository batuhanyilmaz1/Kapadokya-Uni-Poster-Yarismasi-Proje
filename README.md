# Toprak Verimliliği Analiz Modeli

Kapadokya Üniversitesi Poster Yarışması kapsamında geliştirilen, toprak yüzey görüntülerinden verimlilik ve durum sınıflandırması yapan yapay zeka modeli ve bu modeli cihaz üzerinde (TFLite) çalıştırıp bulut tabanlı bir Gemini raporuyla destekleyen Flutter mobil uygulaması.

## Problem

Çiftçilerin ve tarım danışmanlarının toprağın durumunu (kuraklık, tuzluluk/kumluluk, zararlı canlı aktivitesi, organik/kömürleşmiş yapı vb.) hızlı ve düşük maliyetle değerlendirebilmesi için laboratuvar analizine ihtiyaç duyulmadan, sadece bir toprak fotoğrafı üzerinden ön tanı verebilecek bir sisteme ihtiyaç vardır. Bu proje, görüntü tabanlı bir derin öğrenme modeliyle toprağın sınıfını tahmin ederek tarımsal karar süreçlerini hızlandırmayı ve saha erişilebilirliğini artırmayı amaçlar.

## Teknolojiler

**Model geliştirme**
- **Python / TensorFlow-Keras 2.14** — model geliştirme ve eğitim
- **MobileNetV2 (Transfer Learning)** — ImageNet ön eğitimli omurga (backbone) üzerine kurulu sınıflandırma katmanı
- **NumPy, scikit-learn** — veri hazırlama ve değerlendirme metrikleri (precision, recall, f1-score, confusion matrix)
- **Matplotlib, Seaborn** — eğitim grafikleri ve karmaşıklık matrisi görselleştirme
- **Jupyter Notebook** — model geliştirme ve deney ortamı
- **Kaggle Datasets** — eğitim verisi kaynağı (soil-environment-analysis-dataset)
- **TensorFlow Lite** — mobil çıkarım için float16 kuantize model dışa aktarımı

**Mobil uygulama** (`mobile_app/`)
- **Flutter** — Android / iOS / Windows masaüstü hedefleyen tek kod tabanı
- **tflite_flutter** — `.tflite` modelini cihaz üzerinde (çevrimdışı) çalıştıran sınıflandırıcı
- **OpenRouter (Gemini 2.5 Flash)** — görüntüye dayalı detaylı tarım raporu ve sohbet asistanı için tek bir OpenAI uyumlu `chat/completions` uç noktası üzerinden çağrılan bulut LLM
- **sqflite** — geçmiş analizlerin yerel veritabanında saklanması
- **printing / pdf** — analiz raporunun PDF olarak dışa aktarılması
- **image_picker, connectivity_plus** — kamera/galeri erişimi ve çevrimiçi/çevrimdışı akış yönetimi

## Kurulum

### Model geliştirme (Python)

```bash
# TF 2.14 ile eğitildiği için Python 3.11 önerilir (TF 2.14, Python 3.12'yi desteklemez)
python -m venv .venv
.venv\Scripts\activate  # Windows
pip install "tensorflow==2.14.0" "numpy==1.23.5" matplotlib seaborn scikit-learn jupyter pillow
```

Model geliştirme notebook'unu çalıştırmak için:

```bash
jupyter notebook toprak_verimi/notebooks/model_training.ipynb
```

Eğitilmiş modelin farklı görüntüler üzerinde test edilmesi için `toprak_verimi/notebooks/inference_test.ipynb` kullanılabilir.

### Mobil uygulama (Flutter)

```bash
cd mobile_app
flutter pub get
flutter run -d windows   # veya -d chrome, -d <android-cihaz-id>, vb.
```

OpenRouter API anahtarı `mobile_app/lib/core/api_key_store.dart` içinde gömülüdür; kendi anahtarınızla değiştirmek isterseniz ya bu dosyayı düzenleyin ya da çalıştırırken üzerine yazın:

```bash
flutter run -d windows --dart-define=OPENROUTER_KEY=sk-or-v1-...
```

## Proje Yapısı

```
toprak_verimi/
├── notebooks/
│   ├── model_training.ipynb    # Veri hazırlama, eğitim, değerlendirme
│   └── inference_test.ipynb    # Eğitilmiş modelle örnek görüntü testleri
├── models/
│   └── soil_analysis_model_final.h5   # Eğitilmiş model çıktısı (Keras/H5)
├── results/
│   ├── egitim_sonu_parametre_grafikleri.png  # Eğitim/doğrulama grafikleri
│   ├── karmasiklik_matrisi.png               # Karmaşıklık matrisi
│   └── parametreler_sayisa.csv               # Sayısal sonuç/parametre özeti
└── test_images/
    └── *.jpg                   # Örnek toprak görüntüleri

mobile_app/                     # Flutter uygulaması
├── lib/
│   ├── core/                   # Sabitler, API anahtarı
│   ├── models/                 # SoilAnalysisRecord
│   ├── screens/                # Tahmin ve geçmiş sekmeleri
│   ├── services/                # TFLite sınıflandırıcı, OpenRouter/Gemini servisi, PDF, DB
│   ├── theme/                  # Uygulama teması
│   ├── utils/                  # Rapor metni biçimlendirme
│   └── widgets/                # Sohbet paneli
├── assets/models/
│   └── soil_model.tflite       # H5 modelden dönüştürülmüş, float16 kuantize TFLite modeli
└── android/ ios/                # Platform projeleri

docs/
└── poster.png                  # Yarışma posteri
```

## Özellikler

- **5 sınıflı toprak durumu tahmini**: `coal_soil` (kömürlü/koyu toprak), `drought_soil` (kurak/çatlamış toprak), `normal_soil` (normal verimli toprak), `sandy_soil` (kumlu toprak), `soil_insects_soil` (böcek/canlı aktivitesi belirtileri)
- **Transfer learning mimarisi**: 224x224 giriş boyutlu, MobileNetV2 tabanlı hafif ve hızlı bir sınıflandırıcı
- **%80 / %10 / %10** oranında eğitim, doğrulama ve test veri bölünmesi
- **Kapsamlı değerlendirme**: precision, recall, f1-score ve karmaşıklık matrisi ile model performansının doğrulanması
- **Görselleştirilmiş eğitim süreci**: doğruluk/kayıp grafikleri ile eğitim davranışının izlenebilirliği
- **Taşınabilir çıktı formatı**: eğitilen model `.h5` (Keras) ve `.tflite` (float16 kuantize, mobil) olarak dışa aktarılır
- **Cihaz üzerinde (offline) sınıflandırma**: Flutter uygulaması `.tflite` modeli internet gerektirmeden çalıştırır
- **Bulut destekli detaylı rapor**: İnternet varsa, OpenRouter üzerinden Gemini 2.5 Flash modeline görüntü gönderilerek nem, mineral, verimlilik ve ekim/bakım önerileri içeren bir tarım raporu üretilir
- **Toprak asistanı sohbeti**: Aynı OpenRouter/Gemini entegrasyonu üzerinden serbest metin sohbet
- **Geçmiş ve PDF**: Analizler yerel veritabanında saklanır, rapor PDF olarak paylaşılabilir

## Sonuçlar

### Eğitim Grafikleri

Eğitim ve doğrulama setleri üzerinde kayıp (loss), doğruluk (accuracy) ve F1-score değerlerinin epoch bazlı değişimi:

![Eğitim Grafikleri](toprak_verimi/results/egitim_sonu_parametre_grafikleri.png)

### Karmaşıklık Matrisi

Test seti üzerinde sınıf bazlı tahmin performansı:

![Karmaşıklık Matrisi](toprak_verimi/results/karmasiklik_matrisi.png)

Test setinde (493 örnek) tüm sınıflarda **%100 precision / recall / f1-score** elde edilmiştir. `.h5` modelden dönüştürülen `.tflite` (float16) model, aynı test görüntülerinde H5 modeliyle **birebir aynı tahminleri** üretecek şekilde doğrulanmıştır.

### Örnek Toprak Görüntüleri

Modelin sınıflandırma yaptığı toprak görüntülerinden örnekler:

<table>
  <tr>
    <td><img src="toprak_verimi/test_images/105.jpg" width="200" alt="Kömürlü/koyu toprak örneği"/></td>
    <td><img src="toprak_verimi/test_images/114.jpg" width="200" alt="Normal toprak örneği"/></td>
    <td><img src="toprak_verimi/test_images/115.jpg" width="200" alt="Toprak örneği"/></td>
  </tr>
</table>

## Mobil Uygulama

Uygulama iki aşamalı bir akış izler:

1. **Yerel (offline) tahmin** — Seçilen/çekilen fotoğraf, cihaz üzerinde `tflite_flutter` ile `soil_model.tflite` modelinden geçirilir; 5 sınıf için olasılık dağılımı ve en olası sınıf anında gösterilir. İnternet gerekmez.
2. **Bulut destekli detaylı rapor** — Cihaz çevrimiçiyse, aynı görüntü OpenRouter API'si üzerinden Gemini 2.5 Flash modeline gönderilir; model nem tahmini, mineral gözlemleri, verimlilik değerlendirmesi ve ekim/bakım önerilerini içeren bir tarım raporu üretir. Bu rapor PDF olarak dışa aktarılabilir ve geçmiş sekmesinde saklanır.

Ayrıca "Toprak Asistanı" sohbet paneli, aynı OpenRouter/Gemini entegrasyonunu kullanarak serbest metin sorulara (sulama, gübre, ekim vb.) yanıt verir.

### Doğrulama

Uygulama `flutter build windows` ile başarıyla derlenmiş ve `kapadokyauni.exe` olarak çalıştırılmıştır (model yükleme hatası vermeden, "Görsel" kartı ve "Sohbet" paneli ile birlikte). Cihaz üzerindeki `.tflite` modelin doğruluğu ayrıca komut satırında da doğrulanmıştır — aynı `soil_model.tflite` dosyası, `toprak_verimi/test_images/` altındaki 6 örnek görüntünün tamamında orijinal `.h5` modeliyle **birebir aynı sınıfı ve güven yüzdesini** üretmiştir:

| Görüntü | Tahmin | Güven |
|---|---|---|
| 1000.jpg | normal_soil | %100.0 |
| 105.jpg | coal_soil | %100.0 |
| 109.jpg | soil_insects_soil | %100.0 |
| 114.jpg | sandy_soil | %100.0 |
| 115.jpg | drought_soil | %100.0 |
| images.jpg | normal_soil | %99.8 |

## Poster

Yarışmaya sunulan poster:

![Poster](docs/poster.png)

## Yarışma Kabul Bilgisi

Proje, **3. Ulusal Yapay Zekâ Buluşması** kapsamında düzenlenen *Üniversite Öğrencileri Arası Poster Yarışması ve Oturumu*na "CNN Tabanlı Mobil Toprak Sınıflandırması" başlığıyla başvurmuş ve **168 referans numarasıyla kabul edilmiştir.**

![Kabul Maili](docs/kabul-maili.png)

> **Not:** Proje sahibi etkinliğe **fiziksel olarak katılamamıştır**; bu kayıt, kabul sürecinin ve çalışmanın değerlendirmeye layık görüldüğünün kalıcı bir referansı olarak README'de tutulmaktadır.
