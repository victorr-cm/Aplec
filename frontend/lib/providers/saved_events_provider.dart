import 'package:flutter/foundation.dart';
import '../models/event_model.dart';
import '../services/saved_event_service.dart';

class SavedEventsProvider extends ChangeNotifier {
  final SavedEventService _service;

  final List<EventModel> _savedEvents = [];
  final Set<String> _pendingSavedIds = {};
  bool _isLoading = false;
  String? _error;

  SavedEventsProvider({SavedEventService? service})
    : _service = service ?? SavedEventService();

  List<EventModel> get savedEvents => List.unmodifiable(_savedEvents);
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Real-time count including optimistic pending saves not yet in [savedEvents].
  int get totalSavedCount {
    final pendingNew = _pendingSavedIds
        .where((id) => !_savedEvents.any((e) => e.id == id))
        .length;
    return _savedEvents.length + pendingNew;
  }

  bool isSaved(String eventId) {
    return _pendingSavedIds.contains(eventId) ||
        _savedEvents.any((e) => e.id == eventId);
  }

  Future<void> ensureLoaded() async {
    if (_savedEvents.isEmpty && !_isLoading) {
      await loadSavedEvents();
    }
  }

  Future<void> loadSavedEvents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final events = await _service.getSavedEvents();
      _savedEvents
        ..clear()
        ..addAll(events);
      _pendingSavedIds.clear();
    } catch (e) {
      _error = 'Error al cargar eventos guardados: $e';
      if (kDebugMode) debugPrint('SavedEventsProvider error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> saveEvent(String eventId) async {
    _error = null;
    _pendingSavedIds.add(eventId);
    notifyListeners();
    try {
      await _service.saveEvent(eventId);
    } catch (e) {
      _pendingSavedIds.remove(eventId);
      _error = 'No se pudo guardar el evento: $e';
      if (kDebugMode) debugPrint('SavedEventsProvider save error: $e');
      notifyListeners();
    }
  }

  Future<void> removeSavedEvent(String eventId) async {
    _error = null;
    _pendingSavedIds.remove(eventId);
    final index = _savedEvents.indexWhere((e) => e.id == eventId);

    if (index != -1) {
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
    } else {
      // Event was saved this session (in _pendingSavedIds only) — still need DELETE
      notifyListeners();
      try {
        await _service.removeSavedEvent(eventId);
      } catch (e) {
        _pendingSavedIds.add(eventId);
        _error = 'No se pudo eliminar el evento: $e';
        if (kDebugMode) debugPrint('SavedEventsProvider remove error: $e');
        notifyListeners();
      }
    }
  }
}
