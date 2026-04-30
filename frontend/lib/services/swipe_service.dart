import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';

class SwipeService {
  final ApiService _api;
  final ApiServiceFiltros _filtros;

  SwipeService({ApiService? apiService, ApiServiceFiltros? filtros})
    : _api = apiService ?? ApiService(),
      _filtros = filtros ?? ApiServiceFiltros();

  Future<List<EventModel>> getFeed() async {
    final response = await _api.get('/eventos/feed/');
    if (kDebugMode) {
      debugPrint('SwipeService.getFeed() → ${response.statusCode}');
      debugPrint('SwipeService.getFeed() body → ${response.body}');
    }
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      final events = data
          .map((json) => EventModel.fromJson(json as Map<String, dynamic>))
          .toList();
      if (kDebugMode)
        debugPrint('SwipeService.getFeed() → ${events.length} eventos');
      if (events.isNotEmpty) return events;
      // Fallback: el sistema de recomendaciones no devolvió nada para este usuario
      if (kDebugMode)
        debugPrint('SwipeService.getFeed() → feed vacío, fallback a /eventos/');
      return _filtros.getFilteredEvents();
    }
    throw Exception('Feed error: ${response.statusCode} — ${response.body}');
  }

  Future<void> postSwipe({
    required String eventId,
    required String direction,
  }) async {
    await _api.post('/swipes/', {
      'event': int.parse(eventId),
      'direction': direction,
    });
  }
}
