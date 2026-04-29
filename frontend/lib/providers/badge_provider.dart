import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../album/badge_model.dart';
import '../services/badge_service.dart';

/// Provider that manages badge/insignia state for the Album screen.
///
/// Follows the same ChangeNotifier pattern as [EventProvider] and
/// [AuthProvider].
class BadgeProvider extends ChangeNotifier {
  final BadgeService _badgeService;

  BadgeResponse? _badgeResponse;
  bool _isLoading = false;
  String? _error;

  BadgeProvider({BadgeService? badgeService})
      : _badgeService = badgeService ?? BadgeService();

  // ── Getters ─────────────────────────────────────────────────────────

  BadgeResponse? get badgeResponse => _badgeResponse;
  List<BadgeCategory> get categories => _badgeResponse?.categories ?? [];
  int get totalBadges => _badgeResponse?.totalBadges ?? 0;
  int get earnedBadges => _badgeResponse?.earnedBadges ?? 0;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// True once badges have been successfully loaded at least once.
  bool get hasData => _badgeResponse != null;

  // ── Actions ─────────────────────────────────────────────────────────

  /// Fetches badge progress from the API.
  /// Automatically called when the Album screen is first opened.
  Future<void> loadBadges() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _badgeService.fetchBadges();
      if (response != null) {
        _badgeResponse = response;
      } else {
        _error = 'No s\'han pogut carregar les insígnies.';
      }
    } on SocketException {
      _error = 'Sense connexió a internet.';
    } on TimeoutException {
      _error = 'El servidor no respon. Intenta-ho més tard.';
    } catch (e) {
      _error = 'Error inesperat en carregar les insígnies.';
      if (kDebugMode) debugPrint('BadgeProvider error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refresh badges (pull-to-refresh or after an event attendance).
  Future<void> refreshBadges() async {
    await loadBadges();
  }
}
