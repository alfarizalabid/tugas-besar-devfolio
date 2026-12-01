import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);
  @override
  String toString() => message;
}

class ApiService {
  Future<dynamic> request(String method, String path,
      {Map<String, dynamic>? body, String? token}) async {
    try {
      final req = http.Request(method, Uri.parse('$apiBase$path'));
      req.headers['Content-Type'] = 'application/json';
      if (token != null) req.headers['Authorization'] = 'Bearer $token';
      if (body != null) req.body = jsonEncode(body);

      final streamed = await req.send().timeout(const Duration(seconds: 10));
      final res = await http.Response.fromStream(streamed);

      dynamic data;
      if (res.body.isNotEmpty) {
        try {
          data = jsonDecode(utf8.decode(res.bodyBytes));
        } catch (_) {}
      }
      if (res.statusCode >= 200 && res.statusCode < 300) return data;

      final msg = (data is Map && data['message'] is String)
          ? data['message'] as String
          : 'Terjadi kesalahan (${res.statusCode})';
      throw ApiException(msg, res.statusCode);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Pastikan server berjalan.');
    }
  }
}