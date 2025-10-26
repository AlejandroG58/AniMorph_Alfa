import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:animorph_app/models/user.dart';
import 'package:animorph_app/services/api_service.dart';

class AuthProvider with ChangeNotifier {
  User? _user;
  bool _isLoading = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;

  AuthProvider() {
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    _setLoading(true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString('email');
      final token = prefs.getString('token');

      if (email != null && token != null) {
        _user = User(email: email, token: token);
      }
    } catch (e, st) {
      if (kDebugMode) {
        print('Error restaurando sesión: $e\n$st');
      }
    } finally {
      _setLoading(false);
    }
  }

  Future<void> register(String email, String password) async {
    _setLoading(true);
    try {
      final response = await ApiService.register(email, password);
      final token = response['access_token'] as String?;
      if (token == null) throw Exception('Token no recibido');

      _user = User(email: email, token: token);
      await _saveUser();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> login(String email, String password) async {
    _setLoading(true);
    try {
      final response = await ApiService.login(email, password);
      final token = response['access_token'] as String?;
      if (token == null) throw Exception('Token no recibido');

      _user = User(email: email, token: token);
      await _saveUser();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('email');
    await prefs.remove('token');
    notifyListeners();
  }

  Future<void> _saveUser() async {
    final u = _user;
    if (u == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('email', u.email);
    await prefs.setString('token', u.token);
  }

  void _setLoading(bool v) {
    _isLoading = v;
    notifyListeners();
  }
}
