import 'dart:convert';

import 'api_service.dart';

class PrivateEventService {
  final ApiService _apiService;

  PrivateEventService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  Future<Map<String, dynamic>> createPrivateEvent({
    required String titulo,
    required DateTime fechaInicio,
    required String direccion,
    required String municipio,
    required String codigoPostal,
    required String provincia,
    double? lat,
    double? lon,
    String descripcion = '',
    DateTime? fechaFin,
    int maxParticipantes = 1,
    String? imagePath,
    List<int>? categoriaIds,
  }) async {
    final fields = <String, String>{
      'titulo': titulo,
      'descripcion': descripcion,
      'fecha_inicio': _toYmd(fechaInicio),
      'direccion': direccion,
      'municipio': municipio,
      'codigo_postal': codigoPostal,
      'provincia': provincia,
      'max_participantes': maxParticipantes.toString(),
    };

    if (fechaFin != null) {
      fields['fecha_fin'] = _toYmd(fechaFin);
    }
    if (lat != null) {
      fields['ubicacion_lat'] = lat.toStringAsFixed(6);
    }
    if (lon != null) {
      fields['ubicacion_lon'] = lon.toStringAsFixed(6);
    }

    final categoriaFields = (categoriaIds ?? [])
        .map((id) => MapEntry('categorias', id.toString()))
        .toList();

    final response = await _apiService.postMultipart(
      '/eventos-privados/',
      fields,
      filePath: imagePath,
      extraFields: categoriaFields,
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
    required String direccion,
    required String municipio,
    required String codigoPostal,
    required String provincia,
    double? lat,
    double? lon,
    String descripcion = '',
    DateTime? fechaFin,
    int? maxParticipantes,
    String? imagePath,
    List<int>? categoriaIds,
  }) async {
    final fields = <String, String>{
      'titulo': titulo,
      'descripcion': descripcion,
      'fecha_inicio': _toYmd(fechaInicio),
      'direccion': direccion,
      'municipio': municipio,
      'codigo_postal': codigoPostal,
      'provincia': provincia,
    };

    if (fechaFin != null) {
      fields['fecha_fin'] = _toYmd(fechaFin);
    }
    if (maxParticipantes != null) {
      fields['max_participantes'] = maxParticipantes.toString();
    }
    if (lat != null) {
      fields['ubicacion_lat'] = lat.toStringAsFixed(6);
    }
    if (lon != null) {
      fields['ubicacion_lon'] = lon.toStringAsFixed(6);
    }

    final categoriaFields = (categoriaIds ?? [])
        .map((id) => MapEntry('categorias', id.toString()))
        .toList();

    final response = await _apiService.putMultipart(
      '/eventos-privados/$eventId/',
      fields,
      filePath: imagePath,
      extraFields: categoriaFields,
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

  Future<Map<String, dynamic>> deletePrivateEvent(int eventId) async {
    final response = await _apiService.delete(
      '/eventos-privados/$eventId/eliminar/',
      requiresAuth: true,
    );

    if (response.statusCode == 204) {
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

  Future<List<Map<String, dynamic>>> getParticipants(
    int eventoUsuarioId,
  ) async {
    final response = await _apiService.get(
      '/eventos-privados/$eventoUsuarioId/solicitudes/participantes/',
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

  Future<Map<String, dynamic>> cancelParticipant({
    required int eventoUsuarioId,
    required int solicitudId,
  }) async {
    final response = await _apiService.delete(
      '/eventos-privados/$eventoUsuarioId/participantes/$solicitudId/',
      requiresAuth: true,
    );
    if (response.statusCode == 204) return {'success': true};
    return {
      'success': false,
      'statusCode': response.statusCode,
      'message': _extractError(response.body),
    };
  }

  Future<Map<String, dynamic>> validateQr({
    required int eventoId,
    required String token,
  }) async {
    final response = await _apiService.post(
      '/eventos-privados/$eventoId/validar-qr/',
      {'token': token},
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
