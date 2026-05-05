import 'package:flutter/foundation.dart';
import '../models/event_model.dart';
import '../services/saved_event_service.dart';

class SavedEventsProvider extends ChangeNotifier {
  final SavedEventService _service;

  final List<EventModel> _savedEvents = [];
  bool _isLoading = false;
  String? _error;

  SavedEventsProvider({SavedEventService? service})
    : _service = service ?? SavedEventService();

  List<EventModel> get savedEvents => List.unmodifiable(_savedEvents);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadSavedEvents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final events = await _service.getSavedEvents();
      _savedEvents
        ..clear()
        ..addAll(events);
    } catch (e) {
      _error = 'Error al cargar eventos guardados: $e';
      if (kDebugMode) debugPrint('SavedEventsProvider error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> removeSavedEvent(String eventId) async {
    final index = _savedEvents.indexWhere((e) => e.id == eventId);
    if (index == -1) return;

    final removed = _savedEvents.removeAt(index);
    notifyListeners();

    try {
      await _service.removeSavedEvent(eventId);
    } catch (e) {
      _savedEvents.insert(index, removed);
      _error = 'No se pudo eliminar el evento: $e';
      if (kDebugMode) debugPrint('SavedEventsProvider remove error: $e');
      notifyListeners();
    }
  }
}
