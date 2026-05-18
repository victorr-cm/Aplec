import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../album/ranking_model.dart';

/// Service that communicates with the rankings API endpoints.
///
/// Follows the same constructor-injection pattern as [BadgeService].
/// All endpoints require authentication.
///
/// Endpoints:
///   GET /api/rankings/global/?page=N&page_size=10
///   GET /api/rankings/comarca/?comarca=X&page=N&page_size=10
///   GET /api/rankings/categoria/?categoria_id=X&page=N&page_size=10
///   GET /api/rankings/options/
class RankingService {
  final ApiService _apiService;

  RankingService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  // ──────────────────────────────────────────────────────────────────────────
  // fetchGlobal
  // ──────────────────────────────────────────────────────────────────────────

  /// Fetches the global ranking page.
  ///
  /// Returns a [RankingPage] or `null` on error.
  Future<RankingPage?> fetchGlobal({int page = 1}) async {
    return _fetchRankingPage(
      '/rankings/global/?page=$page&page_size=10',
      page: page,
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // fetchByComarca
  // ──────────────────────────────────────────────────────────────────────────

  /// Fetches the ranking for a specific comarca.
  ///
  /// Returns a [RankingPage] or `null` on error.
  Future<RankingPage?> fetchByComarca({
    required String comarca,
    int page = 1,
  }) async {
    final encodedComarca = Uri.encodeQueryComponent(comarca);
    return _fetchRankingPage(
      '/rankings/comarca/?comarca=$encodedComarca&page=$page&page_size=10',
      page: page,
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // fetchByCategoria
  // ──────────────────────────────────────────────────────────────────────────

  /// Fetches the ranking for a specific category by its id.
  ///
  /// Returns a [RankingPage] or `null` on error.
  Future<RankingPage?> fetchByCategoria({
    required int categoriaId,
    int page = 1,
  }) async {
    return _fetchRankingPage(
      '/rankings/categoria/?categoria_id=$categoriaId&page=$page&page_size=10',
      page: page,
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // fetchOptions
  // ──────────────────────────────────────────────────────────────────────────

  /// Fetches the available filter options (comarcas and categories).
  ///
  /// Returns a [RankingOptions] or `null` on error.
  Future<RankingOptions?> fetchOptions() async {
    try {
      final response = await _apiService.get(
        '/rankings/options/',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is Map<String, dynamic>) {
          return RankingOptions.fromJson(data);
        }
        return null;
      }

      if (kDebugMode) {
        debugPrint('RankingService.fetchOptions: HTTP ${response.statusCode}');
      }
      return null;
    } on SocketException {
      if (kDebugMode) debugPrint('RankingService.fetchOptions: No internet');
      return null;
    } on TimeoutException {
      if (kDebugMode) debugPrint('RankingService.fetchOptions: Timed out');
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('RankingService.fetchOptions: Error – $e');
      return null;
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Internal helpers
  // ──────────────────────────────────────────────────────────────────────────

  Future<RankingPage?> _fetchRankingPage(
    String endpoint, {
    int page = 1,
  }) async {
    try {
      final response = await _apiService.get(endpoint, requiresAuth: true);

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is Map<String, dynamic>) {
          return RankingPage.fromJson(data, page: page);
        }
        return null;
      }

      if (kDebugMode) {
        debugPrint('RankingService [$endpoint]: HTTP ${response.statusCode}');
      }
      return null;
    } on SocketException {
      if (kDebugMode) debugPrint('RankingService: No internet – $endpoint');
      return null;
    } on TimeoutException {
      if (kDebugMode) debugPrint('RankingService: Timed out – $endpoint');
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('RankingService: Error – $endpoint – $e');
      return null;
    }
  }
}
