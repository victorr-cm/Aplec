import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/services/swipe_service.dart';

enum SwipeFeedState { initial, loading, loaded, empty, error }

class SwipeProvider extends ChangeNotifier {
  final SwipeService _service;

  SwipeFeedState _state = SwipeFeedState.initial;
  List<EventModel> _events = [];
  String? _error;
  bool _isFetchingMore = false;

  static const int _prefetchThreshold = 2;

  SwipeProvider({SwipeService? service}) : _service = service ?? SwipeService();

  SwipeFeedState get state => _state;
  List<EventModel> get events => _events;
  String? get error => _error;

  Future<void> loadFeed() async {
    if (_state == SwipeFeedState.loading) return;
    _state = SwipeFeedState.loading;
    _error = null;
    notifyListeners();
    try {
      _events = await _service.getFeed();
      _state = _events.isEmpty ? SwipeFeedState.empty : SwipeFeedState.loaded;
    } catch (e) {
      if (kDebugMode) debugPrint('SwipeProvider.loadFeed() error: $e');
      _error = e.toString();
      _state = SwipeFeedState.error;
    }
    notifyListeners();
  }

  Future<void> swipe(String direction) async {
    if (_events.isEmpty) return;

    final topEvent = _events.first;

    _events = List.from(_events)..removeAt(0);

    if (_events.isEmpty && _isFetchingMore) {
      _state = SwipeFeedState.loading;
    } else if (_events.isEmpty) {
      _state = SwipeFeedState.empty;
    }
    notifyListeners();

    unawaited(_service.postSwipe(eventId: topEvent.id, direction: direction));

    if (_events.length <= _prefetchThreshold && !_isFetchingMore) {
      unawaited(_loadMore());
    }
  }

  Future<void> _loadMore() async {
    _isFetchingMore = true;
    try {
      final fresh = await _service.getFeed();
      final existingIds = _events.map((e) => e.id).toSet();
      final newEvents = fresh
          .where((e) => !existingIds.contains(e.id))
          .toList();
      if (newEvents.isNotEmpty) {
        _events = [..._events, ...newEvents];
        _state = SwipeFeedState.loaded;
        notifyListeners();
      } else if (_events.isEmpty) {
        _state = SwipeFeedState.empty;
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('SwipeProvider._loadMore() error: $e');
      if (_events.isEmpty) {
        _state = SwipeFeedState.empty;
        notifyListeners();
      }
    } finally {
      _isFetchingMore = false;
    }
  }
}
