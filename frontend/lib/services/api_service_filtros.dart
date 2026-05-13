import 'dart:convert';
import 'api_service.dart';
import '../models/event_model.dart';

class ApiServiceFiltros {
  final ApiService _apiService;

  ApiServiceFiltros({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  Map<String, dynamic>? lastPaginationInfo;

  // ── Helpers privados ──────────────────────────────────────────────────

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  void _appendCommonFilters(
    StringBuffer buf, {
    List<int>? categorias,
    String? ciudad,
    String? comarca,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
    double? precioMax,
    bool? esGratuito,
    String? search,
  }) {
    if (categorias != null && categorias.isNotEmpty) {
      for (final catId in categorias) {
        buf.write('categoria=$catId&');
      }
    }
    if (ciudad != null && ciudad.isNotEmpty) {
      buf.write('ciudad=${Uri.encodeComponent(ciudad)}&');
    }
    if (comarca != null && comarca.isNotEmpty) {
      buf.write('comarca=${Uri.encodeComponent(comarca)}&');
    }
    if (fechaDesde != null) {
      buf.write('fecha_desde=${_formatDate(fechaDesde)}&');
    }
    if (fechaHasta != null) {
      buf.write('fecha_hasta=${_formatDate(fechaHasta)}&');
    }
    if (precioMax != null) {
      buf.write('precio_max=$precioMax&');
    }
    if (esGratuito != null) {
      buf.write('es_gratuito=$esGratuito&');
    }
    if (search != null && search.isNotEmpty) {
      buf.write('search=${Uri.encodeComponent(search)}&');
    }
  }

  String _buildEndpoint(String base, StringBuffer buf) {
    String qs = buf.toString();
    if (qs.endsWith('&')) qs = qs.substring(0, qs.length - 1);
    return qs.isEmpty ? base : '$base?$qs';
  }

  // ── API pública ──────────────────────────────────────────────────────

  /// GET /api/categorias/
  Future<List<Map<String, dynamic>>> getCategorias() async {
    try {
      final response = await _apiService.get('/categorias/');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic> && decoded.containsKey('results')) {
          return List<Map<String, dynamic>>.from(decoded['results']);
        } else if (decoded is List) {
          return List<Map<String, dynamic>>.from(decoded);
        }
        return [];
      } else {
        throw Exception('Failed to load categories: ${response.statusCode}');
      }
    } catch (e) {
      return [];
    }
  }

  /// GET /api/eventos/mapa/  — datos mínimos para pines del mapa.
  /// Acepta bounding box (lat_min/max, lon_min/max) + todos los filtros estándar.
  Future<List<EventModel>> getMapEvents({
    double? latMin,
    double? latMax,
    double? lonMin,
    double? lonMax,
    List<int>? categorias,
    String? ciudad,
    String? comarca,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
    double? precioMax,
    bool? esGratuito,
    String? search,
  }) async {
    final buf = StringBuffer();
    if (latMin != null && latMax != null && lonMin != null && lonMax != null) {
      buf.write(
        'lat_min=$latMin&lat_max=$latMax&lon_min=$lonMin&lon_max=$lonMax&',
      );
    }
    _appendCommonFilters(
      buf,
      categorias: categorias,
      ciudad: ciudad,
      comarca: comarca,
      fechaDesde: fechaDesde,
      fechaHasta: fechaHasta,
      precioMax: precioMax,
      esGratuito: esGratuito,
      search: search,
    );
    final endpoint = _buildEndpoint('/eventos/mapa/', buf);

    try {
      final response = await _apiService.get(endpoint);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final List<dynamic> data = decoded is List
            ? decoded
            : (decoded is Map && decoded.containsKey('results')
                  ? decoded['results'] as List<dynamic>
                  : []);
        return data
            .map((e) => EventModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      throw Exception('Map events error: ${response.statusCode}');
    } catch (e) {
      return [];
    }
  }

  /// GET /api/eventos/  — lista paginada con todos los filtros.
  Future<List<EventModel>> getFilteredEvents({
    List<int>? categorias,
    String? ciudad,
    String? comarca,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
    double? precioMax,
    bool? esGratuito,
    String? search,
  }) async {
    // Determine base URL depending on platform or environment
    // ApiService handles the host, we just append endpoint + parameters

    final buf = StringBuffer();
    _appendCommonFilters(
      buf,
      categorias: categorias,
      ciudad: ciudad,
      comarca: comarca,
      fechaDesde: fechaDesde,
      fechaHasta: fechaHasta,
      precioMax: precioMax,
      esGratuito: esGratuito,
      search: search,
    );
    final endpoint = _buildEndpoint('/eventos/', buf);

    try {
      final response = await _apiService.get(endpoint, requiresAuth: true);

      if (response.statusCode == 200) {
        // Backend returns either a list directly, or a paginated object {"results": [...]}
        // We handle both common Django cases here
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));

        List<dynamic> eventsJson;
        if (decoded is Map<String, dynamic> && decoded.containsKey('results')) {
          lastPaginationInfo = {
            'next': decoded['next'],
            'count': decoded['count'],
            'previous': decoded['previous'],
          };
          eventsJson = decoded['results'];
        } else if (decoded is List) {
          lastPaginationInfo = null;
          eventsJson = decoded;
        } else {
          lastPaginationInfo = null;
          eventsJson = [];
        }

        return eventsJson.map((json) => _parseEvent(json)).toList();
      } else {
        throw Exception('Failed to load events: ${response.statusCode}');
      }
    } catch (e) {
      return []; // Return empty list rather than breaking if backend is down
    }
  }

  EventModel _parseEvent(Map<String, dynamic> json) {
    return EventModel.fromJson(json);
  }
}
