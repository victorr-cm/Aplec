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
          return data['detail']?.toString() ?? 'Error desconocido';
        }
        if (data.containsKey('error')) {
          return data['error']?.toString() ?? 'Error desconocido';
        }
        final errors = <String>[];
        data.forEach((key, val) {
          if (val is List) {
            errors.add(val.join(', '));
          } else {
            errors.add(val.toString());
          }
        });
        if (errors.isNotEmpty) {
          return errors.join('\n');
        }
      } else if (data is List) {
        return data.join(', ');
      } else if (data is String) {
        return data;
      }
    } catch (e) {
      // Silently fail and use fallback
    }
    return 'No se pudo enviar la solicitud.';
  }

  /// Check if user is attending an event.
  /// GET /eventos/asistencias/{eventId}/
  Future<bool> isAttending(int eventId) async {
    try {
      final response = await _apiService.get(
        '/eventos/asistencias/$eventId/',
        requiresAuth: true,
      );
      if (response.statusCode == 200) {
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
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
        return {
          'success': false,
          'message': 'Ya asistirás a este evento',
          'already_registered': true,
        };
      }

      if (response.statusCode == 400) {
        final errorMsg = _extractError(response.body);
        if (errorMsg.contains('unique') ||
            errorMsg.contains('conjunto único') ||
            errorMsg.contains('ya asistirás') ||
            errorMsg.contains('asistencia')) {
          return {
            'success': false,
            'message': 'Ya asistirás a este evento',
            'already_registered': true,
          };
        }
        return {'success': false, 'message': errorMsg};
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

  /// Returns the attendance status string ("registrada" / "completada") for the
  /// current user and [eventId], or null if the user is not attending.
  /// GET /eventos/asistencias/{eventId}/
  Future<String?> getAttendanceStatus(int eventId) async {
    try {
      final response = await _apiService.get(
        '/eventos/asistencias/$eventId/',
        requiresAuth: true,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['status'] as String?;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// GPS check-in for public events.
  /// POST /eventos/{eventId}/attendance/checkin/
  /// Sends the user's [latitude] and [longitude] to the backend, which
  /// validates proximity (≤ 500 m) and the event's time window (± 1 day).
  /// Returns {"success": true} on success, {"success": true, "already_confirmed": true}
  /// if already validated, or {"success": false, "message": "..."} on error.
  Future<Map<String, dynamic>> confirmAttendanceGPS({
    required int eventId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await _apiService.post(
        '/eventos/$eventId/attendance/checkin/',
        {'latitude': latitude, 'longitude': longitude},
        requiresAuth: true,
      );
      if (response.statusCode == 200) {
        return {'success': true};
      }
      if (response.statusCode == 409) {
        // "Ya has validado tu asistencia." — treat as success
        return {'success': true, 'already_confirmed': true};
      }
      return {'success': false, 'message': _extractError(response.body)};
    } on SocketException {
      return {'success': false, 'message': 'Sin connexió a internet.'};
    } on TimeoutException {
      return {
        'success': false,
        'message': 'La sol·licitud ha tardat massa. Intenta-ho de nou.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: ${e.toString()}'};
    }
  }
}
