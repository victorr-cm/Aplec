/// Data models for the gamification badge/insignia system.
///
/// These models map 1:1 to the JSON returned by
/// `GET /api/usuarios/me/insignias/` once the backend is updated
/// to return the enriched, category-grouped response.

class BadgeItem {
  final int id;
  final String name;
  final String description;
  final String category;
  final String level;
  final String? iconUrl;
  final String? iconLockedUrl;
  final bool earned;
  final DateTime? earnedAt;
  final int currentProgress;
  final int requiredProgress;
  final bool isSpecial;

  BadgeItem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.level,
    this.iconUrl,
    this.iconLockedUrl,
    required this.earned,
    this.earnedAt,
    required this.currentProgress,
    required this.requiredProgress,
    this.isSpecial = false,
  });

  /// Factory that parses the enriched JSON format:
  /// ```json
  /// {
  ///   "id": 1,
  ///   "name": "Melòman Bronze",
  ///   "description": "Assisteix a 1 evento de música",
  ///   "category": "musica",
  ///   "level": "bronce",
  ///   "icon_url": "https://...",
  ///   "icon_locked_url": "https://...",
  ///   "earned": true,
  ///   "earned_at": "2026-04-20T10:30:00Z",
  ///   "progress": { "current": 3, "required": 1 }
  /// }
  /// ```
  factory BadgeItem.fromJson(Map<String, dynamic> json) {
    final progress = json['progress'] as Map<String, dynamic>? ?? {};
    return BadgeItem(
      id: json['id'] as int,
      name: json['name'] as String,
      description: (json['description'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      level: (json['level'] as String?) ?? '',
      iconUrl: json['icon_url'] as String?,
      iconLockedUrl: json['icon_locked_url'] as String?,
      earned: json['earned'] as bool? ?? false,
      earnedAt: json['earned_at'] != null
          ? DateTime.tryParse(json['earned_at'] as String)
          : null,
      currentProgress: progress['current'] as int? ?? 0,
      requiredProgress: progress['required'] as int? ?? 1,
      isSpecial: json['is_special'] as bool? ?? false,
    );
  }

  /// The URL the UI should display based on the earned state.
  String? get displayIconUrl => earned ? iconUrl : iconLockedUrl;

  /// Progress as a 0.0–1.0 fraction for progress bars.
  double get progressFraction => requiredProgress > 0
      ? (currentProgress / requiredProgress).clamp(0.0, 1.0)
      : 0.0;

  /// Human-readable progress text, e.g. "3 / 5".
  String get progressText => '$currentProgress / $requiredProgress';
}

class BadgeCategory {
  final String category;
  final String displayName;
  final List<BadgeItem> badges;
  final int totalBadges;
  final int earnedBadges;

  BadgeCategory({
    required this.category,
    required this.displayName,
    required this.badges,
    required this.totalBadges,
    required this.earnedBadges,
  });

  /// Factory that parses:
  /// ```json
  /// {
  ///   "category": "musica",
  ///   "display_name": "Música",
  ///   "badges": [...],
  ///   "summary": { "total": 3, "earned": 1 }
  /// }
  /// ```
  factory BadgeCategory.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] as Map<String, dynamic>? ?? {};
    final badgesJson = json['badges'] as List<dynamic>? ?? [];
    return BadgeCategory(
      category: json['category'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      badges: badgesJson
          .map((b) => BadgeItem.fromJson(b as Map<String, dynamic>))
          .toList(),
      totalBadges: summary['total'] as int? ?? 0,
      earnedBadges: summary['earned'] as int? ?? 0,
    );
  }

  /// Progress fraction for the whole category.
  double get progressFraction =>
      totalBadges > 0 ? (earnedBadges / totalBadges).clamp(0.0, 1.0) : 0.0;
}

/// Top-level API response wrapper.
class BadgeResponse {
  final List<BadgeCategory> categories;
  final int totalBadges;
  final int earnedBadges;

  BadgeResponse({
    required this.categories,
    required this.totalBadges,
    required this.earnedBadges,
  });

  factory BadgeResponse.fromJson(Map<String, dynamic> json) {
    final globalSummary = json['global_summary'] as Map<String, dynamic>? ?? {};
    final categoriesJson = json['categories'] as List<dynamic>? ?? [];
    return BadgeResponse(
      categories: categoriesJson
          .map((c) => BadgeCategory.fromJson(c as Map<String, dynamic>))
          .toList(),
      totalBadges: globalSummary['total_badges'] as int? ?? 0,
      earnedBadges: globalSummary['earned_badges'] as int? ?? 0,
    );
  }
}
