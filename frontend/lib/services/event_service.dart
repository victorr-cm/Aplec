import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'api_service.dart';

class EventService {
  static final EventService _instance = EventService._internal();

  factory EventService() {
    return _instance;
  }

  EventService._internal() : _apiService = ApiService();

  @visibleForTesting
  EventService.forTesting(this._apiService);

  final ApiService _apiService;

  /// Send a request to join a private event.
  /// POST /eventos-privados/{id}/solicitar/
  Future<Map<String, dynamic>> requestAccess(int eventId) async {
    try {
      final response = await _apiService.post(
        '/eventos-privados/$eventId/solicitar/',
        {},
        requiresAuth: true,
      );

      if (response.statusCode == 201) {
        return {'success': true};
      }

      return {'success': false, 'message': _extractError(response.body)};
    } on SocketException {
      return {'success': false, 'message': 'Sin conexión a internet.'};
    } on TimeoutException {
      return {
        'success': false,
        'message': 'La solicitud tardó demasiado. Intenta nuevamente.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error desconocido: ${e.toString()}',
      };
    }
  }

  String _extractError(String body) {
    try {
      final data = jsonDecode(body);
      if (data is Map) {
        if (data.containsKey('detail')) {
          return data['detail'] ?? 'Error desconocido';
        }
        if (data.containsKey('error')) {
          return data['error'] ?? 'Error desconocido';
        }
      }
    } catch (e) {
      // Silently fail and use fallback
    }
    return 'No se pudo enviar la solicitud.';
  }
}
