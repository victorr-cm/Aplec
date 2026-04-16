import 'dart:convert';

import 'api_service.dart';

class PrivateEventService {
  final ApiService _apiService;

  PrivateEventService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  Future<Map<String, dynamic>> createPrivateEvent({
    required String titulo,
    required DateTime fechaInicio,
    required double lat,
    required double lon,
    String descripcion = '',
    DateTime? fechaFin,
    int maxParticipantes = 1,
  }) async {
    final payload = <String, dynamic>{
      'titulo': titulo,
      'descripcion': descripcion,
      'fecha_inicio': _toYmd(fechaInicio),
      'ubicacion_lat': lat.toStringAsFixed(6),
      'ubicacion_lon': lon.toStringAsFixed(6),
      'max_participantes': maxParticipantes,
    };

    if (fechaFin != null) {
      payload['fecha_fin'] = _toYmd(fechaFin);
    }

    final response = await _apiService.post(
      '/eventos-privados/',
      payload,
      requiresAuth: true,
    );

    if (response.statusCode == 201) {
      final body = response.body.isNotEmpty
          ? jsonDecode(response.body)
          : <String, dynamic>{};
      return {'success': true, 'data': body};
    }

    return {
      'success': false,
      'statusCode': response.statusCode,
      'message': _extractError(response.body),
    };
  }

  Future<List<Map<String, dynamic>>> getMyEvents() async {
    final response = await _apiService.get(
      '/eventos/mis-eventos/',
      requiresAuth: true,
    );

    if (response.statusCode != 200) {
      throw Exception(_extractError(response.body));
    }

    final decoded = response.body.isNotEmpty
        ? jsonDecode(response.body)
        : <String, dynamic>{};

    final results = _extractListFromResponse(decoded);
    return results.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<Map<String, dynamic>> getEventDetail(int eventId) async {
    final response = await _apiService.get(
      '/eventos/$eventId/',
      requiresAuth: true,
    );

    if (response.statusCode != 200) {
      throw Exception(_extractError(response.body));
    }

    final decoded = response.body.isNotEmpty
        ? jsonDecode(response.body)
        : <String, dynamic>{};
    return Map<String, dynamic>.from(decoded as Map);
  }

  Future<Map<String, dynamic>> updatePrivateEvent({
    required int eventId,
    required String titulo,
    required DateTime fechaInicio,
    String descripcion = '',
    DateTime? fechaFin,
    int? maxParticipantes,
  }) async {
    final payload = <String, dynamic>{
      'titulo': titulo,
      'descripcion': descripcion,
      'fecha_inicio': _toYmd(fechaInicio),
    };

    if (fechaFin != null) {
      payload['fecha_fin'] = _toYmd(fechaFin);
    }
    if (maxParticipantes != null) {
      payload['max_participantes'] = maxParticipantes;
    }

    final response = await _apiService.put(
      '/eventos-privados/$eventId/',
      payload,
      requiresAuth: true,
    );

    if (response.statusCode == 200) {
      return {'success': true};
    }

    return {
      'success': false,
      'statusCode': response.statusCode,
      'message': _extractError(response.body),
    };
  }

  Future<List<Map<String, dynamic>>> getReceivedRequests(
    int eventoUsuarioId,
  ) async {
    final response = await _apiService.get(
      '/eventos-privados/$eventoUsuarioId/solicitudes/recibidas/',
      requiresAuth: true,
    );

    if (response.statusCode != 200) {
      throw Exception(_extractError(response.body));
    }

    final decoded = response.body.isNotEmpty
        ? jsonDecode(response.body)
        : <String, dynamic>{};
    final results = _extractListFromResponse(decoded);
    return results.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<Map<String, dynamic>> respondToRequest({
    required int eventoUsuarioId,
    required int solicitudId,
    required String estado,
  }) async {
    final response = await _apiService.put(
      '/eventos-privados/$eventoUsuarioId/solicitudes/$solicitudId/responder/',
      {'estado': estado},
      requiresAuth: true,
    );

    if (response.statusCode == 200) {
      return {'success': true};
    }

    return {
      'success': false,
      'statusCode': response.statusCode,
      'message': _extractError(response.body),
    };
  }

  String _toYmd(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _extractError(String rawBody) {
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is Map<String, dynamic>) {
        if (decoded['detail'] is String) return decoded['detail'] as String;
        if (decoded['error'] is String) return decoded['error'] as String;

        for (final entry in decoded.entries) {
          final value = entry.value;
          if (value is List && value.isNotEmpty) {
            return value.first.toString();
          }
          if (value is String && value.isNotEmpty) {
            return value;
          }
        }
      }
    } catch (_) {
      return 'No se pudo crear el evento privado.';
    }

    return 'No se pudo crear el evento privado.';
  }

  List<dynamic> _extractListFromResponse(dynamic decoded) {
    if (decoded is List) {
      return decoded;
    }

    if (decoded is Map<String, dynamic>) {
      final results = decoded['results'];
      if (results is List) {
        return results;
      }
    }

    return const [];
  }
}
