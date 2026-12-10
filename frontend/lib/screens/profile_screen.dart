import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/profile.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _maxBio = 280;
  final _form = GlobalKey<FormState>();
  final _bio = TextEditingController();
  final _github = TextEditingController();
  final _linkedin = TextEditingController();
  bool _open = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _bio.dispose();
    _github.dispose();
    _linkedin.dispose();
    super.dispose();
  }

  // Token kedaluwarsa: keluar dari akun dan kembali ke layar awal
  Future<void> _handleUnauthorized() async {
    final auth = context.read<AuthProvider>();
    final nav = Navigator.of(context);
    await auth.logout();
    nav.popUntil((r) => r.isFirst);
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    try {
      final data = await auth.api.request('GET', '/profile', token: auth.token);
      final p = Profile.fromJson(Map<String, dynamic>.from(data));
      _bio.text = p.bio ?? '';
      _github.text = p.githubUrl ?? '';
      _linkedin.text = p.linkedinUrl ?? '';
      _open = p.openToInternship;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _handleUnauthorized();
        return;
      }
      _error = e.message;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await auth.api.request('PUT', '/profile', token: auth.token, body: {
        'bio': _bio.text.trim(),
        'github_url': _github.text.trim(),
        'linkedin_url': _linkedin.text.trim(),
        'open_to_internship': _open,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil tersimpan')));
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        if (mounted) await _handleUnauthorized();
        return;
      }
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _urlValidator(String? v, String domain, String contoh) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    if (!t.toLowerCase().contains(domain)) return 'Isi dengan alamat profil, contoh: $contoh';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil publik')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(Icons.info_outline, size: 18, color: theme.colorScheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Informasi ini tampil di halaman portofolio publik Anda. Kosongkan kolom yang tidak ingin ditampilkan.',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ]),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _bio,
                        maxLength: _maxBio,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Bio singkat',
                          hintText: 'Contoh: Mahasiswa Sistem Informasi, sedang mendalami Flutter dan Node.js',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _github,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'GitHub',
                          hintText: 'github.com/nama-anda',
                          prefixIcon: Icon(Icons.code),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => _urlValidator(v, 'github.com', 'github.com/nama-anda'),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _linkedin,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'LinkedIn',
                          hintText: 'linkedin.com/in/nama-anda',
                          prefixIcon: Icon(Icons.business_center_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => _urlValidator(v, 'linkedin.com', 'linkedin.com/in/nama-anda'),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _open,
                        onChanged: (v) => setState(() => _open = v),
                        title: const Text('Terbuka untuk magang'),
                        subtitle: const Text('Lencana ini tampil di halaman portofolio publik'),
                        secondary: const Icon(Icons.work_outline),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 8),
                        Row(children: [
                          Icon(Icons.error_outline, size: 18, color: theme.colorScheme.error),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_error!, style: TextStyle(color: theme.colorScheme.error))),
                        ]),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.save_outlined),
                        label: const Text('Simpan'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}