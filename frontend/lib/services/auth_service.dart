import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_model.dart';
import 'api_service.dart';

class AuthService {
  final ApiService _apiService;
  static const _localStorage = FlutterSecureStorage();
  static const _gustosOnboardingVersion = 'v4';

  AuthService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  Future<Map<String, dynamic>> login(String identifier, String password) async {
    try {
      final response = await _apiService.post('/auth/login/', {
        'email': identifier,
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
        return {'success': false, 'message': _parseLoginError(response)};
      }
    } on SocketException {
      return {
        'success': false,
        'message': 'Sin conexión a internet. Comprueba tu red.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'El servidor no responde. Inténtalo más tarde.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Error inesperado. Inténtalo de nuevo.',
      };
    }
  }

  String _parseLoginError(dynamic response) {
    try {
      final body = jsonDecode(response.body);
      final detail = body['detail']?.toString() ?? '';

      if (response.statusCode == 401) {
        if (detail.contains('desactivada')) {
          return 'Esta cuenta está desactivada. Contacta con soporte.';
        }
        return 'Email/usuario o contraseña incorrectos.';
      }

      if (response.statusCode >= 500) {
        return 'Error del servidor. Inténtalo más tarde.';
      }

      // 400 - validation errors (e.g. backend rejects non-email format)
      return 'Credenciales incorrectas.';
    } catch (_) {
      return 'Error de autenticación.';
    }
  }

  Future<Map<String, dynamic>> loginWithGoogle() async {
    try {
      const webClientId =
          '000000000000-5o3l15utaj4s6ij1sqe2cb4vc2o44di2.apps.googleusercontent.com';
      // iOS requires the native iOS OAuth client ID (not the web client ID)
      const iosClientId =
          '000000000000-vja0nioad71ft25nob9d7itg22fssabf.apps.googleusercontent.com';
      final googleSignIn = GoogleSignIn(
        scopes: ['email'],
        clientId: Platform.isIOS ? iosClientId : null,
        serverClientId: webClientId,
      );
      final account = await googleSignIn.signIn();

      if (account == null) {
        return {'success': false, 'cancelled': true};
      }

      final auth = await account.authentication;
      final idToken = auth.idToken;

      if (idToken == null) {
        return {
          'success': false,
          'message': 'No se pudo obtener el token de Google.',
        };
      }

      final response = await _apiService.post('/auth/google/', {
        'id_token': idToken,
      }, requiresAuth: false);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await _apiService.saveTokens(
          access: data['access'],
          refresh: data['refresh'],
        );
        return {
          'success': true,
          'user': UserModel.fromJson(data['user']),
          'is_new_user': data['is_new_user'] ?? false,
        };
      } else {
        return {'success': false, 'message': _parseGoogleError(response)};
      }
    } on SocketException {
      return {
        'success': false,
        'message': 'Sin conexión a internet. Comprueba tu red.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'El servidor no responde. Inténtalo más tarde.',
      };
    } catch (e, st) {
      debugPrint('Google Sign-In exception: $e');
      debugPrint('Stack trace: $st');
      return {'success': false, 'message': 'DEBUG: ${e.runtimeType}: $e'};
    }
  }

  String _parseGoogleError(dynamic response) {
    try {
      final body = jsonDecode(response.body);
      final detail = body['detail']?.toString() ?? '';

      if (response.statusCode == 401 && detail.contains('desactivada')) {
        return 'Esta cuenta está desactivada. Contacta con soporte.';
      }

      if (response.statusCode >= 500) {
        return 'Error del servidor. Inténtalo más tarde.';
      }

      return 'Error al autenticar con Google. Inténtalo de nuevo.';
    } catch (_) {
      return 'Error al autenticar con Google.';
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
        await _apiService.post('/auth/logout/', {
          'refresh': refreshToken,
        }, requiresAuth: true);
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
        await _apiService.clearTokens();
        return null;
      }
    } catch (e) {
      return null;
    }
    return null;
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    if (data.isEmpty) return {'success': true};

