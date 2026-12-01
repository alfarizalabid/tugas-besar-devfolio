import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService api = ApiService();
  String? _token;
  Map<String, dynamic>? _user;
  bool ready = false;

  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  bool get isLoggedIn => _token != null && _user != null;

  // Dipanggil sekali saat aplikasi dibuka: cek token tersimpan masih berlaku atau tidak
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('token');
    if (saved != null) {
      try {
        final me = await api.request('GET', '/auth/me', token: saved);
        _token = saved;
        _user = Map<String, dynamic>.from(me);
      } on ApiException catch (e) {
        if (e.statusCode == 401) await prefs.remove('token');
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final data = await api.request('POST', '/auth/login',
        body: {'email': email, 'password': password});
    _token = data['token'] as String;
    _user = Map<String, dynamic>.from(data['user']);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', _token!);
    notifyListeners();
  }

  Future<void> register(String name, String email, String password) async {
    await api.request('POST', '/auth/register',
        body: {'display_name': name, 'email': email, 'password': password});
    await login(email, password); // setelah daftar, langsung masuk
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    notifyListeners();
  }
}