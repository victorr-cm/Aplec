import 'dart:convert';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/services/api_service.dart';

class SwipeService {
  final ApiService _api;

  SwipeService({ApiService? apiService}) : _api = apiService ?? ApiService();

  Future<List<EventModel>> getFeed() async {
    final response = await _api.get('/eventos/feed/');
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data
          .map((json) => EventModel.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Feed error: ${response.statusCode}');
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
