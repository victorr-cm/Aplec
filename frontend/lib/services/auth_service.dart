import 'dart:convert';
import '../models/user_model.dart';
import 'api_service.dart';

class AuthService {
  final ApiService _apiService = ApiService();

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _apiService.post(
      '/auth/login/',
      {
        'email': email,
        'password': password,
      },
      requiresAuth: false,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      await _apiService.saveTokens(
        access: data['access'],
        refresh: data['refresh'],
      );
      
      return {
        'success': true,
        'user': UserModel.fromJson(data['user']),
      };
    } else {
      final error = jsonDecode(response.body);
      return {
        'success': false,
        'message': error['detail'] ?? 'Error de autenticación',
      };
    }
  }

  Future<Map<String, dynamic>> register(String username, String email, String password) async {
    final response = await _apiService.post(
      '/auth/register/',
      {
        'username': username,
        'email': email,
        'password': password,
      },
      requiresAuth: false,
    );

    if (response.statusCode == 201) {
       // Registration successful, now login to get tokens
       return await login(email, password);
    } else {
       final error = jsonDecode(response.body);
       String message = 'Error en el registro';
       if(error is Map && error.isNotEmpty) {
           message = error.values.first.toString();
           // remove brackets if it's a list
           message = message.replaceAll('[', '').replaceAll(']', '');
       }

       return {
        'success': false,
        'message': message,
      };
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
