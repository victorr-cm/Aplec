import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/event_model.dart';
import '../services/api_service.dart';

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

  Future<void> loadEvents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Simulando latencia de red para mostrar el estado LOADING
      await Future.delayed(const Duration(seconds: 1));

      _eventsToday.clear();
      _eventsToday.addAll([
        const EventModel(
          id: '1',
          title: 'Festa Major de Gràcia',
          date: '17 de mayo',
          imageUrl:
              'https://images.unsplash.com/photo-1533174072545-7a4b6ad7a6c3',
          location: 'Vila de Gràcia',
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
      ]);

      _eventsWeekly.clear();
      _eventsWeekly.addAll([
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
      ]);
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
