import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'api_service.dart';

class NotificationService {
  final ApiService _apiService;

  NotificationService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  Future<List<Map<String, dynamic>>> getNotifications() async {
    try {
      final response = await _apiService.get('/notifications/');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        return data.cast<Map<String, dynamic>>();
      } else {
        if (kDebugMode) {
          debugPrint('Error getting notifications: ${response.body}');
        }
        return [];
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Exception in getNotifications: $e');
      return [];
    }
  }

  Future<void> markAsRead(int id) async {
    try {
      await _apiService.patch('/notifications/$id/', {'is_read': true});
    } catch (e) {
      if (kDebugMode) debugPrint('Exception in markAsRead: $e');
    }
  }

  Future<bool> markAllAsRead() async {
    try {
      final response = await _apiService.post(
        '/notifications/mark-all-as-read/',
        {},
      );
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) debugPrint('Exception in markAllAsRead: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> getSettings() async {
    try {
      final response = await _apiService.get('/notifications/settings/');
      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes))
            as Map<String, dynamic>;
      } else {
        if (kDebugMode) debugPrint('Error getting settings: ${response.body}');
        return null;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Exception in getSettings: $e');
      return null;
    }
  }

  Future<bool> updateSettings(Map<String, bool> settings) async {
    try {
      final response = await _apiService.patch(
        '/notifications/settings/',
        settings,
      );
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) debugPrint('Exception in updateSettings: $e');
      return false;
    }
  }
}
