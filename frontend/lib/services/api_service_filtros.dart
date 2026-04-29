import 'dart:convert';
import 'api_service.dart';
import '../models/event_model.dart';

class ApiServiceFiltros {
  final ApiService _apiService;

  ApiServiceFiltros({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  Map<String, dynamic>? lastPaginationInfo;

  /// Fetches the dynamically available categories from the backend.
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

  /// Fetches events from the backend with optional filters.
  /// Uses query parameters to filter by category, city, date, price, etc.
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

    // We construct the query string manually or via Uri
    final uriBuilder = StringBuffer('/eventos/?');

    if (categorias != null && categorias.isNotEmpty) {
      for (final catId in categorias) {
        uriBuilder.write('categoria=$catId&');
      }
    }
    if (ciudad != null && ciudad.isNotEmpty) {
      uriBuilder.write('ciudad=${Uri.encodeComponent(ciudad)}&');
    }
    if (comarca != null && comarca.isNotEmpty) {
      uriBuilder.write('comarca=${Uri.encodeComponent(comarca)}&');
    }
    if (fechaDesde != null) {
      final dateStr =
          '${fechaDesde.year}-${fechaDesde.month.toString().padLeft(2, '0')}-${fechaDesde.day.toString().padLeft(2, '0')}';
      uriBuilder.write('fecha_desde=$dateStr&');
    }
    if (fechaHasta != null) {
      final dateStr =
          '${fechaHasta.year}-${fechaHasta.month.toString().padLeft(2, '0')}-${fechaHasta.day.toString().padLeft(2, '0')}';
      uriBuilder.write('fecha_hasta=$dateStr&');
    }
    if (precioMax != null) {
      uriBuilder.write('precio_max=$precioMax&');
    }
    if (esGratuito != null) {
      uriBuilder.write('&es_gratuito=$esGratuito');
    }

    if (search != null && search.isNotEmpty) {
      uriBuilder.write('&search=${Uri.encodeComponent(search)}');
    }

    String endpoint = uriBuilder.toString();
    if (endpoint.endsWith('&') || endpoint.endsWith('?')) {
      endpoint = endpoint.substring(0, endpoint.length - 1);
    }
    if (!endpoint.contains('?') && !endpoint.endsWith('/')) {
      endpoint += '/';
    }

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
