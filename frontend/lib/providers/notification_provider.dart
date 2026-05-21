import 'dart:async';
import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationService _service;

  static const _pollInterval = Duration(seconds: 30);
  Timer? _timer;
  bool _active = false;

  List<NotificationModel> _notifications = [];
  List<NotificationModel> get notifications => _notifications;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  bool get hasNew => unreadCount > 0;

  Map<String, bool> _settings = {
    'solicitud': true,
    'recordatorio': true,
    'decision': true,
    'chat': true,
    'inactividad': true,
  };
  Map<String, bool> get settings => _settings;
  bool _isLoadingSettings = false;
  bool get isLoadingSettings => _isLoadingSettings;

  NotificationProvider({NotificationService? service})
    : _service = service ?? NotificationService();

  void start() {
    if (_active) return;
    _active = true;
    _poll();
    loadSettings();
    _timer = Timer.periodic(_pollInterval, (_) => _poll());
  }

  void stop() {
    _active = false;
    _timer?.cancel();
    _timer = null;
    _notifications = [];
    notifyListeners();
  }

  Future<void> _poll() async {
    try {
      final data = await _service.getNotifications();
      _notifications = data
          .map((json) => NotificationModel.fromJson(json))
          .toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refresh() => _poll();

  Future<void> fetchNotifications() => _poll();

  Future<void> markAsRead(int id) async {
    try {
      await _service.markAsRead(id);
      _notifications = _notifications
          .map(
            (n) => n.id == id
                ? NotificationModel(
                    id: n.id,
                    type: n.type,
                    message: n.message,
                    isRead: true,
                    createdAt: n.createdAt,
                  )
                : n,
          )
          .toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markAllSeen() async {
    if (unreadCount == 0) return;
    final success = await _service.markAllAsRead();
    if (success) {
      _notifications = _notifications.map((n) {
        if (!n.isRead) {
          return NotificationModel(
            id: n.id,
            type: n.type,
            message: n.message,
            isRead: true,
            createdAt: n.createdAt,
          );
        }
        return n;
      }).toList();
      notifyListeners();
    }
  }

  Future<void> loadSettings() async {
    _isLoadingSettings = true;
    notifyListeners();

    final data = await _service.getSettings();
    if (data != null) {
      _settings = {
        'solicitud': data['solicitud'] ?? true,
        'recordatorio': data['recordatorio'] ?? true,
        'decision': data['decision'] ?? true,
        'chat': data['chat'] ?? true,
        'inactividad': data['inactividad'] ?? true,
      };
    }

    _isLoadingSettings = false;
    notifyListeners();
  }

  Future<bool> updateSetting(String key, bool value) async {
    final oldSettings = Map<String, bool>.from(_settings);
    _settings[key] = value;
    notifyListeners();

    final success = await _service.updateSettings(_settings);
    if (!success) {
      _settings = oldSettings;
      notifyListeners();
      return false;
    }
    return true;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
