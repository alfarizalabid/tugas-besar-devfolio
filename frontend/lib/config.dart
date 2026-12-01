import 'package:flutter/foundation.dart';

// Alamat API. Saat build web untuk demo, API dan web satu alamat (Express yang menyajikan).
String get apiBase {
  if (kIsWeb) {
    return kReleaseMode ? '${Uri.base.origin}/api' : 'http://localhost:3000/api';
  }
  return 'http://10.0.2.2:3000/api'; // alamat laptop dilihat dari emulator Android
}

// Link portofolio publik (di web memakai alamat situs yang sedang dibuka)
String publicLink(String slug) => kIsWeb ? '${Uri.base.origin}/p/$slug' : '/p/$slug';