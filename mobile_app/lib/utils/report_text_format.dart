import 'package:flutter/material.dart';

/// Analiz raporlarındaki `**kalın**` ve sade `*` ile bozulan görünümü düzeltir.
class ReportTextFormat {
  ReportTextFormat._();

  static final RegExp _bold = RegExp(r'\*\*(.+?)\*\*', dotAll: true);

  static Widget selectableReport(BuildContext context, String raw) {
    final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
    return SelectableText.rich(
      TextSpan(
        style: base,
        children: buildSpans(raw, base),
      ),
    );
  }

  static List<InlineSpan> buildSpans(String raw, TextStyle base) {
    return _toSpans(raw, base);
  }

  static List<InlineSpan> _toSpans(String raw, TextStyle base) {
    if (raw.isEmpty) return [const TextSpan(text: '')];

    var s = raw.replaceAllMapped(
      RegExp(r'^\*\s', multiLine: true),
      (_) => '• ',
    );
    final boldStyle = base.merge(const TextStyle(fontWeight: FontWeight.w600));
    final out = <InlineSpan>[];
    var start = 0;
    for (final m in _bold.allMatches(s)) {
      if (m.start > start) {
        out.add(TextSpan(
          text: _stripOrphanAsterisks(s.substring(start, m.start)),
          style: base,
        ));
      }
      out.add(TextSpan(
        text: _stripOrphanAsterisks(m.group(1) ?? ''),
        style: boldStyle,
      ));
      start = m.end;
    }
    if (start < s.length) {
      out.add(TextSpan(
        text: _stripOrphanAsterisks(s.substring(start)),
        style: base,
      ));
    }
    return out.isEmpty
        ? [TextSpan(text: _stripOrphanAsterisks(s), style: base)]
        : out;
  }

  static String _stripOrphanAsterisks(String t) {
    return t.replaceAll('*', '');
  }
}
