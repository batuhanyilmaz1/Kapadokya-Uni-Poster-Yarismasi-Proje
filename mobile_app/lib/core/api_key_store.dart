/// Bulut analiz API anahtarı (OpenRouter) kaynak koduna gömülmez; güvenlik
/// nedeniyle yalnızca ortam değişkeninden okunur.
///
/// OpenRouter, Gemini modellerine tek bir OpenAI uyumlu uç nokta üzerinden
/// erişim sağlar (bkz. [kOpenRouterEndpoint] / [kGeminiModelId] — constants.dart).
///
/// Çalıştırırken anahtarı şu şekilde geçirin:
/// `flutter run --dart-define=OPENROUTER_KEY=sk-or-v1-...`
class ApiKeyStore {
  ApiKeyStore._();

  static const String _embeddedOpenRouterApiKey = '';

  static const String _envOpenRouterKey = String.fromEnvironment(
    'OPENROUTER_KEY',
    defaultValue: '',
  );

  /// Önce `dart-define`, dolu değilse gömülü `_embeddedOpenRouterApiKey`.
  static String get key => _envOpenRouterKey.isNotEmpty
      ? _envOpenRouterKey
      : _embeddedOpenRouterApiKey;

  static Future<String> resolve() async => key;
}
