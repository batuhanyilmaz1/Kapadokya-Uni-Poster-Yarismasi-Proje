class SoilAnalysisRecord {
  SoilAnalysisRecord({
    required this.id,
    required this.createdAt,
    required this.soilLabel,
    required this.confidence,
    required this.geminiReport,
  });

  final int id;
  final DateTime createdAt;
  final String soilLabel;
  final double confidence;

  /// Boş olabilir (çevrimdışı veya hata).
  final String geminiReport;

  Map<String, Object?> toMap() => {
        'id': id,
        'created_at': createdAt.toIso8601String(),
        'soil_label': soilLabel,
        'confidence': confidence,
        'gemini_report': geminiReport,
      };

  static SoilAnalysisRecord fromMap(Map<String, Object?> map) {
    return SoilAnalysisRecord(
      id: map['id'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
      soilLabel: map['soil_label'] as String,
      confidence: (map['confidence'] as num).toDouble(),
      geminiReport: (map['gemini_report'] as String?) ?? '',
    );
  }
}
