import 'package:flutter/foundation.dart';
import '../services/historial_events_service.dart';

class HistorialEventsProvider extends ChangeNotifier {
  final HistorialEventsService _service;

  HistorialEventsProvider({HistorialEventsService? service})
    : _service = service ?? HistorialEventsService();

  int _count = 0;

  int get count => _count;

  Future<void> refresh() async {
    try {
      _count = await _service.getCount();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) debugPrint('HistorialEventsProvider error: $e');
    }
  }
}
