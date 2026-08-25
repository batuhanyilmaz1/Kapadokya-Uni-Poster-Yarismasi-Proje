# Toprak Verimliliği Analiz Modeli

Kapadokya Üniversitesi Poster Yarışması kapsamında geliştirilen, toprak yüzey görüntülerinden verimlilik ve durum sınıflandırması yapan yapay zeka modeli.

## Problem

Çiftçilerin ve tarım danışmanlarının toprağın durumunu (kuraklık, tuzluluk/kumluluk, zararlı canlı aktivitesi, organik/kömürleşmiş yapı vb.) hızlı ve düşük maliyetle değerlendirebilmesi için laboratuvar analizine ihtiyaç duyulmadan, sadece bir toprak fotoğrafı üzerinden ön tanı verebilecek bir sisteme ihtiyaç vardır. Bu proje, görüntü tabanlı bir derin öğrenme modeliyle toprağın sınıfını tahmin ederek tarımsal karar süreçlerini hızlandırmayı ve saha erişilebilirliğini artırmayı amaçlar.

## Teknolojiler

- **Python / TensorFlow-Keras** — model geliştirme ve eğitim
- **MobileNetV2 (Transfer Learning)** — ImageNet ön eğitimli omurga (backbone) üzerine kurulu sınıflandırma katmanı
- **NumPy, scikit-learn** — veri hazırlama ve değerlendirme metrikleri (precision, recall, f1-score, confusion matrix)
- **Matplotlib, Seaborn** — eğitim grafikleri ve karmaşıklık matrisi görselleştirme
- **Jupyter Notebook** — model geliştirme ve deney ortamı
- **Kaggle Datasets** — eğitim verisi kaynağı (soil-environment-analysis-dataset)

## Kurulum

```bash
# Depoyu klonlayın
git clone <repo-url>
cd Kapadokya-Uni-Poster-Yarismasi-Proje

# Gerekli Python paketlerini kurun
pip install tensorflow numpy matplotlib seaborn scikit-learn jupyter
```

Model geliştirme notebook'unu çalıştırmak için:

```bash
jupyter notebook toprak_verimi/notebooks/model_training.ipynb
```

Eğitilmiş modelin farklı görüntüler üzerinde test edilmesi için `toprak_verimi/notebooks/inference_test.ipynb` kullanılabilir.

## Proje Yapısı

```
toprak_verimi/
├── notebooks/
│   ├── model_training.ipynb    # Veri hazırlama, eğitim, değerlendirme
│   └── inference_test.ipynb    # Eğitilmiş modelle örnek görüntü testleri
├── models/
│   └── soil_analysis_model_final.h5   # Eğitilmiş model çıktısı
├── results/
│   ├── egitim_sonu_parametre_grafikleri.png  # Eğitim/doğrulama grafikleri
│   ├── karmasiklik_matrisi.png               # Karmaşıklık matrisi
│   └── parametreler_sayisa.csv               # Sayısal sonuç/parametre özeti
└── test_images/
    └── *.jpg                   # Örnek toprak görüntüleri
```

## Özellikler

- **5 sınıflı toprak durumu tahmini**: `coal_soil` (kömürlü/koyu toprak), `drought_soil` (kurak/çatlamış toprak), `normal_soil` (normal verimli toprak), `sandy_soil` (kumlu toprak), `soil_insects_soil` (böcek/canlı aktivitesi belirtileri)
- **Transfer learning mimarisi**: 224x224 giriş boyutlu, MobileNetV2 tabanlı hafif ve hızlı bir sınıflandırıcı
- **%80 / %10 / %10** oranında eğitim, doğrulama ve test veri bölünmesi
- **Kapsamlı değerlendirme**: precision, recall, f1-score ve karmaşıklık matrisi ile model performansının doğrulanması
- **Görselleştirilmiş eğitim süreci**: doğruluk/kayıp grafikleri ile eğitim davranışının izlenebilirliği
- **Taşınabilir çıktı formatı**: eğitilen modelin `.h5` formatında dışa aktarılması, farklı ortamlara entegrasyona uygun yapı

## Sonuçlar

### Eğitim Grafikleri

Eğitim ve doğrulama setleri üzerinde kayıp (loss), doğruluk (accuracy) ve F1-score değerlerinin epoch bazlı değişimi:

![Eğitim Grafikleri](toprak_verimi/results/egitim_sonu_parametre_grafikleri.png)

### Karmaşıklık Matrisi

Test seti üzerinde sınıf bazlı tahmin performansı:

![Karmaşıklık Matrisi](toprak_verimi/results/karmasiklik_matrisi.png)

Test setinde (493 örnek) tüm sınıflarda **%100 precision / recall / f1-score** elde edilmiştir.

### Örnek Toprak Görüntüleri

Modelin sınıflandırma yaptığı toprak görüntülerinden örnekler:

<table>
  <tr>
    <td><img src="toprak_verimi/test_images/105.jpg" width="200" alt="Kömürlü/koyu toprak örneği"/></td>
    <td><img src="toprak_verimi/test_images/114.jpg" width="200" alt="Normal toprak örneği"/></td>
    <td><img src="toprak_verimi/test_images/115.jpg" width="200" alt="Toprak örneği"/></td>
  </tr>
</table>
