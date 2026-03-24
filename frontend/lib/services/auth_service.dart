import 'dart:convert';
import '../models/user_model.dart';
import 'api_service.dart';

class AuthService {
  final ApiService _apiService;

  AuthService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _apiService.post('/auth/login/', {
      'email': email,
      'password': password,
    }, requiresAuth: false);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      await _apiService.saveTokens(
        access: data['access'],
        refresh: data['refresh'],
      );

      return {'success': true, 'user': UserModel.fromJson(data['user'])};
    } else {
      final error = jsonDecode(response.body);
      return {
        'success': false,
        'message': error['detail'] ?? 'Error de autenticación',
      };
    }
  }

  Future<Map<String, dynamic>> register(
    String email,
    String username,
    String password,
    String passwordConfirm,
  ) async {
    final response = await _apiService.post('/auth/register/', {
      'email': email,
      'username': username,
      'password': password,
      'password_confirm': passwordConfirm,
    }, requiresAuth: false);

    if (response.statusCode == 201) {
      return await login(email, password);
    } else if (response.statusCode >= 500) {
      return {
        'success': false,
        'message': 'Error interno del servidor. Inténtalo de nuevo más tarde.',
      };
    } else {
      return {'success': false, 'message': _parseRegisterError(response.body)};
    }
  }

  Future<bool?> checkUsername(String username) async {
    try {
      final response = await _apiService.get(
        '/auth/check-username/?username=$username',
        requiresAuth: false,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['available'] as bool;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String _parseRegisterError(String body) {
    try {
      final error = jsonDecode(body);
      if (error is! Map) return 'Error en el registro.';

      const fieldMessages = {
        'email': {
          'Enter a valid email address.':
              'Introduce un correo electrónico válido.',
        },
        'username': {
          'Ensure this field has at least 3 characters.':
              'El nombre de usuario debe tener al menos 3 caracteres.',
          'Ensure this value has at least 3 characters (it has':
              'El nombre de usuario debe tener al menos 3 caracteres.',
        },
        'password': {
          'This password is too short. It must contain at least 8 characters.':
              'La contraseña debe tener al menos 8 caracteres.',
          'This password is too common.': 'La contraseña es demasiado común.',
          'This password is entirely numeric.':
              'La contraseña no puede ser completamente numérica.',
          'The password is too similar to the email address.':
              'La contraseña es demasiado similar al correo electrónico.',
          'The password is too similar to the username.':
              'La contraseña es demasiado similar al nombre de usuario.',
        },
      };

      const fieldOrder = [
        'email',
        'username',
        'password',
        'password_confirm',
        'non_field_errors',
      ];

      for (final field in fieldOrder) {
        if (!error.containsKey(field)) continue;
        final raw = error[field];
        final msg = raw is List ? raw.first.toString() : raw.toString();
        final translations = fieldMessages[field];
        if (translations != null) {
          for (final entry in translations.entries) {
            if (msg.contains(entry.key)) return entry.value;
          }
        }
        return msg;
      }

      return 'Error en el registro.';
    } catch (_) {
      return 'Error inesperado. Inténtalo de nuevo.';
    }
  }

  Future<bool> logout() async {
    final refreshToken = await _apiService.getRefreshToken();
    if (refreshToken != null) {
      try {
        await _apiService.post(
          '/auth/logout/',
          {'refresh': refreshToken},
          requiresAuth: true, // Requires access token to logout
        );
      } catch (e) {
        // Continue clearing local tokens even if server logout fails
      }
    }

    await _apiService.clearTokens();
    return true;
  }

  Future<UserModel?> getCurrentUser() async {
    final token = await _apiService.getToken();
    if (token == null) return null;

    try {
      final response = await _apiService.get('/perfil/me/', requiresAuth: true);
      if (response.statusCode == 200) {
        return UserModel.fromJson(jsonDecode(response.body));
      } else if (response.statusCode == 401) {
        // Token might be expired, clear it
        await _apiService.clearTokens();
        return null; // A robust implementation would attempt to refresh token here
      }
    } catch (e) {
      return null;
    }
    return null;
  }
}
