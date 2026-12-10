import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';
import '../widgets/brand_mark.dart';
import '../widgets/theme_toggle.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  void _openLogin(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));

  void _openRegister(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen()));

  Future<void> _openDemo() async {
    await launchUrl(
      Uri.parse('${Uri.base.origin}/p/$demoPortfolioSlug'),
      webOnlyWindowName: '_self',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showDemo = kIsWeb && demoPortfolioSlug.isNotEmpty;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          // ---------- bagian atas: hero ----------
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [theme.colorScheme.primaryContainer, theme.colorScheme.surface],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: _Section(
                child: LayoutBuilder(builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 820;
                  final hero = _Hero(
                    wide: wide,
                    showDemo: showDemo,
                    onRegister: () => _openRegister(context),
                    onDemo: _openDemo,
                  );
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _TopBar(onLogin: () => _openLogin(context), onRegister: () => _openRegister(context)),
                    const SizedBox(height: 32),
                    if (wide)
                      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                        Expanded(flex: 11, child: hero),
                        const SizedBox(width: 32),
                        const Expanded(flex: 9, child: _PreviewCard()),
                      ])
                    else ...[
                      hero,
                      const SizedBox(height: 32),
                      const _PreviewCard(),
                    ],
                    const SizedBox(height: 48),
                  ]);
                }),
              ),
            ),
          ),

          // ---------- fitur ----------
          _Section(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Kenapa DevFolio?',
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Hasil akhir terlihat, tetapi proses belajar tidak. DevFolio menunjukkan prosesnya.',
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: 20),
                LayoutBuilder(builder: (context, constraints) {
                  final cards = const [
                    _FeatureCard(
                      icon: Icons.bolt,
                      title: 'Catat dalam semenit',
                      text: 'Isi judul, refleksi, durasi, dan tag teknologi. Selesai dalam waktu kurang dari satu menit.',
                    ),
                    _FeatureCard(
                      icon: Icons.lock_outline,
                      title: 'Privat secara default',
                      text: 'Semua catatan hanya milik Anda. Pilih sendiri log mana yang tampil di portofolio publik.',
                    ),
                    _FeatureCard(
                      icon: Icons.link,
                      title: 'Satu link untuk dibagikan',
                      text: 'Dosen dan rekruter membuka portofolio tanpa akun, lengkap dengan timeline dan grafik konsistensi.',
                    ),
                  ];
                  if (constraints.maxWidth >= 720) {
                    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        Expanded(child: cards[i]),
                        if (i < cards.length - 1) const SizedBox(width: 16),
                      ],
                    ]);
                  }
                  return Column(children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      cards[i],
                      if (i < cards.length - 1) const SizedBox(height: 12),
                    ],
                  ]);
                }),
              ]),
            ),
          ),

          // ---------- ajakan akhir ----------
          _Section(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 32),
              child: Card(
                color: theme.colorScheme.primary,
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 16,
                    spacing: 16,
                    children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text('Mulai catat progres belajar Anda hari ini',
                            style: theme.textTheme.titleLarge?.copyWith(
                                color: theme.colorScheme.onPrimary, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('Daftar dalam hitungan detik.',
                            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onPrimary)),
                      ]),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.onPrimary,
                          foregroundColor: theme.colorScheme.primary,
                        ),
                        onPressed: () => _openRegister(context),
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('Daftar sekarang'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ---------- footer ----------
          Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.code_rounded, size: 16, color: theme.colorScheme.outline),
              const SizedBox(width: 6),
              Text('Dibuat dengan Flutter, Node.js, dan MySQL', style: theme.textTheme.bodySmall),
            ]),
          ),
        ]),
      ),
    );
  }
}

// Membatasi lebar isi agar tetap nyaman dibaca di layar lebar
class _Section extends StatelessWidget {
  final Widget child;
  const _Section({required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: child),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final VoidCallback onLogin, onRegister;
  const _TopBar({required this.onLogin, required this.onRegister});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(children: [
        const BrandMark(size: 36),
        const SizedBox(width: 10),
        Text('DevFolio', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const Spacer(),
        const ThemeToggleButton(),
        TextButton(onPressed: onLogin, child: const Text('Masuk')),
        const SizedBox(width: 4),
        FilledButton(onPressed: onRegister, child: const Text('Daftar')),
      ]),
    );
  }
}

class _Hero extends StatelessWidget {
  final bool wide, showDemo;
  final VoidCallback onRegister, onDemo;
  const _Hero({required this.wide, required this.showDemo, required this.onRegister, required this.onDemo});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withAlpha(25),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.school_outlined, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text('Untuk mahasiswa IT',
              style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
        ]),
      ),
      const SizedBox(height: 16),
      Text(
        'Catat proses belajar.\nTunjukkan buktinya.',
        style: (wide ? theme.textTheme.displaySmall : theme.textTheme.headlineMedium)
            ?.copyWith(fontWeight: FontWeight.bold, height: 1.15),
      ),
      const SizedBox(height: 16),
      Text(
        'DevFolio mengubah catatan belajar harian menjadi portofolio publik yang bisa dibuka dosen dan rekruter lewat satu link.',
        style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 24),
      Wrap(spacing: 12, runSpacing: 12, children: [
        FilledButton.icon(
          onPressed: onRegister,
          icon: const Icon(Icons.rocket_launch_outlined),
          label: const Text('Mulai sekarang'),
        ),
        if (showDemo)
          OutlinedButton.icon(
            onPressed: onDemo,
            icon: const Icon(Icons.visibility_outlined),
            label: const Text('Lihat contoh portofolio'),
          ),
      ]),
    ]);
  }
}

// Gambaran sederhana halaman portofolio publik (data ilustrasi)
class _PreviewCard extends StatelessWidget {
  const _PreviewCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget stat(IconData icon, String label, String value) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, size: 14, color: theme.colorScheme.primary),
                const SizedBox(width: 4),
                Flexible(child: Text(label, style: theme.textTheme.labelSmall, overflow: TextOverflow.ellipsis)),
              ]),
              const SizedBox(height: 2),
              Text(value, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            ]),
          ),
        );

    Widget entry(String title, String meta, String tag) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outlineVariant),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(meta, style: theme.textTheme.bodySmall),
              const SizedBox(height: 6),
              Chip(label: Text(tag), visualDensity: VisualDensity.compact),
            ]),
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Card(
        margin: EdgeInsets.zero,
        elevation: 3,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.school_outlined, size: 16, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
              Text('Portofolio Belajar',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 2),
            Text('Ahmad Rizky', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(children: [
              stat(Icons.schedule, 'Total Jam', '42 jam'),
              const SizedBox(width: 8),
              stat(Icons.article_outlined, 'Log Publik', '18'),
              const SizedBox(width: 8),
              stat(Icons.event_available, 'Hari Aktif', '14 hari'),
            ]),
            entry('Membuat halaman login', '27 Nov 2026 · 1 jam 30 menit', '#Flutter'),
            entry('Merancang tabel database', '26 Nov 2026 · 2 jam', '#MySQL'),
          ]),
        ),
      ),
      const SizedBox(height: 6),
      Text('Contoh tampilan dengan data ilustrasi.', style: theme.textTheme.bodySmall),
    ]);
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title, text;
  const _FeatureCard({required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(icon, color: theme.colorScheme.primary),
          ),
          const SizedBox(height: 14),
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(text, style: theme.textTheme.bodyMedium),
        ]),
      ),
    );
  }
}