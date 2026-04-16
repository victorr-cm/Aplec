import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/event_model.dart';
import '../services/api_service.dart';
import '../services/api_service_filtros.dart';

class EventProvider extends ChangeNotifier {
  final ApiService _apiService;
  final ApiServiceFiltros _filtrosService;

  final List<EventModel> _eventsToday = [];
  final List<EventModel> _eventsWeekly = [];
  final List<EventModel> _mapEvents = [];
  bool _isLoading = false;
  String? _error;

  EventProvider({ApiService? apiService, ApiServiceFiltros? filtrosService})
    : _apiService = apiService ?? ApiService(),
      _filtrosService = filtrosService ?? ApiServiceFiltros();

  List<EventModel> get eventsToday => _eventsToday;
  List<EventModel> get eventsWeekly => _eventsWeekly;
  List<EventModel> get mapEvents => _mapEvents;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadEvents({
    List<int>? categorias,
    String? ciudad,
    String? comarca,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
    double? precioMax,
    bool? esGratuito,
    String? search,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (kDebugMode) {
        debugPrint('API REQUEST (Home): GET /eventos/');
      }
      final realEvents = await _filtrosService.getFilteredEvents(
        categorias: categorias,
        ciudad: ciudad,
        comarca: comarca,
        fechaDesde: fechaDesde,
        fechaHasta: fechaHasta,
        precioMax: precioMax,
        esGratuito: esGratuito,
        search: search,
      );
      if (kDebugMode) {
        debugPrint('API RESPONSE (Home): ${realEvents.length} events found.');
      }

      _eventsToday.clear();
      _eventsWeekly.clear();

      if (realEvents.isNotEmpty) {
        // Simple logic to distribute: first 3 to "Today", rest to "Weekly"
        // In a real app, this should be based on the actual date.
        if (realEvents.length > 3) {
          _eventsToday.addAll(realEvents.take(3));
          _eventsWeekly.addAll(realEvents.skip(3));
        } else {
          _eventsToday.addAll(realEvents);
        }
      } else {
        // Fallback to dummy data ONLY if no real events are found in DB
        // so the UI doesn't look empty during development
        _eventsWeekly.addAll([
          const EventModel(
            id: 'dummy1',
            title: 'Evento de Prueba (DB vacía)',
            date: 'Hoy',
            imageUrl:
                'https://images.unsplash.com/photo-1540575861501-7ad05823c23d',
            location: 'Barcelona',
            category: 'Cultura',
          ),
          const EventModel(
            id: 'dummy2',
            title: 'Otro Evento Mock',
            date: 'Próximamente',
            imageUrl:
                'https://images.unsplash.com/photo-1501281668745-f7f57925c3b4',
            location: 'Lleida',
            category: 'Música',
          ),
        ]);
      }
    } catch (e) {
      _error = "Error al cargar los eventos: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMapEvents({
    double? latMin,
    double? latMax,
    double? lonMin,
    double? lonMax,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      String queryParams = "";
      if (latMin != null &&
          latMax != null &&
          lonMin != null &&
          lonMax != null) {
        queryParams =
            "?lat_min=$latMin&lat_max=$latMax&lon_min=$lonMin&lon_max=$lonMax";
      }

      if (kDebugMode) {
        debugPrint('API REQUEST: GET /eventos/mapa/$queryParams');
      }
      final response = await _apiService.get('/eventos/mapa/$queryParams');
      if (kDebugMode) {
        debugPrint('API RESPONSE STATUS: ${response.statusCode}');
        debugPrint('API RESPONSE BODY: ${response.body}');
      }

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        _mapEvents.clear();
        _mapEvents.addAll(data.map((e) => EventModel.fromJson(e)).toList());
      } else {
        _error = "Error al cargar los eventos del mapa";
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('API ERROR: $e');
      }
      _error = "Error al cargar los eventos: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<EventModel?> getEventById(String id) async {
    try {
      final response = await _apiService.get('/eventos/$id/');
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return EventModel.fromJson(data);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error fetching event $id: $e');
      }
    }
    return null;
  }
}
