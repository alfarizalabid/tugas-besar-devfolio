import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../format.dart';
import '../models/log_entry.dart';
import '../providers/logs_provider.dart';
import '../services/api_service.dart';

class LogFormScreen extends StatefulWidget {
  final LogEntry? log;
  const LogFormScreen({super.key, this.log});
  @override
  State<LogFormScreen> createState() => _LogFormScreenState();
}

class _LogFormScreenState extends State<LogFormScreen> {
  static const _maxTags = 5;
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title, _reflection, _evidence, _hours, _minutes;
  final _tagCtrl = TextEditingController();
  late DateTime _date;
  late List<String> _tags;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final l = widget.log;
    _title = TextEditingController(text: l?.title ?? '');
    _reflection = TextEditingController(text: l?.reflection ?? '');
    _evidence = TextEditingController(text: l?.evidenceUrl ?? '');
    _hours = TextEditingController(text: l == null ? '0' : '${l.durationMinutes ~/ 60}');
    _minutes = TextEditingController(text: l == null ? '30' : '${l.durationMinutes % 60}');
    final now = DateTime.now();
    _date = l == null ? DateTime(now.year, now.month, now.day) : DateTime.parse(l.logDate);
    _tags = List<String>.of(l?.tags ?? []);
  }

  @override
  void dispose() {
    _title.dispose();
    _reflection.dispose();
    _evidence.dispose();
    _hours.dispose();
    _minutes.dispose();
    _tagCtrl.dispose();
    super.dispose();
  }

  void _addTag(String raw) {
    final t = raw.trim().replaceFirst(RegExp(r'^#+'), '').trim();
    if (t.isEmpty) return;
    if (t.length > 50) {
      setState(() => _error = 'Tag maksimal 50 karakter');
      return;
    }
    if (_tags.any((x) => x.toLowerCase() == t.toLowerCase())) {
      _tagCtrl.clear();
      return;
    }
    if (_tags.length >= _maxTags) {
      setState(() => _error = 'Maksimal $_maxTags tag per log');
      return;
    }
    setState(() {
      _tags.add(t);
      _error = null;
    });
    _tagCtrl.clear();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final last = DateTime(now.year, now.month, now.day);
    final first = last.subtract(const Duration(days: 30));
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _date.isBefore(first) ? _date : first,
      lastDate: last,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_tagCtrl.text.trim().isNotEmpty) _addTag(_tagCtrl.text);
    final minutes = int.parse(_hours.text.trim()) * 60 + int.parse(_minutes.text.trim());
    if (minutes < 1 || minutes > 1440) {
      setState(() => _error = 'Durasi harus antara 1 menit dan 24 jam');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<LogsProvider>().save({
        'title': _title.text.trim(),
        'reflection': _reflection.text.trim(),
        'evidence_url': _evidence.text.trim(),
        'duration_minutes': minutes,
        'log_date': toIso(_date),
        'tags': _tags,
      }, id: widget.log?.id);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _numValidator(String? v, int max, String label) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null || n < 0 || n > max) return '$label 0-$max';
    return null;
  }

  String? _evidenceValidator(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    if (t.contains(' ') || !t.contains('.')) return 'Isi dengan alamat tautan yang valid';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = context
        .watch<LogsProvider>()
        .allTags
        .where((t) => !_tags.any((x) => x.toLowerCase() == t.toLowerCase()))
        .take(8)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.log == null ? 'Log baru' : 'Ubah log')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _title,
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Judul log', border: OutlineInputBorder()),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _reflection,
                  maxLength: 2000,
                  maxLines: 5,
                  decoration: const InputDecoration(
                      labelText: 'Refleksi (opsional)', alignLabelWithHint: true, border: OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _evidence,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Tautan bukti (opsional)',
                    hintText: 'github.com/nama/repo, alamat demo, atau artikel',
                    helperText: 'Dosen dan rekruter dapat membukanya jika log ini publik',
                    prefixIcon: Icon(Icons.link),
                    border: OutlineInputBorder(),
                  ),
                  validator: _evidenceValidator,
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                    child: TextFormField(
                      controller: _hours,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Jam', border: OutlineInputBorder()),
                      validator: (v) => _numValidator(v, 24, 'Jam'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _minutes,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Menit', border: OutlineInputBorder()),
                      validator: (v) => _numValidator(v, 59, 'Menit'),
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Tanggal'),
                  subtitle: Text(formatDate(toIso(_date))),
                  onTap: _pickDate,
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _tagCtrl,
                      decoration: InputDecoration(
                        labelText: 'Tag teknologi (maks. $_maxTags)',
                        hintText: 'contoh: Flutter',
                        border: const OutlineInputBorder(),
                      ),
                      onSubmitted: _addTag,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tambah tag',
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => _addTag(_tagCtrl.text),
                  ),
                ]),
                if (_tags.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, children: [
                    for (final t in _tags)
                      Chip(label: Text('#$t'), onDeleted: () => setState(() => _tags.remove(t))),
                  ]),
                ],
                if (suggestions.isNotEmpty && _tags.length < _maxTags) ...[
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, children: [
                    for (final t in suggestions)
                      ActionChip(label: Text('+ #$t'), onPressed: () => _addTag(t)),
                  ]),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}