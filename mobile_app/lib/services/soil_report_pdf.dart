import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Markdown kalıntılarını PDF düz metnine indirger.
String plainTextForPdf(String markdownish) {
  var s = markdownish;
  s = s.replaceAllMapped(RegExp(r'\*\*(.+?)\*\*', dotAll: true), (m) => m.group(1) ?? '');
  s = s.replaceAll(RegExp(r'^\*\s', multiLine: true), '• ');
  return s.replaceAll('*', '').trim();
}

class SoilReportPdf {
  SoilReportPdf._();

  /// Sistem paylaşım sayfasıyla PDF indir / paylaş (Türkçe font, internet gerekir).
  static Future<void> share({
    required String soilTypeTr,
    required double confidence,
    required String reportText,
    DateTime? generatedAt,
  }) async {
    final when = generatedAt ?? DateTime.now();
    final dateStr = DateFormat('dd.MM.yyyy HH:mm').format(when);

    final base = await PdfGoogleFonts.notoSansRegular();
    final bold = await PdfGoogleFonts.notoSansBold();

    final reportBody = reportText.trim().isEmpty
        ? 'Çevrimdışı veya hata nedeniyle detaylı rapor üretilemedi.'
        : plainTextForPdf(reportText);

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: base, bold: bold),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          pw.Text(
            'Toprak analiz raporu',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Tarih: $dateStr', style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 20),
          pw.Text(
            'Tahmin edilen toprak tipi',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(soilTypeTr, style: const pw.TextStyle(fontSize: 14)),
          pw.SizedBox(height: 6),
          pw.Text(
            'Model güveni: %${(confidence * 100).toStringAsFixed(1)}',
            style: const pw.TextStyle(fontSize: 11),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Detaylı analiz ve öneriler',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Paragraph(
            text: reportBody,
            style: const pw.TextStyle(fontSize: 10, lineSpacing: 1.35),
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Akıllı Toprak Analizi',
            style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final safeName =
        'toprak_analiz_${when.year}${when.month.toString().padLeft(2, '0')}${when.day.toString().padLeft(2, '0')}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: safeName);
  }
}
