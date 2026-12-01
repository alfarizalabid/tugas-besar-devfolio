import 'package:flutter/material.dart';
import '../format.dart';
import '../models/log_entry.dart';
import '../services/api_service.dart';

class PublicPortfolioScreen extends StatefulWidget {
  final String slug;
  const PublicPortfolioScreen({super.key, required this.slug});
  @override
  State<PublicPortfolioScreen> createState() => _PublicPortfolioScreenState();
}

class _PublicPortfolioScreenState extends State<PublicPortfolioScreen> {
  static const _pageSize = 10;
  final _api = ApiService();

  bool _loading = true;
  bool _loadingMore = false;
  bool _notFound = false;
  String? _error;

  String _name = '';
  int _totalLogs = 0;
  int _totalMinutes = 0;
  List<Map<String, String>> _availableTags = [];
  final List<String> _selected = []; // nama tag huruf kecil (dipakai untuk query)
  List<LogEntry> _items = [];
  int _total = 0;

  bool get _hasMore => _items.length < _total;

  @override
  void initState() {
    super.initState();
    _load();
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
      final tag = _selected.isEmpty ? '' : '&tag=${Uri.encodeQueryComponent(_selected.join(','))}';
      final offset = more ? _items.length : 0;
      final data = await _api.request('GET',
          '/public/${Uri.encodeComponent(widget.slug)}?limit=$_pageSize&offset=$offset$tag');
      if (!mounted) return;
      final list = (data['data'] as List)
          .map((e) => LogEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      setState(() {
        _name = data['user']['display_name'] as String;
        _totalLogs = data['summary']['total_logs'] as int;
        _totalMinutes = data['summary']['total_minutes'] as int;
        _availableTags = (data['available_tags'] as List)
            .map((e) => {'name': e['name'] as String, 'display': e['display_name'] as String})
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
    return Title(
      title: _name.isEmpty ? 'DevFolio' : '$_name - DevFolio',
      color: const Color(0xFF2563EB),
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 700), child: _content(context)),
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
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.search_off, size: 48),
          const SizedBox(height: 12),
          Text('Portofolio tidak ditemukan', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text('Periksa kembali alamat link.'),
        ]),
      );
    }

    if (_error != null && _name.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_error!),
          const SizedBox(height: 12),
          FilledButton(onPressed: _load, child: const Text('Coba lagi')),
        ]),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Portofolio Belajar',
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(_name, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _StatCard(label: 'Total Jam Belajar', value: formatDuration(_totalMinutes))),
          const SizedBox(width: 12),
          Expanded(child: _StatCard(label: 'Log Publik', value: '$_totalLogs')),
        ]),
        if (_availableTags.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            for (final t in _availableTags)
              FilterChip(
                label: Text('#${t['display']}'),
                selected: _selected.contains(t['name']),
                onSelected: (_) => _toggle(t['name']!),
              ),
            if (_selected.isNotEmpty)
              TextButton(
                onPressed: () {
                  setState(() => _selected.clear());
                  _load();
                },
                child: const Text('Hapus filter'),
              ),
          ]),
        ],
        const SizedBox(height: 8),
        if (_items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Text(
              _selected.isEmpty ? 'Belum ada log publik.' : 'Tidak ada log dengan tag ini.',
              textAlign: TextAlign.center,
            ),
          )
        else
          for (final log in _items) _PublicLogCard(log: log),
        if (_hasMore)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Center(
              child: _loadingMore
                  ? const CircularProgressIndicator()
                  : OutlinedButton(onPressed: () => _load(more: true), child: const Text('Muat lebih banyak')),
            ),
          ),
        const SizedBox(height: 32),
        Center(child: Text('Dibuat dengan DevFolio', style: theme.textTheme.bodySmall)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }
}

class _PublicLogCard extends StatelessWidget {
  final LogEntry log;
  const _PublicLogCard({required this.log});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(log.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text('${formatDate(log.logDate)} · ${formatDuration(log.durationMinutes)}', style: theme.textTheme.bodySmall),
          if (log.reflection != null && log.reflection!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(log.reflection!),
          ],
          if (log.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, children: [
              for (final t in log.tags) Chip(label: Text('#$t'), visualDensity: VisualDensity.compact),
            ]),
          ],
        ]),
      ),
    );
  }
}