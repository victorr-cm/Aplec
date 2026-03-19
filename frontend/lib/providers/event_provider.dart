import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/event_model.dart';
<<<<<<< HEAD
import '../services/api_service.dart';
=======
import '../services/api_service_filtros.dart';
>>>>>>> a039a6c8a1deebf048ac28f337f5330e0df33b65

class EventProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final List<EventModel> _eventsToday = [];
  final List<EventModel> _eventsWeekly = [];
  final List<EventModel> _mapEvents = [];
  bool _isLoading = false;
  String? _error;

  List<EventModel> get eventsToday => _eventsToday;
  List<EventModel> get eventsWeekly => _eventsWeekly;
  List<EventModel> get mapEvents => _mapEvents;
  bool get isLoading => _isLoading;
  String? get error => _error;

  final ApiServiceFiltros _filtrosService = ApiServiceFiltros();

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
      // Simulando latencia de red para mostrar el estado LOADING
      await Future.delayed(const Duration(seconds: 1));

      final dummyEvents = [
        const EventModel(
          id: '1',
          title: 'Festa Major de Gràcia',
          date: '17 de mayo',
          imageUrl:
              'https://images.unsplash.com/photo-1533174072545-7a4b6ad7a6c3',
          location:
              'Vila de Gràcia', // not exact city, but we can match Barcelona or ignore for now
          category: 'Tradicional',
          latitude: 41.4026,
          longitude: 2.1568,
        ),
        const EventModel(
          id: '2',
          title: 'Concert al Palau',
          date: '17 de mayo',
          imageUrl:
              'https://images.unsplash.com/photo-1501281668745-f7f57925c3b4',
          location: 'Eixample',
          category: 'Música',
          latitude: 41.3888,
          longitude: 2.1753,
        ),
        const EventModel(
          id: '3',
          title: 'Teatre de Barri',
          date: '19 de mayo',
          imageUrl:
              'https://www.fib.upc.edu/sites/fib/files/images/fib/edifici-b6-principal-2020-700x300.png',
          location: 'Sants',
          category: 'Teatro',
          latitude: 41.3759,
          longitude: 2.1359,
        ),
        const EventModel(
          id: '4',
          title: 'Fira Gastronòmica',
          date: '20 de mayo',
          imageUrl:
              'https://images.unsplash.com/photo-1506377247377-2a5b3b0ec7ec',
          location: 'Born',
          category: 'Divulgación',
          latitude: 41.3854,
          longitude: 2.1818,
        ),
      ];

      // Local filter logic for dummy data
      final filteredDummyEvents = dummyEvents.where((e) {
        // 1. Category check
        if (categorias != null && categorias.isNotEmpty) {
          int catId;
          if (e.category == 'Música') {
            catId = 1;
          } else if (e.category == 'Teatro') {
            catId = 2;
          } else if (e.category == 'Museos/Arte') {
            catId = 3;
          } else if (e.category == 'Literatura') {
            catId = 4;
          } else if (e.category == 'Tradicional' ||
              e.category == 'Territori i tradicions') {
            catId = 5;
          } else {
            catId = 6; // Default or other category
          }

          if (!categorias.contains(catId)) return false;
        }

        // 2. City check (simple substring)
        if (ciudad != null && ciudad.isNotEmpty) {
          // Note: our dummy locations are neighborhoods, real API uses city.
          // We'll just do a loose substring check for demonstration.
          if (!e.location.toLowerCase().contains(ciudad.toLowerCase()) &&
              ciudad.toLowerCase() != 'barcelona') {
            // Assuming dummy are all bcn
            return false;
          }
        }

        // 3. Price check
        // Dummy data doesn't have price field yet, so we'll pretend they are all free.
        if (esGratuito != null && esGratuito == false) {
          // Si el usuario quiere eventos "De pago", ocultamos los dummies ya que son "Gratis"
          return false;
        }

        // 4. Search check (title and location)
        if (search != null && search.isNotEmpty) {
          final query = search.toLowerCase();
          final titleMatches = e.title.toLowerCase().contains(query);
          final locationMatches = e.location.toLowerCase().contains(query);
          if (!titleMatches && !locationMatches) return false;
        }

        return true;
      }).toList();

      _eventsToday.clear(); // Clear any previous dummy data for today
      _eventsWeekly.clear(); // Clear any previous dummy data for weekly
      _eventsWeekly.addAll(filteredDummyEvents);

      // Fetch real events from Backend API
      try {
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

        // Append real events to our dummy data
        if (realEvents.isNotEmpty) {
          _eventsWeekly.addAll(realEvents);
        }
      } catch (e) {
        // We don't fail the whole load if only real events fail
        // because the user explicitly wants to see the dummy data.
      }
    } catch (e) {
      _error = "Error al cargar los eventos";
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
      if (latMin != null && latMax != null && lonMin != null && lonMax != null) {
        queryParams =
            "?lat_min=$latMin&lat_max=$latMax&lon_min=$lonMin&lon_max=$lonMax";
      }

      print("API REQUEST: GET /eventos/mapa/$queryParams");
      final response = await _apiService.get('/eventos/mapa/$queryParams');
      print("API RESPONSE STATUS: ${response.statusCode}");
      print("API RESPONSE BODY: ${response.body}");

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        _mapEvents.clear();
        _mapEvents.addAll(data.map((e) => EventModel.fromJson(e)).toList());
      } else {
        _error = "Error al cargar los eventos del mapa";
      }
    } catch (e) {
      print("API ERROR: $e");
      _error = "Error al cargar los eventos: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
