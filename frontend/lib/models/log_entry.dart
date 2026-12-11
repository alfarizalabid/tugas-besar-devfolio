class LogEntry {
  final int id;
  final String title;
  final String? reflection;
  final String? evidenceUrl; // tautan bukti: repositori, demo, atau artikel
  final int durationMinutes;
  final String logDate; // "2026-11-29"
  final bool isPublic;
  final List<String> tags;

  LogEntry({
    required this.id,
    required this.title,
    required this.reflection,
    required this.evidenceUrl,
    required this.durationMinutes,
    required this.logDate,
    required this.isPublic,
    required this.tags,
  });

  factory LogEntry.fromJson(Map<String, dynamic> j) => LogEntry(
        id: j['id'] as int,
        title: j['title'] as String,
        reflection: j['reflection'] as String?,
        evidenceUrl: j['evidence_url'] as String?,
        durationMinutes: j['duration_minutes'] as int,
        logDate: j['log_date'] as String,
        isPublic: (j['is_public'] as bool?) ?? false,
        tags: List<String>.from(j['tags'] ?? const []),
      );
}