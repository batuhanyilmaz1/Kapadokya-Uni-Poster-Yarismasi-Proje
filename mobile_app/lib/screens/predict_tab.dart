import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api_key_store.dart';
import '../core/constants.dart';
import '../services/database_service.dart';
import '../services/gemini_service.dart';
import '../services/network_status.dart';
import '../services/soil_report_pdf.dart';
import '../services/tflite_soil_classifier.dart';
import '../theme/app_theme.dart';
import '../utils/report_text_format.dart';
import '../widgets/soil_chat_sheet.dart';

class PredictTab extends StatefulWidget {
  const PredictTab({super.key});

  @override
  State<PredictTab> createState() => _PredictTabState();
}

class _PredictTabState extends State<PredictTab> {
  final _picker = ImagePicker();
  final _classifier = TfliteSoilClassifier();

  Uint8List? _imageBytes;
  SoilClassificationResult? _tflite;
  String? _geminiReport;
  String? _geminiBanner;

  bool _loadingModel = true;
  bool _runningTflite = false;
  bool _runningGemini = false;
  bool _pdfBusy = false;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    setState(() => _loadingModel = true);
    await _classifier.load();
    if (!mounted) return;
    setState(() => _loadingModel = false);
  }

  @override
  void dispose() {
    _classifier.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final x = await _picker.pickImage(source: source, maxWidth: 1600);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    if (!mounted) return;
    setState(() {
      _imageBytes = bytes;
      _tflite = null;
      _geminiReport = null;
      _geminiBanner = null;
      _pdfBusy = false;
    });
    await _runPipeline(bytes);
  }

  Future<void> _runPipeline(Uint8List bytes) async {
    if (!_classifier.isReady) {
      setState(() {
        _geminiBanner =
            'Yerel tahmin modeli yüklenemedi. assets/models/ altında uygun .tflite dosyası olduğundan emin olun.';
      });
      return;
    }

    setState(() => _runningTflite = true);
    final t = _classifier.classifyBytes(bytes);
    if (!mounted) return;
    setState(() {
      _runningTflite = false;
      _tflite = t;
    });

    if (t == null) {
      setState(() {
        _geminiBanner = 'Görüntü işlenemedi.';
      });
      return;
    }

    final online = await NetworkStatus.instance.isOnline;
    if (!mounted) return;

    if (!online) {
      setState(() {
        _geminiReport = null;
        _geminiBanner = 'Lütfen internete bağlanın';
      });
      await DatabaseService.instance.insertAnalysis(
        soilLabel: t.labelKey,
        confidence: t.confidence,
        geminiReport: '',
      );
      return;
    }

    final apiKey = await ApiKeyStore.resolve();
    if (!mounted) return;
    if (apiKey.isEmpty) {
      setState(() {
        _geminiReport = null;
        _geminiBanner =
            'Bulut analiz anahtarı tanımlı değil. lib/core/api_key_store.dart içinde anahtarı güncelleyin.';
      });
      await DatabaseService.instance.insertAnalysis(
        soilLabel: t.labelKey,
        confidence: t.confidence,
        geminiReport: '',
      );
      return;
    }

    setState(() {
      _runningGemini = true;
      _geminiBanner = null;
    });

    try {
      final gemini = GeminiService(apiKey: apiKey);
      final report = await gemini.analyzeSoilImage(rawImageBytes: bytes);
      if (!mounted) return;
      setState(() {
        _runningGemini = false;
        _geminiReport = report;
      });
      await DatabaseService.instance.insertAnalysis(
        soilLabel: t.labelKey,
        confidence: t.confidence,
        geminiReport: report,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _runningGemini = false;
        _geminiReport = null;
        _geminiBanner = 'Detaylı rapor alınamadı: $e';
      });
      await DatabaseService.instance.insertAnalysis(
        soilLabel: t.labelKey,
        confidence: t.confidence,
        geminiReport: '',
      );
    }
  }

  Future<void> _exportReportPdf() async {
    final t = _tflite;
    final report = _geminiReport;
    if (t == null || report == null || report.trim().isEmpty) return;
    setState(() => _pdfBusy = true);
    try {
      await SoilReportPdf.share(
        soilTypeTr: soilLabelTr(t.labelKey),
        confidence: t.confidence,
        reportText: report,
        generatedAt: DateTime.now(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF oluşturulamadı: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _pdfBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _loadModel,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Fotoğraf yükleyin; önce yerel tahmin, internet varken detaylı analiz raporu üretilir.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.earth,
                    ),
              ),
              const SizedBox(height: 16),
              if (_loadingModel)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (_classifier.loadError != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Model yüklenemedi:\n${_classifier.loadError}',
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              _ImagePickerCard(
                imageBytes: _imageBytes,
                onCamera: () => _pick(ImageSource.camera),
                onGallery: () => _pick(ImageSource.gallery),
              ),
              if (_runningTflite) ...[
                const SizedBox(height: 16),
                const _LoadingCard(label: 'Yerel tahmin yapılıyor…'),
              ],
              if (_tflite != null) ...[
                const SizedBox(height: 16),
                _PredictionSummaryCard(result: _tflite!),
              ],
              if (_geminiBanner != null) ...[
                const SizedBox(height: 12),
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _geminiBanner == 'Lütfen internete bağlanın'
                              ? Icons.wifi_off
                              : Icons.info_outline,
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _geminiBanner!,
                            style: TextStyle(
                              color:
                                  Theme.of(context).colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (_runningGemini) ...[
                const SizedBox(height: 16),
                const _LoadingCard(label: 'Detaylı analiz raporu hazırlanıyor…'),
              ],
              if (_geminiReport != null && _geminiReport!.isNotEmpty) ...[
                const SizedBox(height: 16),
                _DetailedReportCard(
                  raw: _geminiReport!,
                  pdfBusy: _pdfBusy,
                  onExportPdf: _exportReportPdf,
                ),
              ],
              const SizedBox(height: 80),
            ],
          ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            onPressed: () => SoilChatSheet.show(
              context,
              soilContext:
                  _tflite != null ? soilLabelTr(_tflite!.labelKey) : null,
            ),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Sohbet'),
          ),
        ),
      ],
    );
  }
}

