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

  /// Register attendance for a public event.
  /// POST /eventos/asistencias/
  Future<Map<String, dynamic>> registerAttendance(int eventId) async {
    try {
      final response = await _apiService.post('/eventos/asistencias/', {
        'evento': eventId,
      }, requiresAuth: true);

      if (response.statusCode == 201) {
        return {'success': true};
      }

      // 409 = ya registrado
      if (response.statusCode == 409) {
        return {'success': true, 'already_registered': true};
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

  /// Returns whether the user has an active registration for the event.
  /// GET /eventos/asistencias/{eventoId}/
  Future<bool> isAttendanceRegistered(int eventoId) async {
    try {
      final response = await _apiService.get(
        '/eventos/asistencias/$eventoId/',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['status'] == 'registrada';
      }

      return false;
    } catch (_) {
      return false;
    }
  }

  /// Unregister attendance for a public event.
  /// DELETE /eventos/asistencias/{eventoId}/
  Future<Map<String, dynamic>> unregisterAttendance(int eventoId) async {
    try {
      final response = await _apiService.delete(
        '/eventos/asistencias/$eventoId/',
        requiresAuth: true,
      );

      if (response.statusCode == 204) {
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

  /// Add event to Google Calendar.
  /// POST /eventos/{id}/calendario/
  Future<Map<String, dynamic>> addToGoogleCalendar(int eventId) async {
    try {
      final response = await _apiService.post(
        '/eventos/$eventId/calendario/',
        {},
        requiresAuth: true,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        return {
          'success': true,
          'message': data['message'] ?? 'Evento añadido al calendario',
          'calendar_link': data['calendar_link'],
        };
      } else if (response.statusCode == 401 && data['auth_url'] != null) {
        final token = await _apiService.getToken();
        final authUrlPath = data['auth_url'] as String;
        final baseUrlStr = ApiService.baseUrl.replaceAll(
          RegExp(r'/api/?$'),
          '',
        );
        final fullUrl = '$baseUrlStr$authUrlPath?token=$token';
        return {'success': false, 'needs_auth': true, 'auth_url': fullUrl};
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
}
