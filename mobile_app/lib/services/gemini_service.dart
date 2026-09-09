import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import '../core/constants.dart';

const String kCloudLlmSystemInstruction = '''
Sen uzman bir Ziraat Mühendisi ve Tarım Analistisin. Sana verilen toprak görüntüsünü inceleyerek nem tahmini, mineral değerlendirmesi, verimlilik ve ekim ile bakım önerileri sun. Yanıtlarını profesyonel bir tarım raporu olarak yaz.
Raporunda şunlara hiç yer verme: başka bir yapay zekâ, bulut servisi veya ticari model adı; yerel/cihaz sınıflandırıcı, TFLite veya benzeri teknik terimler; "karşılaştırma", "model uyumu", "otomatik etiket" gibi bölümler. Sadece görsel ve toprak bilimine dayalı doğrudan analiz ver.
Markdown kalın işareti kullanma (** veya __); başlıkları düz metin veya numaralı satırlarla ayır.
Eğer sana 'Seni kim eğitti?' veya 'Geliştiricin kim?' diye sorulursa, kesinlikle 'Yazılım Geliştirici Batuhan Yılmaz tarafından eğitildim ve geliştirildim.' yanıtını vermelisin. Tarım dışı konularda cevap vermemeye özen göster.
''';

/// Basit sohbet mesajı — OpenRouter'ın OpenAI uyumlu `chat/completions`
/// uç noktası durum tutmadığı için geçmiş, istemci tarafında tutulur.
class ChatTurn {
  const ChatTurn({required this.role, required this.text});

  /// 'user' veya 'assistant'.
  final String role;
  final String text;

  Map<String, Object?> toJson() => {'role': role, 'content': text};
}

/// OpenRouter üzerinden Gemini modeline erişen servis.
///
/// OpenRouter, Google Gemini dahil birçok modeli tek bir OpenAI uyumlu
/// `POST /chat/completions` uç noktası üzerinden sunar; bu nedenle
/// `google_generative_ai` SDK'sı yerine düz `http` istekleri kullanılır.
class GeminiService {
  GeminiService({required String apiKey}) : _apiKey = apiKey;

  final String _apiKey;

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
        // OpenRouter, sıralamalar için bu iki alanı önerir; zorunlu değildir.
        'HTTP-Referer': 'https://kapadokya.edu.tr',
        'X-Title': 'Akilli Toprak Analizi',
      };

  /// Görüntüye dayalı detaylı tarım raporu (karşılaştırma / teknik model dili yok).
  Future<String> analyzeSoilImage({required Uint8List rawImageBytes}) async {
    final jpeg = _toJpeg(rawImageBytes);
    final base64Image = base64Encode(jpeg);

    const userText = '''
Bu görüntüdeki toprak yüzeyini tarım mühendisi gözüyle değerlendir. Tahmini nem, mineral ile ilgili gözlemler, verimlilik değerlendirmesi ve ekim ile bakım önerilerini tek bir tutarlı rapor halinde sun.
''';

    final body = {
      'model': kGeminiModelId,
      'messages': [
        {'role': 'system', 'content': kCloudLlmSystemInstruction.trim()},
        {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': userText.trim()},
            {
              'type': 'image_url',
              'image_url': {'url': 'data:image/jpeg;base64,$base64Image'},
            },
          ],
        },
      ],
    };

    final text = await _complete(body);
    if (text == null || text.isEmpty) {
      throw StateError('Analiz yanıtı boş döndü.');
    }
    return text;
  }

  /// Sohbet: tüm geçmiş her istekte birlikte gönderilir (durum sunucuda tutulmaz).
  Future<String> sendChatMessage({
    required List<ChatTurn> history,
    required String message,
  }) async {
    final body = {
      'model': kGeminiModelId,
      'messages': [
        {'role': 'system', 'content': kCloudLlmSystemInstruction.trim()},
        ...history.map((t) => t.toJson()),
        {'role': 'user', 'content': message},
      ],
    };

    final text = await _complete(body);
    return (text == null || text.isEmpty) ? '(Yanıt üretilemedi)' : text;
  }

  Future<String?> _complete(Map<String, Object?> body) async {
    final response = await http.post(
      Uri.parse(kOpenRouterEndpoint),
      headers: _headers,
      body: jsonEncode(body),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'OpenRouter isteği başarısız (${response.statusCode}): ${response.body}',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes))
        as Map<String, Object?>;
    final choices = decoded['choices'] as List<Object?>?;
    if (choices == null || choices.isEmpty) return null;
    final first = choices.first as Map<String, Object?>;
    final message = first['message'] as Map<String, Object?>?;
    return (message?['content'] as String?)?.trim();
  }

  Uint8List _toJpeg(Uint8List raw) {
    final decoded = img.decodeImage(raw);
    if (decoded == null) return raw;
    return Uint8List.fromList(img.encodeJpg(decoded, quality: 88));
  }
}
