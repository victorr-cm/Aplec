import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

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
    _syncFCMToken();
    _setLoading(false);
  }

  Future<bool> login(String identifier, String password) async {
    _setLoading(true);
    _setError(null);

    try {
      final result = await _authService.login(identifier, password);
      if (result['success']) {
        _currentUser = await _authService.getCurrentUser();
        _syncFCMToken();
        notifyListeners();
        return true;
      } else {
        _setError(result['message']);
        return false;
      }
    } on SocketException {
      _setError('Sin conexión a internet. Comprueba tu red.');
      return false;
    } on TimeoutException {
      _setError('El servidor no responde. Inténtalo más tarde.');
      return false;
    } catch (e) {
      _setError('Error de conexión con el servidor.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> loginWithGoogle() async {
    _setLoading(true);
    _setError(null);

    try {
      final result = await _authService.loginWithGoogle();

      if (result['cancelled'] == true) {
        _setLoading(false);
        return false;
      }

      if (result['success']) {
        _currentUser = await _authService.getCurrentUser();
        _syncFCMToken();
        notifyListeners();
        return true;
      } else {
        _setError(result['message']);
        return false;
      }
    } on SocketException {
      _setError('Sin conexión a internet. Comprueba tu red.');
      return false;
    } on TimeoutException {
      _setError('El servidor no responde. Inténtalo más tarde.');
      return false;
    } catch (e) {
      _setError('Error al iniciar sesión con Google.');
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
        _syncFCMToken();
        notifyListeners();
        return true;
      } else {
        _setError(result['message']);
        return false;
      }
    } on SocketException {
      _setError('Sin conexión a internet. Comprueba tu red.');
      return false;
    } on TimeoutException {
      _setError('El servidor no responde. Inténtalo más tarde.');
      return false;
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

  Future<void> refreshCurrentUser() async {
    final updated = await _authService.getCurrentUser();
    if (updated != null) {
      _currentUser = updated;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> changeAvatar(File imageFile) async {
    _setLoading(true);
    _setError(null);

    try {
      final result = await _authService.uploadAvatar(imageFile);
      if (result['success'] == true) {
        await refreshCurrentUser();
        return {'success': true};
      } else {
        _setError(result['message']);
        return {'success': false, 'message': result['message']};
      }
    } catch (e) {
      _setError('Error de conexión con el servidor.');
      return {
        'success': false,
        'message': 'Error de conexión con el servidor.',
      };
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _syncFCMToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        // ignore: avoid_print
        print('FCM Token: $token');
        if (_currentUser != null) {
          await _authService.registerFCMToken(token);
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('Error obteniendo FCM Token: $e');
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    String? username,
    String? bio,
    String? birthDate,
    String? locationText,
    double? locationLat,
    double? locationLon,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final Map<String, dynamic> data = {};
      if (username != null) data['username'] = username;
      if (bio != null) data['bio'] = bio;
      if (birthDate != null) data['birth_date'] = birthDate;
      if (locationText != null) data['location_text'] = locationText;
      if (locationLat != null) data['location_lat'] = locationLat;
      if (locationLon != null) data['location_lon'] = locationLon;

      final result = await _authService.updateProfile(data);
      if (result['success'] == true) {
        await refreshCurrentUser();
        return {'success': true};
      } else {
        _setError(result['message']);
        return {'success': false, 'message': result['message']};
      }
    } catch (e) {
      _setError('Error de conexión con el servidor.');
      return {
        'success': false,
        'message': 'Error de conexión con el servidor.',
      };
    } finally {
      _setLoading(false);
    }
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
