String formatDuration(int m) {
  final h = m ~/ 60;
  final r = m % 60;
  if (h == 0) return '$r menit';
  if (r == 0) return '$h jam';
  return '$h jam $r menit';
}

const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

const _bulanPenuh = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String formatDate(String iso) {
  final p = iso.split('-');
  if (p.length != 3) return iso;
  return '${int.parse(p[2])} ${_bulan[int.parse(p[1]) - 1]} ${p[0]}';
}

// "2026-11-29" -> "November 2026"
String monthLabel(String iso) {
  final p = iso.split('-');
  if (p.length < 2) return iso;
  return '${_bulanPenuh[int.parse(p[1]) - 1]} ${p[0]}';
}

String toIso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';