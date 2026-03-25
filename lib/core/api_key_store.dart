/// Bulut analiz API anahtarı yalnızca bu dosyada tutulur; kullanıcıdan istenmez.
///
/// Anahtarı güncellemek için `_embeddedGeminiApiKey` değerini düzenleyin.
/// İsteğe bağlı: CI veya yerel denemeler için `--dart-define=GEMINI_API_KEY=...`
/// doluysa gömülü anahtarın üzerine yazar.
class ApiKeyStore {
  ApiKeyStore._();

  static const String _embeddedGeminiApiKey =
      'AIzaSyBd774l6xLlR_9pzm6ItrjCBpimhWGjuz0';

  static const String _envGeminiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  /// Önce `dart-define`, dolu değilse gömülü `_embeddedGeminiApiKey`.
  static String get key =>
      _envGeminiKey.isNotEmpty ? _envGeminiKey : _embeddedGeminiApiKey;

  static Future<String> resolve() async => key;
}
