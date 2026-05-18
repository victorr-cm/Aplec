import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../album/badge_model.dart';

/// Service that communicates with the badge/insignias API endpoint.
///
/// Follows the same pattern as [AuthService] and [EventService]:
/// uses [ApiService] for HTTP + token handling.
class BadgeService {
  final ApiService _apiService;

  BadgeService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  /// Fetches the full badge progress for the authenticated user.
  ///
  /// Endpoint: `GET /api/usuarios/me/insignias/`
  ///
  /// Returns a [BadgeResponse] with categories, badges, and progress,
  /// or `null` if the request fails.
  Future<BadgeResponse?> fetchBadges() async {
    try {
      final response = await _apiService.get(
        '/usuarios/me/insignias/',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));

        // ── Compatibility layer ──────────────────────────────────────
        // The current backend returns a flat list of badge objects.
        // The future backend will return the enriched grouped format.
        // We handle both here so the frontend works with either.
        if (data is List) {
          return _parseFlatResponse(data);
        }

        // Enriched grouped format (target architecture)
        if (data is Map<String, dynamic>) {
          return BadgeResponse.fromJson(data);
        }

        return null;
      }

      if (kDebugMode) {
        debugPrint('BadgeService: HTTP ${response.statusCode}');
      }
      return null;
    } on SocketException {
      if (kDebugMode) debugPrint('BadgeService: No internet connection');
      return null;
    } on TimeoutException {
      if (kDebugMode) debugPrint('BadgeService: Request timed out');
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('BadgeService: Unexpected error – $e');
      return null;
    }
  }

  /// Converts the *current* flat list response into the grouped format
  /// so the UI code only needs to handle one shape.
  ///
  /// Current backend returns:
  /// ```json
  /// [
  ///   {
  ///     "id": 1,
  ///     "name": "Música Bronce",
  ///     "description": "...",
  ///     "category": "musica",
  ///     "level": "bronce",
  ///     "required_events": 1,
  ///     "current_events": 3,
  ///     "earned": true,
  ///     "earned_at": "2026-04-20T..."
  ///   },
  ///   ...
  /// ]
  /// ```
  BadgeResponse _parseFlatResponse(List<dynamic> flatList) {
    // Build BadgeItems from the flat format
    final allBadges = <BadgeItem>[];
    final grouped = <String, List<BadgeItem>>{};

    for (final raw in flatList) {
      if (raw is! Map<String, dynamic>) continue;

      final badge = BadgeItem(
        id: raw['id'] as int? ?? 0,
        name: raw['name'] as String? ?? '',
        description: raw['description'] as String? ?? '',
        category: raw['category'] as String? ?? '',
        level: raw['level'] as String? ?? '',
        iconUrl: raw['icon_url'] as String?,
        iconLockedUrl: raw['icon_locked_url'] as String?,
        earned: raw['earned'] as bool? ?? false,
        earnedAt: raw['earned_at'] != null
            ? DateTime.tryParse(raw['earned_at'].toString())
            : null,
        currentProgress:
            raw['current_events'] as int? ??
            raw['progress']?['current'] as int? ??
            0,
        requiredProgress:
            raw['required_events'] as int? ??
            raw['progress']?['required'] as int? ??
            1,
        isSpecial: raw['is_special'] as bool? ?? false,
      );

      allBadges.add(badge);
      grouped.putIfAbsent(badge.category, () => []).add(badge);
    }

    // Pretty display names for known categories
    const displayNames = {
      'musica': 'Música',
      'deporte': 'Esport',
      'gastronomia': 'Gastronomia',
      'cultura': 'Cultura',
      'fiesta': 'Festa',
      'otros': 'Altres',
    };

    final categories = grouped.entries.map((entry) {
      final earned = entry.value.where((b) => b.earned).length;
      return BadgeCategory(
        category: entry.key,
        displayName: displayNames[entry.key] ?? entry.key,
        badges: entry.value,
        totalBadges: entry.value.length,
        earnedBadges: earned,
      );
    }).toList();

    final totalEarned = allBadges.where((b) => b.earned).length;

    return BadgeResponse(
      categories: categories,
      totalBadges: allBadges.length,
      earnedBadges: totalEarned,
    );
  }

  /// Fetches the comarca discovery progress for the authenticated user.
  ///
  /// Endpoint: `GET /api/usuarios/me/comarcas/`
  ///
  /// Returns a list of maps with comarca status, or an empty list if fails.
  Future<List<dynamic>> fetchComarcas() async {
    try {
      final response = await _apiService.get(
        '/usuarios/me/comarcas/',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is Map<String, dynamic> && data.containsKey('comarcas')) {
          return data['comarcas'] as List<dynamic>;
        }
      }
      return [];
    } catch (e) {
      if (kDebugMode) debugPrint('BadgeService: Error fetching comarcas – $e');
      return [];
    }
  }
}
