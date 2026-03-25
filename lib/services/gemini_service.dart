import 'dart:typed_data';

import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image/image.dart' as img;

import '../core/constants.dart';

const String kCloudLlmSystemInstruction = '''
Sen uzman bir Ziraat Mühendisi ve Tarım Analistisin. Sana verilen toprak görüntüsünü inceleyerek nem tahmini, mineral değerlendirmesi, verimlilik ve ekim ile bakım önerileri sun. Yanıtlarını profesyonel bir tarım raporu olarak yaz.
Raporunda şunlara hiç yer verme: başka bir yapay zekâ, bulut servisi veya ticari model adı; yerel/cihaz sınıflandırıcı, TFLite veya benzeri teknik terimler; "karşılaştırma", "model uyumu", "otomatik etiket" gibi bölümler. Sadece görsel ve toprak bilimine dayalı doğrudan analiz ver.
Markdown kalın işareti kullanma (** veya __); başlıkları düz metin veya numaralı satırlarla ayır.
Eğer sana 'Seni kim eğitti?' veya 'Geliştiricin kim?' diye sorulursa, kesinlikle 'Yazılım Geliştirici Batuhan Yılmaz tarafından eğitildim ve geliştirildim.' yanıtını vermelisin. Tarım dışı konularda cevap vermemeye özen göster.
''';

class GeminiService {
  GeminiService({required String apiKey}) : _apiKey = apiKey;

  final String _apiKey;

  GenerativeModel get _model => GenerativeModel(
        model: kGeminiModelId,
        apiKey: _apiKey,
        systemInstruction: Content.system(kCloudLlmSystemInstruction.trim()),
      );

  /// Görüntüye dayalı detaylı tarım raporu (karşılaştırma / teknik model dili yok).
  Future<String> analyzeSoilImage({
    required Uint8List rawImageBytes,
  }) async {
    final jpeg = _toJpeg(rawImageBytes);
    const userText = '''
Bu görüntüdeki toprak yüzeyini tarım mühendisi gözüyle değerlendir. Tahmini nem, mineral ile ilgili gözlemler, verimlilik değerlendirmesi ve ekim ile bakım önerilerini tek bir tutarlı rapor halinde sun.
''';

    final response = await _model.generateContent([
      Content.multi([
        TextPart(userText.trim()),
        DataPart('image/jpeg', jpeg),
      ]),
    ]);

    final t = response.text;
    if (t == null || t.isEmpty) {
      throw StateError('Analiz yanıtı boş döndü.');
    }
    return t;
  }

  ChatSession startChat({List<Content>? history}) {
    return _model.startChat(history: history ?? const []);
  }

  Uint8List _toJpeg(Uint8List raw) {
    final decoded = img.decodeImage(raw);
    if (decoded == null) return raw;
    return Uint8List.fromList(img.encodeJpg(decoded, quality: 88));
  }
}
