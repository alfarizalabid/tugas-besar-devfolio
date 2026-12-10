import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/logs_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/landing_screen.dart';
import 'screens/public_portfolio_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/timeline_screen.dart';
import 'widgets/brand_mark.dart';

// Lama splash minimal ditampilkan saat aplikasi dibuka
const _splashDuration = Duration(milliseconds: 1800);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) usePathUrlStrategy();

  // Muat pilihan tema lebih dulu agar tampilan pertama sudah memakai tema yang benar
  final themeProvider = ThemeProvider();
  await themeProvider.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider(create: (_) => AuthProvider()..init()),
        ChangeNotifierProvider(create: (ctx) => LogsProvider(ctx.read<AuthProvider>())),
      ],
      child: const DevFolioApp(),
    ),
  );
}

// Membaca slug dari alamat /p/<slug> (hanya di web)
String? _publicSlug() {
  if (!kIsWeb) return null;
  final seg = Uri.base.pathSegments;
  if (seg.length >= 2 && seg[0] == 'p' && seg[1].isNotEmpty) return seg[1];
  return null;
}

ThemeData _buildTheme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: kBrandColor, brightness: brightness),
      useMaterial3: true,
    );

class DevFolioApp extends StatelessWidget {
  const DevFolioApp({super.key});

  @override
  Widget build(BuildContext context) {
    final slug = _publicSlug();
    final mode = context.watch<ThemeProvider>().mode;
    return MaterialApp(
      title: 'DevFolio',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: mode,
      // Halaman publik (dosen/rekruter) langsung tampil tanpa splash
      home: slug != null ? PublicPortfolioScreen(slug: slug) : const SplashGate(),
    );
  }
}

// Menampilkan splash minimal beberapa detik, lalu masuk ke beranda atau timeline
class SplashGate extends StatefulWidget {
  const SplashGate({super.key});
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _minTimePassed = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(_splashDuration, () {
      if (mounted) setState(() => _minTimePassed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final authReady = context.watch<AuthProvider>().ready;
    final done = _minTimePassed && authReady;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: done ? const RootGate(key: ValueKey('root')) : const SplashScreen(key: ValueKey('splash')),
    );
  }
}

// Sudah login: timeline. Belum login: beranda (dari sana ke Masuk atau Daftar)
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return auth.isLoggedIn ? const TimelineScreen() : const LandingScreen();
  }
}