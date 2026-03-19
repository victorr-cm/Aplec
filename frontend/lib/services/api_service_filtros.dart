import 'dart:convert';
import 'api_service.dart';
import '../models/event_model.dart';

class ApiServiceFiltros {
  final ApiService _apiService = ApiService();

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

    try {
      final response = await _apiService.get(endpoint, requiresAuth: true);

      if (response.statusCode == 200) {
        // Backend returns either a list directly, or a paginated object {"results": [...]}
        // We handle both common Django cases here
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));

        List<dynamic> eventsJson;
        if (decoded is Map<String, dynamic> && decoded.containsKey('results')) {
          eventsJson = decoded['results'];
        } else if (decoded is List) {
          eventsJson = decoded;
        } else {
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

  // Helper to parse backend Django model into Flutter EventModel
  EventModel _parseEvent(Map<String, dynamic> json) {
    // Assuming backend returns fields like 'id', 'titulo', 'fecha_inicio', 'imagen', 'ubicacion' -> ciudad
    // and 'precio_entrada'.

    return EventModel(
      id: json['id']?.toString() ?? '',
      title: json['titulo'] ?? json['title'] ?? 'Evento sin título',
      date: _formatDate(json['fecha_inicio'] ?? json['date'] ?? ''),
      imageUrl:
          json['imagen'] ??
          json['imageUrl'] ??
          'https://via.placeholder.com/150',
      location: _extractLocation(json['ubicacion'] ?? json['location']),
      category: _extractCategory(json['categorias']),
      latitude: json['latitud'] != null
          ? double.tryParse(json['latitud'].toString())
          : null,
      longitude: json['longitud'] != null
          ? double.tryParse(json['longitud'].toString())
          : null,
    );
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return dateStr;
    }
  }

  String _extractLocation(dynamic locationData) {
    if (locationData is String) return locationData;
    if (locationData is Map<String, dynamic>) {
      return locationData['ciudad'] ??
          locationData['comarca'] ??
          'Sin ubicación';
    }
    return '';
  }

  String _extractCategory(dynamic catData) {
    if (catData is String) return catData;
    if (catData is List && catData.isNotEmpty) {
      final firstCat = catData.first;
      if (firstCat is Map<String, dynamic>) {
        return firstCat['nombre'] ?? '';
      }
      return firstCat.toString();
    }
    return '';
  }
}
