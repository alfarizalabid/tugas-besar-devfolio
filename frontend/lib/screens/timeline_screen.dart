import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';
import '../format.dart';
import '../models/log_entry.dart';
import '../providers/auth_provider.dart';
import '../providers/logs_provider.dart';
import '../services/api_service.dart';
import '../widgets/achievements_card.dart';
import '../widgets/brand_mark.dart';
import '../widgets/evidence_link.dart';
import '../widgets/qr_dialog.dart';
import '../widgets/theme_toggle.dart';
import '../widgets/timeline_widgets.dart';
import 'log_form_screen.dart';
import 'profile_screen.dart';

class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});
  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
        context.read<LogsProvider>().loadMore();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LogsProvider>().refresh(reset: true);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  void _openForm([LogEntry? log]) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => LogFormScreen(log: log)));

  Future<void> _delete(LogEntry log) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('Hapus log?'),
        content: Text('"${log.title}" akan dihapus permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<LogsProvider>().delete(log.id);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _togglePublic(LogEntry log, bool value) async {
    try {
      await context.read<LogsProvider>().setPublic(log, value);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  void _copyLink() {
    final slug = context.read<AuthProvider>().user!['public_identifier'] as String;
    final link = publicLink(slug);
    Clipboard.setData(ClipboardData(text: link));
    _snack('Link disalin: $link');
  }

  void _showQr() {
    final auth = context.read<AuthProvider>();
    final slug = auth.user!['public_identifier'] as String;
    showPortfolioQr(context, publicLink(slug), name: auth.user!['display_name'] as String?);
  }

  void _openProfile() => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const ProfileScreen()));

  Future<void> _openPortfolio() async {
    if (!kIsWeb) {
      _snack('Fitur ini tersedia di versi web.');
      return;
    }
    final slug = context.read<AuthProvider>().user!['public_identifier'] as String;
    final ok = await launchUrl(
      Uri.parse(publicLink(slug)),
      webOnlyWindowName: '_self', // buka di tab yang sama
    );
    if (!ok && mounted) _snack('Tidak dapat membuka portofolio.');
  }

  @override
  Widget build(BuildContext context) {
    final logs = context.watch<LogsProvider>();
    final name = context.watch<AuthProvider>().user?['display_name'] ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const BrandMark(size: 30),
          const SizedBox(width: 10),
          Flexible(child: Text('Timeline $name', overflow: TextOverflow.ellipsis)),
        ]),
        actions: [
          const ThemeToggleButton(),
          IconButton(
            tooltip: 'Lihat portofolio saya',
            icon: const Icon(Icons.open_in_new),
            onPressed: _openPortfolio,
          ),
          PopupMenuButton<String>(
            tooltip: 'Profil dan bagikan',
            icon: const Icon(Icons.more_vert),
            onSelected: (v) {
              switch (v) {
                case 'profile':
                  _openProfile();
                  break;
                case 'link':
                  _copyLink();
                  break;
                case 'qr':
                  _showQr();
                  break;
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'profile',
                child: ListTile(leading: Icon(Icons.person_outline), title: Text('Profil publik'), contentPadding: EdgeInsets.zero),
              ),
              PopupMenuItem(
                value: 'link',
                child: ListTile(leading: Icon(Icons.link), title: Text('Salin link portofolio'), contentPadding: EdgeInsets.zero),
              ),
              PopupMenuItem(
                value: 'qr',
                child: ListTile(leading: Icon(Icons.qr_code_2), title: Text('Kode QR portofolio'), contentPadding: EdgeInsets.zero),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Log baru'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: _body(logs),
        ),
      ),
    );
  }

  Widget _body(LogsProvider logs) {
    final theme = Theme.of(context);
    if (logs.loading) return const Center(child: CircularProgressIndicator());
    if (logs.error != null && logs.items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.cloud_off_outlined, size: 48, color: theme.colorScheme.outline),
          const SizedBox(height: 12),
          Text(logs.error!),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => logs.refresh(),
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ]),
      );
    }
    return Column(children: [
      if (logs.allTags.isNotEmpty)
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              for (final t in logs.allTags)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text('#$t'),
                    selected: logs.selectedTags.any((s) => s.toLowerCase() == t.toLowerCase()),
                    onSelected: (_) => logs.toggleTag(t),
                  ),
                ),
              if (logs.selectedTags.isNotEmpty)
                TextButton.icon(
                  onPressed: logs.clearFilter,
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: const Text('Hapus filter'),
                ),
            ],
          ),
        ),
      Expanded(
        child: RefreshIndicator(
          onRefresh: () => logs.refresh(),
          child: logs.items.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 100),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(children: [
                          CircleAvatar(
                            radius: 36,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Icon(
                              logs.selectedTags.isEmpty ? Icons.edit_note : Icons.filter_alt_off_outlined,
                              size: 36,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            logs.selectedTags.isEmpty
                                ? 'Belum ada log. Tekan "Log baru" untuk mencatat progres belajar pertama Anda.'
                                : 'Tidak ada log dengan tag ini.',
                            textAlign: TextAlign.center,
                          ),
                        ]),
                      ),
                    ),
                  ],
                )
              : ListView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  children: [
                    if (logs.achievements != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: AchievementsCard(data: logs.achievements!, owner: true),
                      ),
                    ...buildTimeline(
                      logs: logs.items,
                      continues: logs.hasMore,
                      cardBuilder: (log) => _LogCard(
                        key: ValueKey(log.id),
                        log: log,
                        onEdit: () => _openForm(log),
                        onDelete: () => _delete(log),
                        onTogglePublic: (v) => _togglePublic(log, v),
                      ),
                    ),
                    if (logs.hasMore)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                  ],
                ),
        ),
      ),
    ]);
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Meta({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
      const SizedBox(width: 4),
      Text(text, style: theme.textTheme.bodySmall),
    ]);
  }
}

class _LogCard extends StatelessWidget {
  final LogEntry log;
  final VoidCallback onEdit, onDelete;
  final ValueChanged<bool> onTogglePublic;
  const _LogCard({
    super.key,
    required this.log,
    required this.onEdit,
    required this.onDelete,
    required this.onTogglePublic,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = log.isPublic ? theme.colorScheme.primary : theme.colorScheme.outline;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(log.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ),
              PopupMenuButton<String>(
                onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Ubah'), contentPadding: EdgeInsets.zero),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Hapus'), contentPadding: EdgeInsets.zero),
                  ),
                ],
              ),
            ]),
            Wrap(spacing: 14, runSpacing: 4, children: [
              _Meta(icon: Icons.calendar_today_outlined, text: formatDate(log.logDate)),
              _Meta(icon: Icons.schedule, text: formatDuration(log.durationMinutes)),
            ]),
            if (log.reflection != null && log.reflection!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(log.reflection!, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
            if (log.tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 0, children: [
                for (final t in log.tags)
                  Chip(label: Text('#$t'), visualDensity: VisualDensity.compact),
              ]),
            ],
            if (log.evidenceUrl != null) ...[
              const SizedBox(height: 8),
              EvidenceLink(url: log.evidenceUrl!),
            ],
            Row(children: [
              Switch(value: log.isPublic, onChanged: onTogglePublic),
              Icon(log.isPublic ? Icons.public : Icons.lock_outline, size: 16, color: statusColor),
              const SizedBox(width: 4),
              Text(log.isPublic ? 'Publik' : 'Privat', style: TextStyle(color: statusColor)),
            ]),
          ]),
        ),
      ),
    );
  }
}