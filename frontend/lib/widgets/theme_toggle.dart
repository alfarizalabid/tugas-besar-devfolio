import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';

// Ikon yang berganti mengikuti mode: ikut sistem, terang, gelap
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<ThemeProvider>().mode;

    IconData icon;
    String label;
    switch (mode) {
      case ThemeMode.light:
        icon = Icons.light_mode_outlined;
        label = 'Tema terang';
        break;
      case ThemeMode.dark:
        icon = Icons.dark_mode_outlined;
        label = 'Tema gelap';
        break;
      case ThemeMode.system:
        icon = Icons.brightness_auto;
        label = 'Tema ikut sistem';
        break;
    }

    return IconButton(
      tooltip: '$label (ketuk untuk mengganti)',
      icon: Icon(icon),
      onPressed: () => context.read<ThemeProvider>().cycle(),
    );
  }
}