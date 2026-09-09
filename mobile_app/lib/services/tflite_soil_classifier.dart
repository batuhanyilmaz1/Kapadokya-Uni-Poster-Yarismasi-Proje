import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../core/constants.dart';

class SoilClassificationResult {
  SoilClassificationResult({
    required this.labelKey,
    required this.confidence,
    required this.probabilities,
  });

  final String labelKey;
  final double confidence;
  final List<double> probabilities;
}

/// Giriş tensörü [1,H,W,3] (NHWC) veya [1,3,H,W] (NCHW) için otomatik yerleşim.
class TfliteSoilClassifier {
  Interpreter? _interpreter;
  String? _loadError;
  String? _loadedAssetPath;
  TfliteNormalize _normalize = TfliteNormalize.div255;

  String? get loadError => _loadError;

  String? get loadedAssetPath => _loadedAssetPath;

  Future<void> load() async {
    _loadError = null;
    _loadedAssetPath = null;
    try {
      _interpreter?.close();
      _interpreter = null;

      final options = InterpreterOptions()..threads = 4;

      Object? lastError;
      for (final spec in kTfliteModelCandidates) {
        try {
          final interpreter =
              await Interpreter.fromAsset(spec.path, options: options);
          _interpreter = interpreter;
          _loadedAssetPath = spec.path;
          _normalize = kTfliteNormalizeOverride ?? spec.normalize;
          return;
        } catch (e) {
          lastError = e;
        }
      }
      _interpreter = null;
      _loadError = lastError?.toString() ?? 'Model yüklenemedi.';
    } catch (e) {
      _interpreter = null;
      _loadError = e.toString();
    }
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _loadedAssetPath = null;
  }

  bool get isReady => _interpreter != null;

  /// [imageBytes] JPEG/PNG vb. ham görüntü baytları — her çağrıda gerçek çıkarım yapılır.
  SoilClassificationResult? classifyBytes(Uint8List imageBytes) {
    final interpreter = _interpreter;
    if (interpreter == null) return null;

    final shape = interpreter.getInputTensor(0).shape;
    final layout = _parseInputLayout(shape);

    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) return null;

    final resized = img.copyResize(
      decoded,
      width: layout.width,
      height: layout.height,
      interpolation: img.Interpolation.linear,
    );

    final Object input = layout.nchw
        ? _tensorNchw(resized, layout.height, layout.width)
        : _tensorNhwc(resized, layout.height, layout.width);

    final outShape = interpreter.getOutputTensor(0).shape;
    final outLen = outShape.fold<int>(1, (a, b) => a * b);
    final output = [
      List<double>.filled(outLen, 0),
    ];

    interpreter.run(input, output);

    List<double> flat = output.first.map((e) => e.toDouble()).toList();
    if (flat.length != kSoilLabels.length) {
      flat = flat.take(kSoilLabels.length).toList();
    }

    flat = _asProbabilities(flat);

    var best = 0;
    var bestVal = double.negativeInfinity;
    for (var i = 0; i < flat.length; i++) {
      if (flat[i] > bestVal) {
        bestVal = flat[i];
        best = i;
      }
    }

    final label = best < kSoilLabels.length ? kSoilLabels[best] : 'unknown';
    return SoilClassificationResult(
      labelKey: label,
      confidence: bestVal.clamp(0.0, 1.0),
      probabilities: List<double>.from(flat),
    );
  }

  /// [1][y][x] → kanal vektörü (NHWC).
  List<List<List<List<double>>>> _tensorNhwc(
    img.Image resized,
    int h,
    int w,
  ) {
    return List.generate(
      1,
      (_) => List.generate(
        h,
        (y) => List.generate(
          w,
          (x) {
            final p = resized.getPixel(x, y);
            return _normalizeRgb(p.r, p.g, p.b);
          },
        ),
      ),
    );
  }

  /// [1][c][y][x] (NCHW).
  List<List<List<List<double>>>> _tensorNchw(
    img.Image resized,
    int h,
    int w,
  ) {
    return List.generate(
      1,
      (_) => List.generate(
        3,
        (c) => List.generate(
          h,
          (y) => List.generate(w, (x) {
            final p = resized.getPixel(x, y);
            final rgb = _normalizeRgb(p.r, p.g, p.b);
            return rgb[c];
          }),
        ),
      ),
    );
  }

  List<double> _normalizeRgb(num r, num g, num b) {
    switch (_normalize) {
      case TfliteNormalize.div255:
        return [r / 255.0, g / 255.0, b / 255.0];
      case TfliteNormalize.mobilenetV2Tf:
        return [
          (r / 255.0 - 0.5) * 2.0,
          (g / 255.0 - 0.5) * 2.0,
          (b / 255.0 - 0.5) * 2.0,
        ];
      case TfliteNormalize.raw255:
        return [r.toDouble(), g.toDouble(), b.toDouble()];
    }
  }

  /// Model zaten softmax çıktısı veriyorsa tekrar softmax UYGULANMAZ
  /// (aksi halde ~0.40 / ~0.15 yapay dağılım oluşur).
  static List<double> _asProbabilities(List<double> raw) {
    final sum = raw.fold<double>(0, (a, b) => a + b.abs());
    if (sum < 1e-6) return raw;
    var looksProb = true;
    var pos = 0.0;
    for (final v in raw) {
      if (v < -0.05 || v > 1.05) looksProb = false;
      if (v > 0) pos += v;
    }
    if (looksProb && (pos - 1.0).abs() < 0.15) return raw;

    final m = raw.reduce(math.max);
    final exps = raw.map((x) => math.exp(x - m)).toList();
    final eSum = exps.fold<double>(0, (a, b) => a + b);
    return exps.map((e) => e / eSum).toList();
  }
}

class _InputLayout {
  const _InputLayout({
    required this.height,
    required this.width,
    required this.nchw,
  });

  final int height;
  final int width;
  final bool nchw;
}

_InputLayout _parseInputLayout(List<int> shape) {
  if (shape.length != 4) {
    return const _InputLayout(
      height: kInputSize,
      width: kInputSize,
      nchw: false,
    );
  }
  final d1 = shape[1];
  final d2 = shape[2];
  final d3 = shape[3];

  // NCHW: [batch, 3, H, W]
  if (d1 == 3 && d2 >= 8 && d3 >= 8 && d2 == d3) {
    return _InputLayout(height: d2, width: d3, nchw: true);
  }
  // NHWC: [batch, H, W, 3]
  if (d3 == 3 && d1 >= 8 && d2 >= 8 && d1 == d2) {
    return _InputLayout(height: d1, width: d2, nchw: false);
  }
  // Tek kanal / seyrek kanal, son boyut küçük → NHWC
  if (d3 <= 8 && d1 >= 8 && d2 >= 8) {
    return _InputLayout(height: d1, width: d2, nchw: false);
  }
  // İlk boyut küçük (kanal) → NCHW
  if (d1 <= 8 && d2 >= 8 && d3 >= 8) {
    return _InputLayout(height: d2, width: d3, nchw: true);
  }
  // Eski varsayılan: ortadaki iki boyut H, W
  return _InputLayout(height: d2, width: d3, nchw: false);
}
