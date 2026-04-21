import '../models/event_model.dart';
import '../screens/saved_events/mock_saved_events.dart';
import 'api_service.dart';

class SavedEventService {
  // ignore: unused_field
  final ApiService _apiService;

  SavedEventService({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  Future<List<EventModel>> getSavedEvents() async {
    // TODO: reemplazar con GET /usuarios/guardados/ cuando el backend esté listo.
    await Future.delayed(const Duration(milliseconds: 400));
    return List<EventModel>.from(mockSavedEvents);
  }
}