class _ImagePickerCard extends StatelessWidget {
  const _ImagePickerCard({
    required this.imageBytes,
    required this.onCamera,
    required this.onGallery,
  });

  final Uint8List? imageBytes;
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Görsel',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
            ),
            const SizedBox(height: 12),
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.sand.withValues(alpha: 0.35),
                    border: Border.all(color: AppColors.sand),
                  ),
                  child: imageBytes == null
                      ? Center(
                          child: Icon(
                            Icons.landscape_outlined,
                            size: 56,
                            color: AppColors.earth.withValues(alpha: 0.5),
                          ),
                        )
                      : Image.memory(imageBytes!, fit: BoxFit.cover),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onCamera,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Kamera'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onGallery,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Galeri'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PredictionSummaryCard extends StatelessWidget {
  const _PredictionSummaryCard({required this.result});

  final SoilClassificationResult result;

  @override
  Widget build(BuildContext context) {
    final tr = soilLabelTr(result.labelKey);
    final pct = (result.confidence * 100).toStringAsFixed(0);
    final top = _topKLabels(result.probabilities, 3).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tahmin özeti',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.forest,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
            ),
            const SizedBox(height: 12),
            Text(
              tr,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                    height: 1.2,
                  ),
            ),
            const SizedBox(height: 16),
            _SummaryLine(
              icon: Icons.speed_outlined,
              text: 'Güven: %$pct — ${_confidenceVerdict(result.confidence)}',
            ),
            if (top.length >= 2 && top[1].$2 >= 0.1) ...[
              const SizedBox(height: 8),
              _SummaryLine(
                icon: Icons.compare_arrows,
                text:
                    'İkinci olasılık: ${soilLabelTr(top[1].$1)} (%${(top[1].$2 * 100).toStringAsFixed(0)})',
              ),
            ],
            if (top.length >= 3 && top[2].$2 >= 0.08) ...[
              const SizedBox(height: 6),
              _SummaryLine(
                icon: Icons.layers_outlined,
                text:
                    'Üçüncü: ${soilLabelTr(top[2].$1)} (%${(top[2].$2 * 100).toStringAsFixed(0)})',
              ),
            ],
            const SizedBox(height: 10),
            Text(
              _shortSituationNote(result),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.earth,
                    height: 1.45,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.leaf),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.35,
                ),
          ),
        ),
      ],
    );
  }
}

String _confidenceVerdict(double p) {
  if (p >= 0.72) return 'yüksek';
  if (p >= 0.45) return 'orta';
  return 'düşük — farklı açıdan tekrar fotoğraf önerilir';
}

String _shortSituationNote(SoilClassificationResult r) {
  final key = r.labelKey;
  if (key == 'drought_soil') {
    return 'Görüntü kurak / çatlamış toprak paternine yakın; sulama ve örtüleme kararlarında raporu kullanın.';
  }
  if (key == 'sandy_soil') {
    return 'Kumlu doku baskın görünüyor; su ve besin tutma kapasitesi sınırlı olabilir.';
  }
  if (key == 'coal_soil') {
    return 'Koyu, organik ağırlıklı bir profil öne çıkıyor; aşırı kompaktlık ve drenajı göz önünde bulundurun.';
  }
  if (key == 'soil_insects_soil') {
    return 'Canlı / faunal aktivite izleri dikkat çekiyor; zararlı/beneficial ayrımı için raporu inceleyin.';
  }
  if (key == 'normal_soil') {
    return 'Genel olarak dengeli bir profil; yine de mahsul ve mevsime göre rapordaki önerilere bakın.';
  }
  return 'Aşağıdaki detaylı raporda nem, mineral ve bakım önerileri yer alır.';
}

/// (labelKey, probability) azalan olasılığa göre.
Iterable<(String, double)> _topKLabels(List<double> probs, int k) {
  final idx = List<int>.generate(probs.length, (i) => i);
  idx.sort((a, b) => probs[b].compareTo(probs[a]));
  return idx.take(k).map((i) {
    final key = i < kSoilLabels.length ? kSoilLabels[i] : '?';
    return (key, probs[i]);
  });
}

class _DetailedReportCard extends StatelessWidget {
  const _DetailedReportCard({
    required this.raw,
    required this.pdfBusy,
    required this.onExportPdf,
  });

  final String raw;
  final bool pdfBusy;
  final VoidCallback onExportPdf;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Detaylı analiz raporu',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Nem, mineral ve ekim önerileri',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.earth,
                  ),
            ),
            const SizedBox(height: 12),
            ReportTextFormat.selectableReport(context, raw),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed: pdfBusy ? null : onExportPdf,
                icon: pdfBusy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.picture_as_pdf_outlined),
                label: Text(
                  pdfBusy ? 'PDF hazırlanıyor…' : 'PDF olarak paylaş / indir',
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.forest,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
