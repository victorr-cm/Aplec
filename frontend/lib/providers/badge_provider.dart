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
  Map<String, bool> _comarcasStatus = {};
  bool _isLoading = false;
  String? _error;

  BadgeProvider({BadgeService? badgeService})
    : _badgeService = badgeService ?? BadgeService();

  // ── Getters ─────────────────────────────────────────────────────────

  BadgeResponse? get badgeResponse => _badgeResponse;
  List<BadgeCategory> get categories => _badgeResponse?.categories ?? [];
  int get totalBadges => _badgeResponse?.totalBadges ?? 0;
  int get earnedBadges => _badgeResponse?.earnedBadges ?? 0;
  Map<String, bool> get comarcasStatus => _comarcasStatus;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// True once badges have been successfully loaded at least once.
  bool get hasData => _badgeResponse != null;

  /// Returns all [BadgeItem]s across all categories where [BadgeItem.isSpecial]
  /// is `true`. Used by [BadgesTab] to render the specials section.
  List<BadgeItem> get specialBadges => _badgeResponse == null
      ? []
      : _badgeResponse!.categories
            .expand((cat) => cat.badges)
            .where((badge) => badge.isSpecial)
            .toList();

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

  /// Fetches comarca discovery status from the API.
  Future<void> loadComarcas() async {
    try {
      final list = await _badgeService.fetchComarcas();
      final newStatus = <String, bool>{};
      for (final item in list) {
        if (item is Map<String, dynamic>) {
          final name = item['nombre'] as String? ?? '';
          final unlocked = item['desbloqueada'] as bool? ?? false;
          if (name.isNotEmpty) {
            newStatus[name] = unlocked;
          }
        }
      }
      _comarcasStatus = newStatus;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) debugPrint('BadgeProvider: Error loading comarcas – $e');
    }
  }

  /// Refresh everything (pull-to-refresh or after an attendance validation).
  /// Clears existing data first so downstream guards always re-trigger a load.
  Future<void> refreshAll() async {
    _badgeResponse = null;
    _comarcasStatus = {};
    notifyListeners();
    await Future.wait([loadBadges(), loadComarcas()]);
  }

  /// Refresh badges only (lightweight variant).
  Future<void> refreshBadges() async {
    await loadBadges();
  }
}
