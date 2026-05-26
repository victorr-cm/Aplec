import 'dart:convert';
import '../models/event_model.dart';
import 'api_service.dart';

class SavedEventService {
  final ApiService _apiService;

  SavedEventService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  Future<List<EventModel>> getSavedEvents() async {
    // page_size=1000 evita el tall de paginació per defecte de DRF (20 items)
    final response = await _apiService.get(
      '/eventos/guardados/?page_size=1000',
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final List<dynamic> data = decoded is List
          ? decoded
          : (decoded['results'] as List<dynamic>);
      return data
          .map(
            (item) =>
                EventModel.fromJson(item['evento'] as Map<String, dynamic>),
          )
          .toList();
    }

    throw Exception(
      'Error al obtener eventos guardados: ${response.statusCode}',
    );
  }

  Future<void> removeSavedEvent(String eventId) async {
    final response = await _apiService.delete('/eventos/guardados/$eventId/');

    if (response.statusCode != 204) {
      throw Exception(
        'Error al eliminar evento guardado: ${response.statusCode}',
      );
    }
  }

  Future<void> saveEvent(String eventId) async {
    final response = await _apiService.post('/eventos/guardados/guardar/', {
      'evento_id': int.parse(eventId),
    });
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception('Error al guardar evento: ${response.statusCode}');
    }
  }
}
