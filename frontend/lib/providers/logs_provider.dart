import 'package:flutter/foundation.dart';
import '../models/achievements.dart';
import '../models/log_entry.dart';
import '../services/api_service.dart';
import 'auth_provider.dart';

class LogsProvider extends ChangeNotifier {
  LogsProvider(this._auth);
  final AuthProvider _auth;
  static const _pageSize = 10;

  List<LogEntry> items = [];
  List<String> allTags = [];
  List<String> selectedTags = [];
  Achievements? achievements; // streak dan lencana milik pemilik
  int total = 0;
  bool loading = false;
  bool loadingMore = false;
  String? error;

  bool get hasMore => items.length < total;

  // Semua panggilan lewat sini: jika token kedaluwarsa (401), otomatis logout
  Future<T> _call<T>(Future<T> Function(String token) fn) async {
    try {
      return await fn(_auth.token!);
    } on ApiException catch (e) {
      if (e.statusCode == 401) await _auth.logout();
      rethrow;
    }
  }

  String _listPath(int offset) {
    final tag = selectedTags.isEmpty
        ? ''
        : '&tag=${Uri.encodeQueryComponent(selectedTags.join(','))}';
    return '/logs?limit=$_pageSize&offset=$offset$tag';
  }

  Future<void> refresh({bool reset = false}) async {
    if (reset) {
      items = [];
      selectedTags = [];
      allTags = [];
      achievements = null;
      total = 0;
    }
    loading = items.isEmpty;
    error = null;
    notifyListeners();
    try {
      final data = await _call((t) => _auth.api.request('GET', _listPath(0), token: t));
      items = (data['data'] as List)
          .map((e) => LogEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      total = data['total'] as int;
      await loadTags();
      await loadStats();
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    loadingMore = true;
    notifyListeners();
    try {
      final data = await _call(
          (t) => _auth.api.request('GET', _listPath(items.length), token: t));
      items.addAll((data['data'] as List)
          .map((e) => LogEntry.fromJson(Map<String, dynamic>.from(e))));
      total = data['total'] as int;
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      loadingMore = false;
      notifyListeners();
    }
  }

  Future<void> loadTags() async {
    try {
      final data = await _call((t) => _auth.api.request('GET', '/tags', token: t));
      allTags = (data as List).map((e) => e['display_name'] as String).toList();
    } on ApiException {
      // daftar tag hanya pelengkap; kegagalannya tidak perlu menghentikan layar
    }
  }

  // Streak dan lencana juga pelengkap: jika gagal, kartu pencapaian tidak tampil
  Future<void> loadStats() async {
    try {
      final data = await _call((t) => _auth.api.request('GET', '/stats', token: t));
      achievements = Achievements.fromJson(Map<String, dynamic>.from(data));
    } on ApiException {
      // diabaikan
    }
  }

  Future<void> toggleTag(String tag) {
    final i = selectedTags.indexWhere((t) => t.toLowerCase() == tag.toLowerCase());
    if (i >= 0) {
      selectedTags.removeAt(i);
    } else {
      selectedTags.add(tag);
    }
    return refresh();
  }

  Future<void> clearFilter() {
    selectedTags = [];
    return refresh();
  }

  Future<void> save(Map<String, dynamic> body, {int? id}) async {
    await _call((t) => _auth.api.request(
        id == null ? 'POST' : 'PUT', id == null ? '/logs' : '/logs/$id',
        body: body, token: t));
    await refresh();
  }

  Future<void> delete(int id) async {
    await _call((t) => _auth.api.request('DELETE', '/logs/$id', token: t));
    await refresh();
  }

  Future<void> setPublic(LogEntry log, bool value) async {
    final data = await _call((t) => _auth.api.request(
        'PATCH', '/logs/${log.id}/visibility',
        body: {'is_public': value}, token: t));
    final i = items.indexWhere((l) => l.id == log.id);
    if (i >= 0) {
      items[i] = LogEntry.fromJson(Map<String, dynamic>.from(data));
      notifyListeners();
    }
  }
}