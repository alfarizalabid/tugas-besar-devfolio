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
import 'log_form_screen.dart';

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

  Future<void> _openPortfolio() async {
    if (!kIsWeb) {
      _snack('Fitur ini tersedia di versi web.');
      return;
    }
    final slug = context.read<AuthProvider>().user!['public_identifier'] as String;
    final ok = await launchUrl(
      Uri.parse(publicLink(slug)),
      webOnlyWindowName: '_blank', // buka di tab baru
    );
    if (!ok && mounted) _snack('Tidak dapat membuka portofolio.');
  }

  @override
  Widget build(BuildContext context) {
    final logs = context.watch<LogsProvider>();
    final name = context.watch<AuthProvider>().user?['display_name'] ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text('Timeline $name'),
        actions: [
          IconButton(
            tooltip: 'Lihat portofolio saya',
            icon: const Icon(Icons.open_in_new),
            onPressed: _openPortfolio,
          ),
          IconButton(tooltip: 'Salin link portofolio', icon: const Icon(Icons.link), onPressed: _copyLink),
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
    if (logs.loading) return const Center(child: CircularProgressIndicator());
    if (logs.error != null && logs.items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(logs.error!),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => logs.refresh(), child: const Text('Coba lagi')),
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
                TextButton(onPressed: logs.clearFilter, child: const Text('Hapus filter')),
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
                    const SizedBox(height: 120),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          logs.selectedTags.isEmpty
                              ? 'Belum ada log. Tekan "Log baru" untuk mencatat progres belajar pertama Anda.'
                              : 'Tidak ada log dengan tag ini.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: logs.items.length + (logs.hasMore ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i >= logs.items.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    return _LogCard(
                      log: logs.items[i],
                      onEdit: () => _openForm(logs.items[i]),
                      onDelete: () => _delete(logs.items[i]),
                      onTogglePublic: (v) => _togglePublic(logs.items[i], v),
                    );
                  },
                ),
        ),
      ),
    ]);
  }
}

class _LogCard extends StatelessWidget {
  final LogEntry log;
  final VoidCallback onEdit, onDelete;
  final ValueChanged<bool> onTogglePublic;
  const _LogCard({required this.log, required this.onEdit, required this.onDelete, required this.onTogglePublic});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(log.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ),
              PopupMenuButton<String>(
                onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Ubah')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
              ),
            ]),
            Text('${formatDate(log.logDate)} · ${formatDuration(log.durationMinutes)}',
                style: theme.textTheme.bodySmall),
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
            Row(children: [
              Switch(value: log.isPublic, onChanged: onTogglePublic),
              Text(log.isPublic ? 'Publik' : 'Privat'),
            ]),
          ]),
        ),
      ),
    );
  }
}