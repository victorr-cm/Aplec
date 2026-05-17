/// Data models for the rankings system.
///
/// These models map to the JSON returned by:
/// - `GET /api/rankings/global/?page=N`
/// - `GET /api/rankings/comarca/?comarca=X&page=N`
/// - `GET /api/rankings/categoria/?categoria_id=X&page=N`
/// - `GET /api/rankings/options/`

/// A single entry in any ranking list.
class RankingEntry {
  final int userId;
  final String username;
  final String? avatarUrl;

  /// Number of completed attendances (from `asistencias_count` or `puntuacion`).
  final int score;

  /// 1-based position in the ranking (from `posicion`).
  final int rank;

  /// True when this entry corresponds to the authenticated user.
  final bool isCurrentUser;

  const RankingEntry({
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.score,
    required this.rank,
    required this.isCurrentUser,
  });

  /// Parses a ranking entry from the backend JSON shape:
  /// ```json
  /// {
  ///   "posicion": 1,
  ///   "user_id": 42,
  ///   "username": "alice",
  ///   "avatar": "https://...",
  ///   "puntuacion": 7,
  ///   "es_usuario_actual": false
  /// }
  /// ```
  factory RankingEntry.fromJson(Map<String, dynamic> json) {
    return RankingEntry(
      userId: json['user_id'] as int? ?? 0,
      username: json['username'] as String? ?? '',
      avatarUrl: json['avatar'] as String?,
      score: json['puntuacion'] as int? ?? 0,
      rank: json['posicion'] as int? ?? 0,
      isCurrentUser: json['es_usuario_actual'] as bool? ?? false,
    );
  }
}

/// A paginated page of ranking results, including the current user's position.
class RankingPage {
  final List<RankingEntry> entries;

  /// The authenticated user's ranking entry — always present even when the
  /// user is outside the current page window.
  final RankingEntry? userRanking;

  final int totalCount;

  /// True when `next` in the API response is non-null.
  final bool hasMore;

  /// The 1-based page number this data represents.
  final int currentPage;

  const RankingPage({
    required this.entries,
    this.userRanking,
    required this.totalCount,
    required this.hasMore,
    required this.currentPage,
  });

  /// Parses the paginated response wrapper:
  /// ```json
  /// {
  ///   "count": 50,
  ///   "next": "http://...?page=2",
  ///   "previous": null,
  ///   "ranking": [...],
  ///   "user_ranking": { ... }
  /// }
  /// ```
  factory RankingPage.fromJson(Map<String, dynamic> json, {int page = 1}) {
    final rankingList = json['ranking'] as List<dynamic>? ?? [];
    final userRankingJson =
        json['user_ranking'] as Map<String, dynamic>?;

    return RankingPage(
      entries: rankingList
          .map((e) => RankingEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      userRanking:
          userRankingJson != null
              ? RankingEntry.fromJson(userRankingJson)
              : null,
      totalCount: json['count'] as int? ?? 0,
      hasMore: json['next'] != null,
      currentPage: page,
    );
  }
}

/// Filter options for the rankings feature.
class RankingOptions {
  /// Sorted list of comarca names.
  final List<String> comarcas;

  /// List of category objects, each with `id` (int) and `nombre` (String).
  final List<Map<String, dynamic>> categories;

  const RankingOptions({
    required this.comarcas,
    required this.categories,
  });

  /// Parses:
  /// ```json
  /// {
  ///   "comarcas": ["Barcelonès", "Baix Llobregat", ...],
  ///   "categorias": [{"id": 1, "nombre": "Música"}, ...]
  /// }
  /// ```
  factory RankingOptions.fromJson(Map<String, dynamic> json) {
    final comarcasList = json['comarcas'] as List<dynamic>? ?? [];
    final categoriasList = json['categorias'] as List<dynamic>? ?? [];

    return RankingOptions(
      comarcas: comarcasList.map((e) => e as String).toList(),
      categories: categoriasList
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }
}
