import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api);

  final ApiService _api;
  static const _tokenKey = 'access_token';

  AppUser? _user;
  bool _initializing = true; // true mientras se revisa si hay sesión guardada
  bool _loading = false; // true mientras se envía login/registro
  String? _error;

  AppUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get initializing => _initializing;
  bool get loading => _loading;
  String? get error => _error;

  /// Al abrir la app: si hay un token guardado, lo valida contra /auth/me.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);

    if (token != null) {
      _api.token = token;
      try {
        _user = AppUser.fromJson(await _api.me());
      } on ApiException catch (e) {
        _api.token = null;
        // Token vencido o inválido: se borra. Si solo fue un problema de red, se conserva.
        if (e.statusCode == 401) await prefs.remove(_tokenKey);
      }
    }

    _initializing = false;
    notifyListeners();
  }

  Future<bool> login(String email, String password) =>
      _authenticate(() => _api.login(email, password));

  Future<bool> register(String name, String email, String password) =>
      _authenticate(() => _api.register(name, email, password));

  Future<bool> _authenticate(
    Future<Map<String, dynamic>> Function() action,
  ) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await action();
      final token = data['accessToken'] as String;

      _api.token = token;
      _user = AppUser.fromJson(data['user'] as Map<String, dynamic>);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _api.token = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    notifyListeners();
  }
}
