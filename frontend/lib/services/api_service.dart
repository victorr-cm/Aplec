import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiService {
  // Se configura vía frontend/.env -> API_BASE_URL
  // Ejemplos:
  // - Emulador Android: http://10.0.2.2:8001/api
  // - Emulador + adb reverse: http://127.0.0.1:8001/api
  // - Móvil físico (misma WiFi): http://<IP_DE_TU_MAC/PC>:8001/api
  static String get baseUrl =>
      dotenv.env['API_BASE_URL']?.trim().isNotEmpty == true
      ? dotenv.env['API_BASE_URL']!.trim()
      : 'http://10.0.2.2:8001/api';

  final _storage = const FlutterSecureStorage();
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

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

    try {
      final response = await _client
          .post(url, headers: headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 10));

      return response;
    } on SocketException catch (_) {
      rethrow;
    } on TimeoutException catch (_) {
      rethrow;
    } catch (_) {
      rethrow;
    }
  }

  // Generic GET Request
  Future<http.Response> get(String endpoint, {bool requiresAuth = true}) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await getHeaders(requiresAuth: requiresAuth);

    try {
      final response = await _client
          .get(url, headers: headers)
          .timeout(const Duration(seconds: 10));

      return response;
    } on SocketException catch (_) {
      rethrow;
    } on TimeoutException catch (_) {
      rethrow;
    } catch (_) {
      rethrow;
    }
  }

  // Generic PUT Request
  Future<http.Response> put(
    String endpoint,
    Map<String, dynamic> body, {
    bool requiresAuth = true,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await getHeaders(requiresAuth: requiresAuth);

    try {
      final response = await _client
          .put(url, headers: headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 10));

      return response;
    } on SocketException catch (_) {
      rethrow;
    } on TimeoutException catch (_) {
      rethrow;
    } catch (_) {
      rethrow;
    }
  }

  // Generic PATCH Request
  Future<http.Response> patch(
    String endpoint,
    Map<String, dynamic> body, {
    bool requiresAuth = true,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await getHeaders(requiresAuth: requiresAuth);

    try {
      final response = await _client
          .patch(url, headers: headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 10));

      return response;
    } on SocketException catch (_) {
      rethrow;
    } on TimeoutException catch (_) {
      rethrow;
    } catch (_) {
      rethrow;
    }
  }

  // Generic DELETE Request
  Future<http.Response> delete(
    String endpoint, {
    bool requiresAuth = true,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await getHeaders(requiresAuth: requiresAuth);

    try {
      final response = await _client
          .delete(url, headers: headers)
          .timeout(const Duration(seconds: 10));

      return response;
    } on SocketException catch (_) {
      rethrow;
    } on TimeoutException catch (_) {
      rethrow;
    } catch (_) {
      rethrow;
    }
  }

  Future<http.Response> postMultipart(
    String endpoint,
    Map<String, String> fields, {
    String? filePath,
    String fileFieldName = 'imagen',
    List<MapEntry<String, String>> extraFields = const [],
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final token = await getToken();
    final request = http.MultipartRequest('POST', url)..fields.addAll(fields);
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    for (final entry in extraFields) {
      request.files.add(http.MultipartFile.fromString(entry.key, entry.value));
    }
    if (filePath != null) {
      request.files.add(
        await http.MultipartFile.fromPath(fileFieldName, filePath),
      );
    }
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
      return http.Response.fromStream(streamed);
    } on SocketException catch (_) {
      rethrow;
    } on TimeoutException catch (_) {
      rethrow;
    } catch (_) {
      rethrow;
    }
  }

  Future<http.Response> putMultipart(
    String endpoint,
    Map<String, String> fields, {
    String? filePath,
    String fileFieldName = 'imagen',
    List<MapEntry<String, String>> extraFields = const [],
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final token = await getToken();
    final request = http.MultipartRequest('PUT', url)..fields.addAll(fields);
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    for (final entry in extraFields) {
      request.files.add(http.MultipartFile.fromString(entry.key, entry.value));
    }
    if (filePath != null) {
      request.files.add(
        await http.MultipartFile.fromPath(fileFieldName, filePath),
      );
    }
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
      return http.Response.fromStream(streamed);
    } on SocketException catch (_) {
      rethrow;
    } on TimeoutException catch (_) {
      rethrow;
    } catch (_) {
      rethrow;
    }
  }

  // Generic Multipart POST Request
  Future<http.Response> multipartPost(
    String endpoint,
    String fileKey,
    File file, {
    Map<String, String>? fields,
    bool requiresAuth = true,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final request = http.MultipartRequest('POST', url);

    if (requiresAuth) {
      final token = await getToken();
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
    }
    request.headers['Accept'] = 'application/json';

    if (fields != null) {
      request.fields.addAll(fields);
    }

    request.files.add(await http.MultipartFile.fromPath(fileKey, file.path));

    try {
      final streamedResponse = await _client
          .send(request)
          .timeout(const Duration(seconds: 15));
      return await http.Response.fromStream(streamedResponse);
    } on SocketException catch (_) {
      rethrow;
    } on TimeoutException catch (_) {
      rethrow;
    } catch (_) {
      rethrow;
    }
  }
}
