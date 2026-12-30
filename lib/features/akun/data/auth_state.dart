import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';

/// Status autentikasi akun aplikasi, sekaligus sumber pembaruan untuk route guard.
class AuthState extends ChangeNotifier {
  static const _tokenKey = 'takarkuy.auth.token';
  static const _usernameKey = 'takarkuy.auth.username';
  // Cache offline per akun; wajib dibuang saat sesi berakhir agar tidak bocor ke akun lain.
  static const _cacheKeys = {'takarkuy.planner.plans', 'takarkuy.pantry.items'};
  static const _cachePrefixes = [
    'takarkuy.recipes.',
    'takarkuy.cooking.progress.',
    'takarkuy.planner.checked.',
  ];

  AuthState(this.api, {this.username, String? token}) : _token = token {
    api.token = token;
  }

  final ApiClient api;
  String? username;
  String? _token;
  String? error;
  Map<String, String> fieldErrors = {};
  Map<String, dynamic>? profile;
  bool isLoading = false;
  bool profileLoading = true;
  String? profileError;

  String? get token => _token;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  Future<bool> login(
    String identifier,
    String password, {
    bool rememberMe = false,
  }) async {
    _startRequest();
    try {
      final response = await api.post('/api/auth/login/', {
        'username': identifier.trim(),
        'password': password,
      });
      final token = response is Map ? response['token'] : null;
      if (response is! Map ||
          response['status'] != true ||
          token is! String ||
          token.isEmpty) {
        throw const ApiException(
          'Gagal masuk. Coba lagi, ya.',
          code: 'bad_response',
        );
      }
      _token = token;
      api.token = token;
      final serverUsername = response['username'];
      username = serverUsername is String && serverUsername.isNotEmpty
          ? serverUsername
          : identifier.trim();
      final preferences = await _preferences();
      if (preferences != null) {
        if (rememberMe) {
          await preferences.setString(_tokenKey, _token!);
          await preferences.setString(_usernameKey, username!);
        } else {
          await preferences.remove(_tokenKey);
          await preferences.remove(_usernameKey);
        }
      }
      notifyListeners();
      // Nama, avatar, dan preferensi dipakai Beranda serta form Buat Rencana.
      unawaited(loadProfile());
      return true;
    } on ApiException catch (exception) {
      _captureError(exception);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register(Map<String, dynamic> fields) async {
    _startRequest();
    try {
      final response = await api.post('/api/auth/register/', fields);
      if (response is! Map || response['status'] != true) {
        throw const ApiException(
          'Gagal daftar. Coba lagi, ya.',
          code: 'bad_response',
        );
      }
      return true;
    } on ApiException catch (exception) {
      _captureError(exception);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loadProfile() async {
    if (!isAuthenticated) return false;
    final requestToken = _token;
    profileLoading = true;
    profileError = null;
    notifyListeners();
    try {
      final response = await api.get('/api/auth/profile/');
      // Sudah keluar atau ganti akun selagi menunggu.
      if (_token != requestToken) return false;
      if (response is! Map) {
        throw const ApiException(
          'Profilmu gagal dimuat. Coba lagi, ya.',
          code: 'bad_response',
        );
      }
      profile = Map<String, dynamic>.from(response);
      final serverUsername = response['username'];
      if (serverUsername is String &&
          serverUsername.isNotEmpty &&
          serverUsername != username) {
        username = serverUsername;
        final preferences = await _preferences();
        // Hanya sesi "Ingat saya" yang menyimpan username di perangkat.
        if (preferences?.getString(_tokenKey) != null) {
          await preferences!.setString(_usernameKey, serverUsername);
        }
      }
      return true;
    } on ApiException catch (exception) {
      if (_token != requestToken) return false;
      profileError = exception.message;
      if (exception.code == 'not_authenticated') {
        _clearAuthentication();
        await _removeSavedSession();
      }
      return false;
    } finally {
      profileLoading = false;
      notifyListeners();
    }
  }

  /// Memakai token baru dari server (ganti kata sandi mencabut token lama).
  Future<void> replaceToken(String token) async {
    _token = token;
    api.token = token;
    final preferences = await _preferences();
    // Hanya sesi "Ingat saya" yang menyimpan token di perangkat.
    if (preferences?.getString(_tokenKey) != null) {
      await preferences!.setString(_tokenKey, token);
    }
  }

  Future<bool> logout() async {
    _startRequest();
    try {
      if (isAuthenticated) await api.post('/api/auth/logout/', const {});
      error = null;
      return true;
    } on ApiException catch (exception) {
      _captureError(exception);
      return false;
    } finally {
      _clearAuthentication();
      await _removeSavedSession();
      isLoading = false;
      notifyListeners();
    }
  }

  /// Dipanggil ApiClient saat token ditolak server: sesi dan cache lokal dibuang.
  Future<void> handleSessionExpired() async {
    _clearAuthentication();
    await _removeSavedSession();
    notifyListeners();
  }

  Future<void> restoreSession() async {
    if (isAuthenticated) return;
    final preferences = await _preferences();
    if (preferences == null) return;
    final savedToken = preferences.getString(_tokenKey);
    if (savedToken == null || savedToken.isEmpty) return;
    _token = savedToken;
    api.token = savedToken;
    username = preferences.getString(_usernameKey);
    await loadProfile();
  }

  Future<void> _removeSavedSession() async {
    final preferences = await _preferences();
    if (preferences == null) return;
    final keys = preferences.getKeys().where(
      (key) =>
          key == _tokenKey ||
          key == _usernameKey ||
          _cacheKeys.contains(key) ||
          _cachePrefixes.any(key.startsWith),
    );
    for (final key in keys.toList()) {
      await preferences.remove(key);
    }
  }

  Future<SharedPreferences?> _preferences() async {
    try {
      return await SharedPreferences.getInstance();
    } on Object {
      // Login remains usable when a platform has no preferences plugin registered.
      return null;
    }
  }

  void _startRequest() {
    error = null;
    fieldErrors = {};
    isLoading = true;
    notifyListeners();
  }

  void _captureError(ApiException exception) {
    error = exception.message;
    final entries =
        exception.fields?.entries ?? const <MapEntry<String, dynamic>>[];
    fieldErrors = {
      for (final entry in entries) entry.key: _firstMessage(entry.value),
    };
  }

  String _firstMessage(dynamic value) {
    while (value is List && value.isNotEmpty) {
      value = value.first;
    }
    if (value is Map && value['message'] != null) {
      return value['message'].toString();
    }
    return value?.toString() ?? 'Cek lagi isian ini, ya.';
  }

  void _clearAuthentication() {
    _token = null;
    username = null;
    profile = null;
    api.token = null;
  }
}
