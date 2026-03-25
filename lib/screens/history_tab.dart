import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/soil_analysis_record.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../utils/report_text_format.dart';

class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  Future<_HistorySnapshot>? _future;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    setState(() {
      _future = _fetch();
    });
  }

  Future<_HistorySnapshot> _fetch() async {
    final items = await DatabaseService.instance.listRecent();
    final total = await DatabaseService.instance.totalCount();
    final byLabel = await DatabaseService.instance.countByLabel();
    return _HistorySnapshot(
      items: items,
      total: total,
      byLabel: byLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _refresh(),
      child: FutureBuilder<_HistorySnapshot>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 120),
                Center(child: CircularProgressIndicator()),
              ],
            );
          }
          final data = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              _StatsCard(total: data.total, byLabel: data.byLabel),
              const SizedBox(height: 16),
              Text(
                'Geçmiş analizler',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.forest,
                    ),
              ),
              const SizedBox(height: 8),
              if (data.items.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Henüz kayıtlı analiz yok.'),
                  ),
                )
              else
                ...data.items.map((e) => _HistoryTile(record: e)),
              const SizedBox(height: 16),
              _DeveloperCard(),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

class _HistorySnapshot {
  _HistorySnapshot({
    required this.items,
    required this.total,
    required this.byLabel,
  });

  final List<SoilAnalysisRecord> items;
  final int total;
  final Map<String, int> byLabel;
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.total, required this.byLabel});

  final int total;
  final Map<String, int> byLabel;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Özet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
            ),
            const SizedBox(height: 8),
            Text('Toplam analiz: $total'),
            if (byLabel.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...byLabel.entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${soilLabelTr(e.key)}: ${e.value}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.earth,
                        ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.record});

  final SoilAnalysisRecord record;

  @override
  Widget build(BuildContext context) {
    final date =
        '${record.createdAt.year}-${record.createdAt.month.toString().padLeft(2, '0')}-${record.createdAt.day.toString().padLeft(2, '0')} '
        '${record.createdAt.hour.toString().padLeft(2, '0')}:${record.createdAt.minute.toString().padLeft(2, '0')}';
    final conf = (record.confidence * 100).toStringAsFixed(1);
    final emptyReport = record.geminiReport.trim().isEmpty;
    final preview = emptyReport
        ? 'Detaylı rapor yok (çevrimdışı veya hata).'
        : record.geminiReport.trim();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        leading: const Icon(Icons.history, color: AppColors.leaf),
        title: Text(soilLabelTr(record.soilLabel)),
        subtitle: Text('Tahmin güveni: %$conf · $date'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: emptyReport
                  ? Text(
                      preview,
                      style: Theme.of(context).textTheme.bodyMedium,
                    )
                  : ReportTextFormat.selectableReport(context, preview),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeveloperCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.person_outline, color: AppColors.forest),
                const SizedBox(width: 8),
                Text(
                  'Geliştirici',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text('Batuhan Yılmaz'),
            const SizedBox(height: 4),
            Text(
              'Akıllı tarım uygulaması — yerel tahmin ve bulut analiz destekli toprak analizi.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.earth,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
