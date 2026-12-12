class BadgeInfo {
  final String id;
  final String title;
  final String description;
  final bool earned;
  final String progressLabel; // contoh: "3/7 hari"

  const BadgeInfo({
    required this.id,
    required this.title,
    required this.description,
    required this.earned,
    required this.progressLabel,
  });

  factory BadgeInfo.fromJson(Map<String, dynamic> j) => BadgeInfo(
        id: j['id'] as String,
        title: j['title'] as String,
        description: (j['description'] as String?) ?? '',
        earned: (j['earned'] as bool?) ?? false,
        progressLabel: (j['progress_label'] as String?) ?? '',
      );
}

class Achievements {
  final int currentStreak;
  final int longestStreak;
  final List<BadgeInfo> badges;

  const Achievements({
    required this.currentStreak,
    required this.longestStreak,
    required this.badges,
  });

  factory Achievements.fromJson(Map<String, dynamic> j) => Achievements(
        currentStreak: (j['current_streak'] as int?) ?? 0,
        longestStreak: (j['longest_streak'] as int?) ?? 0,
        badges: ((j['badges'] as List?) ?? const [])
            .map((e) => BadgeInfo.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );

  // Halaman publik hanya menampilkan kartu ini jika ada sesuatu yang layak dilihat
  bool get hasPublicContent => longestStreak >= 2 || badges.any((b) => b.earned);
}