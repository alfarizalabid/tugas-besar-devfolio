import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Menyimpan pilihan tema pengguna: ikut sistem, terang, atau gelap
class ThemeProvider extends ChangeNotifier {
  static const _key = 'theme_mode';
  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  // Dipanggil sekali sebelum aplikasi tampil agar tema tidak berkedip
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    switch (prefs.getString(_key)) {
      case 'light':
        _mode = ThemeMode.light;
        break;
      case 'dark':
        _mode = ThemeMode.dark;
        break;
      default:
        _mode = ThemeMode.system;
    }
  }

  // Urutan: ikut sistem -> terang -> gelap -> ikut sistem
  Future<void> cycle() async {
    switch (_mode) {
      case ThemeMode.system:
        _mode = ThemeMode.light;
        break;
      case ThemeMode.light:
        _mode = ThemeMode.dark;
        break;
      case ThemeMode.dark:
        _mode = ThemeMode.system;
        break;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, _mode.name);
  }
}