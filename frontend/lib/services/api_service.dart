import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  // Use 10.0.2.2 for Android Emulator, localhost for iOS/Web
  static final String baseUrl = Platform.isAndroid
      ? 'http://10.0.2.2:8001/api'
      : 'http://localhost:8001/api';

  final _storage = const FlutterSecureStorage();

  Future<String?> getToken() async {
    return await _storage.read(key: 'access_token');
  }

  Future<String?> getRefreshToken() async {
    return await _storage.read(key: 'refresh_token');
  }

  Future<void> saveTokens({
    required String access,
    required String refresh,
  }) async {
    await _storage.write(key: 'access_token', value: access);
    await _storage.write(key: 'refresh_token', value: refresh);
  }

  Future<void> clearTokens() async {
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
  }

  Future<Map<String, String>> getHeaders({bool requiresAuth = true}) async {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (requiresAuth) {
      final token = await getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  // Generic POST Request
  Future<http.Response> post(
    String endpoint,
    Map<String, dynamic> body, {
    bool requiresAuth = true,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await getHeaders(requiresAuth: requiresAuth);

    print('DEBUG [API POST]: $url');
    print('DEBUG [Headers]: $headers');
    print('DEBUG [Body]: ${jsonEncode(body)}');

    try {
      final response = await http
          .post(url, headers: headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 10));

      print('DEBUG [Response Status]: ${response.statusCode}');
      print('DEBUG [Response Body]: ${response.body}');

      return response;
    } on SocketException catch (e) {
      print('DEBUG [CONNECTION ERROR]: SocketException - ${e.message}');
      rethrow;
    } on TimeoutException catch (e) {
      print('DEBUG [CONNECTION ERROR]: TimeoutException - ${e.message}');
      rethrow;
    } catch (e) {
      print('DEBUG [ERROR]: $e');
      rethrow;
    }
  }

  // Generic GET Request
  Future<http.Response> get(String endpoint, {bool requiresAuth = true}) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await getHeaders(requiresAuth: requiresAuth);

    print('DEBUG [API GET]: $url');

    try {
      final response = await http
          .get(url, headers: headers)
          .timeout(const Duration(seconds: 10));

      print('DEBUG [Response Status]: ${response.statusCode}');
      print('DEBUG [Response Body]: ${response.body}');

      return response;
    } on SocketException catch (e) {
      print('DEBUG [CONNECTION ERROR]: SocketException - ${e.message}');
      rethrow;
    } on TimeoutException catch (e) {
      print('DEBUG [CONNECTION ERROR]: TimeoutException - ${e.message}');
      rethrow;
    } catch (e) {
      print('DEBUG [ERROR]: $e');
      rethrow;
    }
  }
}
