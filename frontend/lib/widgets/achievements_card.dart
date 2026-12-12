import 'package:flutter/material.dart';
import '../models/achievements.dart';

IconData _iconFor(String id) {
  switch (id) {
    case 'streak_7':
      return Icons.local_fire_department;
    case 'logs_10':
      return Icons.edit_note;
    case 'hours_50':
      return Icons.schedule;
    default:
      return Icons.emoji_events;
  }
}

// Kartu streak dan lencana.
// owner = true : untuk pemilik. Menampilkan streak saat ini dan lencana yang belum diraih beserta kemajuannya.
// owner = false: untuk pengunjung. Hanya streak terpanjang dan lencana yang sudah diraih.
class AchievementsCard extends StatelessWidget {
  final Achievements data;
  final bool owner;
  const AchievementsCard({super.key, required this.data, required this.owner});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final badges = owner ? data.badges : data.badges.where((b) => b.earned).toList();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.emoji_events_outlined, size: 20, color: scheme.primary),
            const SizedBox(width: 8),
            Text('Pencapaian', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            if (owner) ...[
              Expanded(
                child: _StreakTile(
                  label: 'Streak saat ini',
                  value: '${data.currentStreak} hari',
                  highlight: data.currentStreak > 0,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: _StreakTile(label: 'Streak terpanjang', value: '${data.longestStreak} hari', highlight: false),
            ),
          ]),
          if (badges.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final b in badges) _BadgeChip(badge: b),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _StreakTile extends StatelessWidget {
  final String label, value;
  final bool highlight;
  const _StreakTile({required this.label, required this.value, required this.highlight});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight ? scheme.tertiaryContainer : scheme.surfaceContainerHighest.withAlpha(110),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(children: [
        Icon(
          Icons.local_fire_department,
          size: 22,
          color: highlight ? scheme.onTertiaryContainer : scheme.outline,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: theme.textTheme.bodySmall, overflow: TextOverflow.ellipsis),
            Text(value, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          ]),
        ),
      ]),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final BadgeInfo badge;
  const _BadgeChip({required this.badge});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (badge.earned) {
      return Tooltip(
        message: badge.description,
        child: Chip(
          avatar: Icon(_iconFor(badge.id), size: 18, color: scheme.onTertiaryContainer),
          label: Text(badge.title),
          labelStyle: TextStyle(color: scheme.onTertiaryContainer),
          backgroundColor: scheme.tertiaryContainer,
          side: BorderSide.none,
        ),
      );
    }
    // Belum diraih: tampil pudar dengan kemajuan
    return Tooltip(
      message: badge.description,
      child: Chip(
        avatar: Icon(Icons.lock_outline, size: 16, color: scheme.outline),
        label: Text('${badge.title} · ${badge.progressLabel}'),
        labelStyle: TextStyle(color: scheme.outline),
        backgroundColor: Colors.transparent,
        side: BorderSide(color: scheme.outlineVariant),
      ),
    );
  }
}