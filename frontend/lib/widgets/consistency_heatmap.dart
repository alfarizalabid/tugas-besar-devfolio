import 'package:flutter/material.dart';
import '../format.dart';

const _bulanSingkat = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const _labelHari = {0: 'Sen', 2: 'Rab', 4: 'Jum'}; // baris 0 = Senin

DateTime _parseUtc(String iso) {
  final p = iso.split('-');
  return DateTime.utc(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

// Tingkat warna dari menit belajar per hari
int _level(int minutes) {
  if (minutes <= 0) return 0;
  if (minutes < 30) return 1;
  if (minutes < 60) return 2;
  if (minutes < 120) return 3;
  return 4;
}

class ConsistencyHeatmap extends StatelessWidget {
  final String from; // Senin pertama, "2026-07-20"
  final String to; // hari ini, "2026-11-29"
  final Map<String, int> minutesByDate;
  final Map<String, int> logsByDate;

  const ConsistencyHeatmap({
    super.key,
    required this.from,
    required this.to,
    required this.minutesByDate,
    required this.logsByDate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final start = _parseUtc(from);
    final end = _parseUtc(to);
    final totalDays = end.difference(start).inDays + 1;
    final weeks = (totalDays + 6) ~/ 7;

    const gap = 3.0;
    const labelW = 30.0;

    Color colorFor(int level) {
      switch (level) {
        case 1:
          return scheme.primary.withAlpha(80);
        case 2:
          return scheme.primary.withAlpha(140);
        case 3:
          return scheme.primary.withAlpha(200);
        case 4:
          return scheme.primary;
        default:
          return scheme.outlineVariant.withAlpha(110);
      }
    }

    // Kolom tempat bulan berganti (untuk label bulan di atas grid)
    final monthChanges = <int>[];
    for (var i = 0; i < weeks; i++) {
      final m = start.add(Duration(days: i * 7)).month;
      final prev = i == 0 ? null : start.add(Duration(days: (i - 1) * 7)).month;
      if (m != prev) monthChanges.add(i);
    }
    // Label bulan pertama dibuang jika terlalu dekat dengan label berikutnya
    if (monthChanges.length > 1 && monthChanges[1] - monthChanges[0] < 3) {
      monthChanges.removeAt(0);
    }

    String tooltipFor(DateTime day) {
      final iso = toIso(day);
      final minutes = minutesByDate[iso] ?? 0;
      if (minutes == 0) return '${formatDate(iso)}: tidak ada log publik';
      final n = logsByDate[iso] ?? 0;
      return '${formatDate(iso)}: ${formatDuration(minutes)} ($n log)';
    }

    return LayoutBuilder(builder: (context, constraints) {
      final available = constraints.maxWidth - labelW - gap * (weeks - 1);
      final cell = (available / weeks).clamp(8.0, 18.0);
      final gridWidth = labelW + weeks * cell + (weeks - 1) * gap;

      final grid = SizedBox(
        width: gridWidth,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // label bulan
          SizedBox(
            height: 16,
            child: Stack(clipBehavior: Clip.none, children: [
              for (final i in monthChanges)
                Positioned(
                  left: labelW + i * (cell + gap),
                  top: 0,
                  child: Text(
                    _bulanSingkat[start.add(Duration(days: i * 7)).month - 1],
                    softWrap: false,
                    style: theme.textTheme.labelSmall,
                  ),
                ),
            ]),
          ),
          // label hari + kolom minggu
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: labelW,
              child: Column(children: [
                for (var r = 0; r < 7; r++)
                  SizedBox(
                    height: cell + gap,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(_labelHari[r] ?? '', style: theme.textTheme.labelSmall),
                    ),
                  ),
              ]),
            ),
            for (var w = 0; w < weeks; w++)
              Padding(
                padding: EdgeInsets.only(right: w == weeks - 1 ? 0 : gap),
                child: Column(children: [
                  for (var r = 0; r < 7; r++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: gap),
                      child: () {
                        final day = start.add(Duration(days: w * 7 + r));
                        if (day.isAfter(end)) return SizedBox(width: cell, height: cell);
                        final level = _level(minutesByDate[toIso(day)] ?? 0);
                        return Tooltip(
                          message: tooltipFor(day),
                          child: Container(
                            width: cell,
                            height: cell,
                            decoration: BoxDecoration(
                              color: colorFor(level),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        );
                      }(),
                    ),
                ]),
              ),
          ]),
        ]),
      );

      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // jika layar sangat sempit, grid bisa digeser ke samping
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: grid),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Text('Sedikit', style: theme.textTheme.labelSmall),
          const SizedBox(width: 6),
          for (var l = 0; l <= 4; l++)
            Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(color: colorFor(l), borderRadius: BorderRadius.circular(2)),
            ),
          const SizedBox(width: 3),
          Text('Banyak', style: theme.textTheme.labelSmall),
        ]),
      ]);
    });
  }
}