import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/soil_analysis_record.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'soil_history.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE analyses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  created_at TEXT NOT NULL,
  soil_label TEXT NOT NULL,
  confidence REAL NOT NULL,
  gemini_report TEXT NOT NULL
)
''');
      },
    );
  }

  Future<int> insertAnalysis({
    required String soilLabel,
    required double confidence,
    required String geminiReport,
  }) async {
    final db = await database;
    return db.insert('analyses', {
      'created_at': DateTime.now().toIso8601String(),
      'soil_label': soilLabel,
      'confidence': confidence,
      'gemini_report': geminiReport,
    });
  }

  Future<List<SoilAnalysisRecord>> listRecent({int limit = 100}) async {
    final db = await database;
    final rows = await db.query(
      'analyses',
      orderBy: 'id DESC',
      limit: limit,
    );
    return rows.map(SoilAnalysisRecord.fromMap).toList();
  }

  Future<Map<String, int>> countByLabel() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT soil_label, COUNT(*) as c FROM analyses GROUP BY soil_label',
    );
    final map = <String, int>{};
    for (final r in rows) {
      map[r['soil_label'] as String] = (r['c'] as int?) ?? 0;
    }
    return map;
  }

  Future<int> totalCount() async {
    final db = await database;
    final r = await db.rawQuery('SELECT COUNT(*) as c FROM analyses');
    return Sqflite.firstIntValue(r) ?? 0;
  }
}
