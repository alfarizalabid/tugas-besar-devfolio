import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../format.dart';
import '../models/log_entry.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/brand_mark.dart';
import '../widgets/consistency_heatmap.dart';
import '../widgets/qr_dialog.dart';
import '../widgets/timeline_widgets.dart';

class PublicPortfolioScreen extends StatefulWidget {
  final String slug;
  const PublicPortfolioScreen({super.key, required this.slug});
  @override
  State<PublicPortfolioScreen> createState() => _PublicPortfolioScreenState();
}

class _PublicPortfolioScreenState extends State<PublicPortfolioScreen> {
  static const _pageSize = 10;
  static const _heatmapWeeks = 20;
  final _api = ApiService();

  bool _loading = true;
  bool _loadingMore = false;
  bool _notFound = false;
  String? _error;

  String _name = '';
  int _totalLogs = 0;
  int _totalMinutes = 0;
  int _activeDays = 0;
  String? _firstDate; // "2026-11-03", null jika belum ada log publik
  String? _lastDate;
  List<Map<String, String>> _availableTags = [];
  final List<String> _selected =
      []; // nama tag huruf kecil (dipakai untuk query)
  List<LogEntry> _items = [];
  int _total = 0;

  // Heatmap konsistensi (null = belum termuat atau gagal, bagian disembunyikan)
  String? _heatFrom;
  String? _heatTo;
  Map<String, int> _heatMinutes = {};
  Map<String, int> _heatLogs = {};

  bool get _hasMore => _items.length < _total;

  // Panjang periode dalam hari (tanggal awal sampai akhir, inklusif)
  int get _periodDays {
    if (_firstDate == null || _lastDate == null) return 0;
    final a = DateTime.parse(_firstDate!);
    final b = DateTime.parse(_lastDate!);
    return b.difference(a).inDays + 1;
  }

  String get _periodText {
    if (_firstDate == null || _lastDate == null) return '';
    if (_firstDate == _lastDate) return formatDate(_firstDate!);
    return '${formatDate(_firstDate!)} - ${formatDate(_lastDate!)}';
  }

  @override
  void initState() {
    super.initState();
    _load();
    _loadHeatmap();
  }

  // Kembali ke halaman utama aplikasi (di tab yang sama)
  Future<void> _goHome() async {
    if (!kIsWeb) return;
    await launchUrl(
      Uri.parse('${Uri.base.origin}/'),
      webOnlyWindowName: '_self',
    );
  }

  Future<void> _loadHeatmap() async {
    try {
      final data = await _api.request(
        'GET',
        '/public/${Uri.encodeComponent(widget.slug)}/heatmap?weeks=$_heatmapWeeks',
      );
      if (!mounted) return;
      final minutes = <String, int>{};
      final logs = <String, int>{};
      for (final d in data['days'] as List) {
        minutes[d['date'] as String] = d['minutes'] as int;
        logs[d['date'] as String] = d['logs'] as int;
      }
      setState(() {
        _heatFrom = data['from'] as String;
        _heatTo = data['to'] as String;
        _heatMinutes = minutes;
        _heatLogs = logs;
      });
    } on ApiException {
      // heatmap hanya pelengkap; jika gagal, bagian ini tidak ditampilkan
    }
  }

