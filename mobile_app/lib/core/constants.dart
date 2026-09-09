/// Toprak sınıfları (model çıkış sırasıyla aynı olmalı).
const List<String> kSoilLabels = [
  'coal_soil',
  'drought_soil',
  'normal_soil',
  'sandy_soil',
  'soil_insects_soil',
];

/// Keras `mobilenet_v2.preprocess_input` (mode=tf): önce /255, sonra [-1,1].
enum TfliteNormalize {
  /// p / 255.0
  div255,

  /// (p / 255.0 - 0.5) * 2.0  — MobileNetV2 / EfficientNet TF pipeline
  mobilenetV2Tf,

  /// Ham piksel (0-255) — model grafiğinde zaten bir `Rescaling(1/127.5, offset=-1)`
  /// katmanı gömülüyse (bu projenin eğitim pipeline'ında olduğu gibi) kullanılır.
  raw255,
}

/// Önce güncel dışa aktarımlar, yoksa eski yol.
const List<({String path, TfliteNormalize normalize})> kTfliteModelCandidates = [
  (
    path: 'assets/models/soil_model.tflite',
    normalize: TfliteNormalize.raw255,
  ),
];

/// `null` ise yukarıdaki dosya bazlı [normalize] kullanılır.
/// Tek bir `.tflite` dosyanız var ve MobileNetV2 ön işlemesi gerekiyorsa
/// (dosya adı hâlâ `soil_model.tflite` olsa bile) [TfliteNormalize.mobilenetV2Tf] yapın.
const TfliteNormalize? kTfliteNormalizeOverride = null;

/// OpenRouter üzerinden çağrılan bulut LLM model kimliği (Gemini, görüntü girişini destekler).
const String kGeminiModelId = 'google/gemini-2.5-flash';

/// OpenRouter chat completions uç noktası.
const String kOpenRouterEndpoint = 'https://openrouter.ai/api/v1/chat/completions';

const int kInputSize = 224;

const String kSoilLabelDisplayTr = 'coal_soil|Kömürlü / koyu toprak'
    '|drought_soil|Kurak / çatlamış toprak'
    '|normal_soil|Normal verimli toprak'
    '|sandy_soil|Kumlu toprak'
    '|soil_insects_soil|Böcek / canlı aktivitesi belirtileri';

String soilLabelTr(String key) {
  final parts = kSoilLabelDisplayTr.split('|');
  for (var i = 0; i + 1 < parts.length; i += 2) {
    if (parts[i] == key) return parts[i + 1];
  }
  return key;
}
