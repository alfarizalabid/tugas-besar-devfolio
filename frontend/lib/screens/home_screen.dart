import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('DevFolio'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Halo, ${user['display_name']}', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('Link portofolio Anda: /p/${user['public_identifier']}'),
            const SizedBox(height: 24),
            const Text('Timeline log dibuat di fase berikutnya.'),
          ],
        ),
      ),
    );
  }
}