  Future<void> _load({bool more = false}) async {
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = _name.isEmpty; // spinner penuh hanya saat pemuatan pertama
      }
      _error = null;
    });
    try {
      final tag = _selected.isEmpty
          ? ''
          : '&tag=${Uri.encodeQueryComponent(_selected.join(','))}';
      final offset = more ? _items.length : 0;
      final data = await _api.request(
        'GET',
        '/public/${Uri.encodeComponent(widget.slug)}?limit=$_pageSize&offset=$offset$tag',
      );
      if (!mounted) return;
      final list = (data['data'] as List)
          .map((e) => LogEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final summary = data['summary'] as Map;
      setState(() {
        _name = data['user']['display_name'] as String;
        _totalLogs = summary['total_logs'] as int;
        _totalMinutes = summary['total_minutes'] as int;
        _activeDays = (summary['active_days'] as int?) ?? 0;
        _firstDate = summary['first_date'] as String?;
        _lastDate = summary['last_date'] as String?;
        _availableTags = (data['available_tags'] as List)
            .map(
              (e) => {
                'name': e['name'] as String,
                'display': e['display_name'] as String,
              },
            )
            .toList();
        _total = data['total'] as int;
        _items = more ? [..._items, ...list] : list;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.statusCode == 404) {
          _notFound = true;
        } else {
          _error = e.message;
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  void _toggle(String name) {
    setState(() {
      if (_selected.contains(name)) {
        _selected.remove(name);
      } else {
        _selected.add(name);
      }
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    // Pemilik yang sedang login kembali ke timeline; pengunjung lain ke beranda
    final loggedIn = context.watch<AuthProvider>().isLoggedIn;

    return Title(
      title: _name.isEmpty ? 'DevFolio' : '$_name - DevFolio',
      color: const Color(0xFF2563EB),
      child: Scaffold(
        appBar: AppBar(
          leadingWidth: loggedIn ? 128 : 116,
          leading: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: TextButton.icon(
              onPressed: _goHome,
              icon: Icon(
                loggedIn ? Icons.arrow_back : Icons.home_outlined,
                size: 18,
              ),
              label: Text(loggedIn ? 'Timeline' : 'Beranda'),
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'Kode QR portofolio',
              icon: const Icon(Icons.qr_code_2),
              onPressed: () => showPortfolioQr(
                context,
                publicLink(widget.slug),
                name: _name,
              ),
            ),
            const SizedBox(width: 4),
          ],
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandMark(size: 26),
              SizedBox(width: 8),
              Text('DevFolio'),
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: _content(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_notFound) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 48),
            const SizedBox(height: 12),
            Text(
              'Portofolio tidak ditemukan',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            const Text('Periksa kembali alamat link.'),
          ],
        ),
      );
    }

    if (_error != null && _name.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48),
            const SizedBox(height: 12),
            Text(_error!),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Icon(
              Icons.school_outlined,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 6),
            Text(
              'Portofolio Belajar',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _name,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.schedule,
                  label: 'Total Jam',
                  value: formatDuration(_totalMinutes),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  icon: Icons.article_outlined,
                  label: 'Log Publik',
                  value: '$_totalLogs',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  icon: Icons.event_available,
                  label: 'Hari Aktif',
                  value: '$_activeDays hari',
                  caption: _periodDays > 0
                      ? 'dari $_periodDays hari periode'
                      : null,
                ),
              ),
            ],
          ),
        ),
        if (_firstDate != null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.date_range,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Periode: $_periodText',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ],
        if (_heatFrom != null && _heatTo != null && _totalLogs > 0) ...[
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.insights,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Konsistensi Belajar',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$_heatmapWeeks minggu terakhir. Makin gelap, makin lama belajar hari itu.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  ConsistencyHeatmap(
                    from: _heatFrom!,
                    to: _heatTo!,
                    minutesByDate: _heatMinutes,
                    logsByDate: _heatLogs,
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_availableTags.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final t in _availableTags)
                FilterChip(
                  label: Text('#${t['display']}'),
                  selected: _selected.contains(t['name']),
                  onSelected: (_) => _toggle(t['name']!),
                ),
              if (_selected.isNotEmpty)
                TextButton.icon(
                  onPressed: () {
                    setState(() => _selected.clear());
                    _load();
                  },
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: const Text('Hapus filter'),
                ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        if (_items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Column(
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 48,
                  color: theme.colorScheme.outline,
                ),
                const SizedBox(height: 12),
                Text(
                  _selected.isEmpty
                      ? 'Belum ada log publik.'
                      : 'Tidak ada log dengan tag ini.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ...buildTimeline(
            logs: _items,
            continues: _hasMore,
            cardBuilder: (log) =>
                _PublicLogCard(key: ValueKey(log.id), log: log),
          ),
        if (_hasMore)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Center(
              child: _loadingMore
                  ? const CircularProgressIndicator()
                  : OutlinedButton.icon(
                      onPressed: () => _load(more: true),
                      icon: const Icon(Icons.expand_more),
                      label: const Text('Muat lebih banyak'),
                    ),
            ),
          ),
        const SizedBox(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.code_rounded,
              size: 16,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(width: 6),
            Text('Dibuat dengan DevFolio', style: theme.textTheme.bodySmall),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final String? caption;
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: theme.colorScheme.primary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (caption != null) ...[
              const SizedBox(height: 2),
              Text(caption!, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Meta({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(text, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _PublicLogCard extends StatefulWidget {
  final LogEntry log;
  const _PublicLogCard({super.key, required this.log});

  @override
  State<_PublicLogCard> createState() => _PublicLogCardState();
}

class _PublicLogCardState extends State<_PublicLogCard> {
  static const _collapsedLines = 2;
  bool _expanded = false;

  // Refleksi: dipotong 2 baris; tombol hanya muncul jika teksnya memang lebih panjang
  Widget _reflection(BuildContext context, String text) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium;

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: _collapsedLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  text,
                  style: style,
                  maxLines: _expanded ? null : _collapsedLines,
                  overflow: _expanded
                      ? TextOverflow.visible
                      : TextOverflow.ellipsis,
                ),
              ),
            ),
            if (overflows)
              TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                ),
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(
                  _expanded ? 'Tampilkan lebih sedikit' : 'Baca selengkapnya',
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final log = widget.log;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              log.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                _Meta(
                  icon: Icons.calendar_today_outlined,
                  text: formatDate(log.logDate),
                ),
                _Meta(
                  icon: Icons.schedule,
                  text: formatDuration(log.durationMinutes),
                ),
              ],
            ),
            if (log.reflection != null && log.reflection!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _reflection(context, log.reflection!),
            ],
            if (log.tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final t in log.tags)
                    Chip(
                      label: Text('#$t'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
