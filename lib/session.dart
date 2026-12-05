import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

class Session extends ChangeNotifier {
  Session() {
    api = Api(baseUrl: baseUrl);
    api.onRefresh = _refreshAccess;
  }

  static const _secure = FlutterSecureStorage();

  /// Override with: flutter run --dart-define=BACKEND_URL=https://app-dev.golyt.co.tz
  static const String definedBaseUrl = String.fromEnvironment('BACKEND_URL');

  String baseUrl = definedBaseUrl.isNotEmpty ? definedBaseUrl : 'http://localhost:8080';
  String? token;
  String? refreshToken;
  Map<String, dynamic>? user;
  late Api api;
  DateTime lastActivity = DateTime.now();
  Timer? _idle;

  String get role => user?['role']?.toString() ?? '';
  String get name => user?['fullName']?.toString() ?? '';
  bool get isDriver => role == 'DRIVER';
  bool get isKia => role == 'KIA_OFFICER';
  bool get isZnz => role == 'ZNZ_OFFICER';
  bool get canWrite => signedIn;
  bool get mustChangePassword => user?['mustChangePassword'] == true;
  bool get signedIn => token != null && user != null;

  void touch() {
    lastActivity = DateTime.now();
  }

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    // Compile-time BACKEND_URL wins so chrome/dev launches hit the intended host.
    if (definedBaseUrl.isNotEmpty) {
      baseUrl = definedBaseUrl;
    } else {
      baseUrl = prefs.getString('baseUrl') ?? baseUrl;
    }
    token = await _readSecret('token');
    refreshToken = await _readSecret('refreshToken');
    final raw = prefs.getString('user');
    user = raw == null ? null : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    api = Api(baseUrl: baseUrl, token: token);
    api.onRefresh = _refreshAccess;
    _watchIdle();
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    api = Api(baseUrl: baseUrl);
    api.onRefresh = _refreshAccess;
    final result = asMap(await api.post('/api/v1/auth/login', {'email': email.trim(), 'password': password}));
    await _apply(result);
    if (role == 'ADMIN' || role == 'READONLY' || role == 'FINANCE_OFFICER') {
      await logout();
      throw ApiException('Operations lead, finance, and read-only accounts use the GoLyt admin console.', 403);
    }
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    final result = asMap(await api.post('/api/v1/auth/change-password', {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    }));
    await _apply(result);
  }

  Future<String?> _refreshAccess() async {
    if (refreshToken == null) return null;
    final fresh = Api(baseUrl: baseUrl);
    final result = asMap(await fresh.post('/api/v1/auth/refresh', {'refreshToken': refreshToken}));
    await _apply(result);
    return token;
  }

  Future<void> logout() async {
    final current = refreshToken;
    token = null;
    refreshToken = null;
    user = null;
    api = Api(baseUrl: baseUrl);
    api.onRefresh = _refreshAccess;
    await _writeSecret('token', null);
    await _writeSecret('refreshToken', null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user');
    if (current != null) {
      try {
        await Api(baseUrl: baseUrl).post('/api/v1/auth/logout', {'refreshToken': current});
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _apply(Map<String, dynamic> result) async {
    token = result['token'] as String;
    refreshToken = result['refreshToken'] as String?;
    user = asMap(result['user']);
    api.baseUrl = baseUrl;
    api.token = token;
    api.onRefresh = _refreshAccess;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('baseUrl', baseUrl);
    await prefs.setString('user', jsonEncode(user));
    await _writeSecret('token', token);
    await _writeSecret('refreshToken', refreshToken);
    touch();
    _watchIdle();
    notifyListeners();
  }

  void _watchIdle() {
    _idle?.cancel();
    if (!signedIn) return;
    _idle = Timer.periodic(const Duration(minutes: 1), (_) {
      if (DateTime.now().difference(lastActivity) >= const Duration(minutes: 30)) {
        logout();
      }
    });
  }

  Future<String?> _readSecret(String key) async {
    try {
      return await _secure.read(key: key);
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    }
  }

  Future<void> _writeSecret(String key, String? value) async {
    try {
      if (value == null) {
        await _secure.delete(key: key);
      } else {
        await _secure.write(key: key, value: value);
      }
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      if (value == null) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, value);
      }
    }
  }
}

class AppScope extends InheritedNotifier<Session> {
  const AppScope({required Session session, required super.child, super.key}) : super(notifier: session);

  static Session of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope missing');
    return scope!.notifier!;
  }
}
