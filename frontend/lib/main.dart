import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/logs_provider.dart';
import 'screens/login_screen.dart';
import 'screens/public_portfolio_screen.dart';
import 'screens/timeline_screen.dart';

void main() {
  if (kIsWeb) usePathUrlStrategy();
  runApp(
    MultiProvider(
      providers: [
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

class DevFolioApp extends StatelessWidget {
  const DevFolioApp({super.key});

  @override
  Widget build(BuildContext context) {
    final slug = _publicSlug();
    return MaterialApp(
      title: 'DevFolio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB)),
        useMaterial3: true,
      ),
      home: slug != null ? PublicPortfolioScreen(slug: slug) : const RootGate(),
    );
  }
}

class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return auth.isLoggedIn ? const TimelineScreen() : const LoginScreen();
  }
}