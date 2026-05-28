import 'package:flutter/foundation.dart';
import '../services/proximos_events_service.dart';

class ProximosEventsProvider extends ChangeNotifier {
  final ProximosEventsService _service;

  ProximosEventsProvider({ProximosEventsService? service})
    : _service = service ?? ProximosEventsService();

  int _count = 0;

  int get count => _count;

  Future<void> refresh() async {
    try {
      final events = await _service.getProximos();
      _count = events.length;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) debugPrint('ProximosEventsProvider error: $e');
    }
  }
}
