import 'package:flutter/material.dart';
import '../format.dart';
import '../models/log_entry.dart';

const double _railWidth = 28;

class _Item {
  final String? monthTitle; // diisi jika ini judul bulan
  final LogEntry? log; // diisi jika ini sebuah log
  _Item.month(this.monthTitle) : log = null;
  _Item.log(this.log) : monthTitle = null;
  bool get isMonth => monthTitle != null;
}

// Satu baris timeline: garis vertikal di kiri, titik, lalu isi di kanan.
// Tidak memakai IntrinsicHeight supaya aman dipakai bersama LayoutBuilder.
class _TimelineRow extends StatelessWidget {
  final Widget child;
  final bool lineAbove, lineBelow, isMonth;
  const _TimelineRow({
    required this.child,
    required this.lineAbove,
    required this.lineBelow,
    required this.isMonth,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dotSize = isMonth ? 16.0 : 12.0;
    final dotTop = isMonth ? 20.0 : 34.0; // disejajarkan dengan baris pertama teks
    final dotCenter = dotTop + dotSize / 2;
    final lineTop = lineAbove ? 0.0 : dotCenter;

    return Stack(children: [
      // garis vertikal
      Positioned(
        left: _railWidth / 2 - 1,
        width: 2,
        top: lineTop,
        bottom: lineBelow ? 0 : null,
        height: lineBelow ? null : (dotCenter - lineTop),
        child: ColoredBox(color: scheme.outlineVariant),
      ),
      // titik
      Positioned(
        left: (_railWidth - dotSize) / 2,
        top: dotTop,
        child: Container(
          width: dotSize,
          height: dotSize,
          decoration: BoxDecoration(
            color: scheme.primary,
            shape: BoxShape.circle,
            border: Border.all(color: scheme.surface, width: isMonth ? 3 : 2),
          ),
        ),
      ),
      Padding(padding: const EdgeInsets.only(left: _railWidth + 8), child: child),
    ]);
  }
}

class _MonthHeader extends StatelessWidget {
  final String title;
  const _MonthHeader(this.title);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

// Mengubah daftar log (urut terbaru dulu) menjadi baris timeline dengan judul per bulan.
// [continues] true jika masih ada halaman berikutnya, supaya garis tidak berhenti di tengah.
List<Widget> buildTimeline({
  required List<LogEntry> logs,
  required Widget Function(LogEntry log) cardBuilder,
  bool continues = false,
}) {
  final items = <_Item>[];
  String? previousMonth;
  for (final l in logs) {
    final month = l.logDate.length >= 7 ? l.logDate.substring(0, 7) : l.logDate;
    if (month != previousMonth) {
      items.add(_Item.month(monthLabel(l.logDate)));
      previousMonth = month;
    }
    items.add(_Item.log(l));
  }

  return [
    for (var i = 0; i < items.length; i++)
      _TimelineRow(
        isMonth: items[i].isMonth,
        lineAbove: i > 0,
        lineBelow: i < items.length - 1 || continues,
        child: items[i].isMonth ? _MonthHeader(items[i].monthTitle!) : cardBuilder(items[i].log!),
      ),
  ];
}