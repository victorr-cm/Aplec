import 'dart:convert';

import 'api_service.dart';
import '../models/notification_model.dart';

class NotificationService {
  final ApiService _apiService;

  NotificationService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  /// GET /notificaciones/ — returns the list of notifications for the
  /// authenticated user.
  Future<List<NotificationModel>> getNotifications() async {
    final response = await _apiService.get(
      '/notificaciones/',
      requiresAuth: true,
    );

    if (response.statusCode == 200) {
      final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final List<dynamic> items =
          decoded is List ? decoded : (decoded['results'] as List? ?? []);
      return items
          .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    throw Exception(
      'Error al obtener notificaciones (${response.statusCode}).',
    );
  }

  /// PATCH /notificaciones/{id}/ — marks a notification as read.
  Future<void> markAsRead(int id) async {
    final response = await _apiService.patch(
      '/notificaciones/$id/',
      {'leida': true},
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    throw Exception(
      'Error al marcar notificación como leída (${response.statusCode}).',
    );
  }
}
