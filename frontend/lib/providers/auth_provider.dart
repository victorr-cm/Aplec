import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentUser != null;

  AuthProvider({AuthService? authService})
    : _authService = authService ?? AuthService() {
    checkAuthStatus();
  }

  Future<void> checkAuthStatus() async {
    _setLoading(true);
    _currentUser = await _authService.getCurrentUser();
    _setLoading(false);
  }

  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _setError(null);

    try {
      final result = await _authService.login(email, password);
      if (result['success']) {
        _currentUser = await _authService.getCurrentUser();
        notifyListeners();
        return true;
      } else {
        _setError(result['message']);
        return false;
      }
    } catch (e) {
      _setError('Error de conexión con el servidor.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register(
    String email,
    String username,
    String password,
    String passwordConfirm,
  ) async {
    _setLoading(true);
    _setError(null);

    try {
      final result = await _authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );
      if (result['success']) {
        _currentUser = await _authService.getCurrentUser();
        notifyListeners();
        return true;
      } else {
        _setError(result['message']);
        return false;
      }
    } catch (e) {
      _setError('Error de conexión con el servidor.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    _setLoading(true);
    await _authService.logout();
    _currentUser = null;
    _setLoading(false);
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _error = message;
    notifyListeners();
  }
}