    try {
      final response = await _apiService.patch(
        '/perfil/me/',
        data,
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        return {'success': true};
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          response.body,
          fallback: 'No se pudo actualizar el perfil.',
        ),
      };
    } on SocketException {
      return {
        'success': false,
        'message': 'Sin conexión a internet. Comprueba tu red.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'El servidor no responde. Inténtalo más tarde.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Error inesperado al actualizar el perfil.',
      };
    }
  }

  Future<Map<String, dynamic>> requestPasswordReset(String email) async {
    try {
      final response = await _apiService.post('/auth/password-reset/', {
        'email': email.trim(),
      }, requiresAuth: false);

      if (response.statusCode == 200) {
        return {'success': true};
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          response.body,
          fallback: 'No se pudo enviar el código de recuperación.',
        ),
      };
    } on SocketException {
      return {
        'success': false,
        'message': 'Sin conexión a internet. Comprueba tu red.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'El servidor no responde. Inténtalo más tarde.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Error inesperado. Inténtalo de nuevo.',
      };
    }
  }

  Future<Map<String, dynamic>> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      final response = await _apiService.post('/auth/password-reset/confirm/', {
        'email': email.trim(),
        'code': code.trim(),
        'new_password': newPassword,
        'new_password_confirm': confirmPassword,
      }, requiresAuth: false);

      if (response.statusCode == 200) {
        return {'success': true};
      }

      return {'success': false, 'message': _parsePasswordResetError(response)};
    } on SocketException {
      return {
        'success': false,
        'message': 'Sin conexión a internet. Comprueba tu red.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'El servidor no responde. Inténtalo más tarde.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Error inesperado. Inténtalo de nuevo.',
      };
    }
  }

  String _parsePasswordResetError(dynamic response) {
    try {
      final body = jsonDecode(response.body);
      final detail = body['detail']?.toString() ?? '';
      if (detail.contains('incorrecto') ||
          detail.contains('inválido') ||
          detail.contains('expirado')) {
        return detail;
      }

      const fieldMessages = {
        'new_password': {
          'This password is too short. It must contain at least 8 characters.':
              'La contraseña debe tener al menos 8 caracteres.',
          'This password is too common.': 'La contraseña es demasiado común.',
          'This password is entirely numeric.':
              'La contraseña no puede ser completamente numérica.',
        },
      };

      for (final field in ['new_password', 'new_password_confirm', 'code']) {
        if (!body.containsKey(field)) continue;
        final raw = body[field];
        final msg = raw is List ? raw.first.toString() : raw.toString();
        final translations = fieldMessages[field];
        if (translations != null) {
          for (final entry in translations.entries) {
            if (msg.contains(entry.key)) return entry.value;
          }
        }
        if (field == 'new_password_confirm' && msg.contains('coinciden')) {
          return 'Las contraseñas no coinciden.';
        }
        return msg;
      }

      if (detail.isNotEmpty) return detail;
    } catch (_) {
      return 'No se pudo restablecer la contraseña.';
    }
    return 'No se pudo restablecer la contraseña.';
  }

  Future<Map<String, dynamic>> changePassword(
    String oldPassword,
    String newPassword,
    String confirmPassword,
  ) async {
    try {
      final response = await _apiService.post('/perfil/me/change-password/', {
        'old_password': oldPassword,
        'new_password': newPassword,
        'new_password_confirm': confirmPassword,
      }, requiresAuth: true);

      if (response.statusCode == 200) {
        return {'success': true};
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          response.body,
          fallback: 'No se pudo cambiar la contraseña.',
        ),
      };
    } on SocketException {
      return {
        'success': false,
        'message': 'Sin conexión a internet. Comprueba tu red.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'El servidor no responde. Inténtalo más tarde.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Error inesperado al cambiar la contraseña.',
      };
    }
  }

  Future<Map<String, dynamic>> uploadAvatar(File imageFile) async {
    try {
      final response = await _apiService.multipartPost(
        '/perfil/me/avatar/',
        'avatar',
        imageFile,
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'avatar': data['avatar']};
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          response.body,
          fallback: 'No se pudo subir la foto de perfil.',
        ),
      };
    } on SocketException {
      return {
        'success': false,
        'message': 'Sin conexión a internet. Comprueba tu red.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'El servidor no responde. Inténtalo más tarde.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Error inesperado al subir la foto de perfil.',
      };
    }
  }

  Future<List<int>> getUserGustos() async {
    final token = await _apiService.getToken();
    if (token == null) return [];

    try {
      final response = await _apiService.get(
        '/perfil/me/gustos/',
        requiresAuth: true,
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        // Backward/forward compatible parsing:
        // - [1,2,3]
        // - [{"id":1}, {"id":2}]
        if (data.isEmpty) return [];

        if (data.first is int) {
          return data.whereType<int>().toList();
        }

        return data
            .whereType<Map<String, dynamic>>()
            .map((item) => item['id'])
            .whereType<int>()
            .toList();
      }
    } catch (_) {
      return [];
    }

    return [];
  }

  Future<Map<String, dynamic>> updateUserGustos(List<int> categoryIds) async {
    try {
      final response = await _apiService.put('/perfil/me/gustos/', {
        'categoria': categoryIds,
      }, requiresAuth: true);

      if (response.statusCode == 200) {
        return {'success': true};
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          response.body,
          fallback: 'No se pudieron guardar los gustos.',
        ),
      };
    } on SocketException {
      return {
        'success': false,
        'message': 'Sin conexión a internet. Comprueba tu red.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'El servidor no responde. Inténtalo más tarde.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Error inesperado al guardar gustos.',
      };
    }
  }

  String _extractErrorMessage(String body, {required String fallback}) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        if (decoded['detail'] is String) return decoded['detail'] as String;
        if (decoded['error'] is String) return decoded['error'] as String;

        for (final value in decoded.values) {
          if (value is List && value.isNotEmpty) {
            return value.first.toString();
          }
          if (value is String && value.isNotEmpty) {
            return value;
          }
        }
      }
    } catch (_) {
      return fallback;
    }

    return fallback;
  }

  Future<bool> shouldShowGustosOnboarding(int userId) async {
    final seenKey =
        'gustos_onboarding_seen_${_gustosOnboardingVersion}_$userId';
    final seen = await _localStorage.read(key: seenKey);
    if (seen == 'true') return false;
    return true;
  }

  Future<void> markGustosOnboardingSeen(int userId) async {
    await _localStorage.write(
      key: 'gustos_onboarding_seen_${_gustosOnboardingVersion}_$userId',
      value: 'true',
    );
  }

  Future<void> registerFCMToken(String fcmToken) async {
    try {
      final response = await _apiService.post('/notifications/dispositivo/', {
        'registration_id': fcmToken,
        'type': 'android',
      }, requiresAuth: true);
      if (response.statusCode == 201 || response.statusCode == 200) {
        print('FCM Token registrado correctamente en el backend');
      } else {
        print('Error al registrar FCM Token: ${response.statusCode}');
      }
    } catch (e) {
      print('Excepción al registrar FCM Token: $e');
    }
  }
}
