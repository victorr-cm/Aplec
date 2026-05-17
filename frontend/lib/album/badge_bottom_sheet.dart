import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'badge_model.dart';
import 'badge_hexagon_painter.dart';
import '../utils/constants.dart';

// ── Category metadata helpers ─────────────────────────────────────────────

/// Returns the display name for a badge category slug.
String _categoryDisplayName(String category) {
  const names = {
    'musica': 'Música',
    'cultura': 'Cultura',
    'esports': 'Esports',
    'gastronomia': 'Gastronomia',
    'tradicions': 'Tradicions',
    'especial': 'Especial',
  };
  return names[category.toLowerCase()] ?? category;
}

// ── Level display helpers ─────────────────────────────────────────────────

String _levelLabel(String level) {
  switch (level.toLowerCase()) {
    case 'oro':
      return 'Or';
    case 'plata':
      return 'Plata';
    case 'bronce':
    default:
      return 'Bronze';
  }
}

Color _levelColor(String level) {
  switch (level.toLowerCase()) {
    case 'oro':
      return const Color(0xFFFFD700);
    case 'plata':
      return const Color(0xFFC0C0C0);
    case 'bronce':
    default:
      return const Color(0xFFCD7F32);
  }
}

// ── Public API ────────────────────────────────────────────────────────────

/// Shows a modal bottom sheet with badge details.
///
/// - **Locked badge**: displays progress bar and how many more events are
///   needed to unlock.
/// - **Unlocked badge**: displays the earned date, level label, and
///   description.
void showBadgeBottomSheet(
  BuildContext context,
  BadgeItem badge,
  Color categoryColor,
  IconData categoryIcon,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => badge.earned
        ? _UnlockedSheet(badge: badge, categoryColor: categoryColor, categoryIcon: categoryIcon)
        : _LockedSheet(badge: badge, categoryColor: categoryColor, categoryIcon: categoryIcon),
  );
}

// ── Locked sheet ──────────────────────────────────────────────────────────

class _LockedSheet extends StatelessWidget {
  final BadgeItem badge;
  final Color categoryColor;
  final IconData categoryIcon;

  const _LockedSheet({
    required this.badge,
    required this.categoryColor,
    required this.categoryIcon,
  });

  @override
  Widget build(BuildContext context) {
    final remaining = badge.requiredProgress - badge.currentProgress;
    final categoryName = _categoryDisplayName(badge.category);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Hexagon — locked state
          SizedBox(
            width: 80,
            height: 80,
            child: CustomPaint(
              painter: BadgeHexagonPainter(
                categoryColor: categoryColor,
                categoryIcon: categoryIcon,
                isLocked: true,
                level: badge.level,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Badge name
          Text(
            badge.name,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: badge.progressFraction,
              minHeight: 10,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 8),

          // Progress text
          Text(
            badge.progressText,
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 12),

          // Requirement text
          Text(
            remaining > 0
                ? 'Necessites $remaining esdeveniments més de $categoryName'
                : 'Ja has completat els requisits!',
            style: GoogleFonts.outfit(
              fontSize: 14,
              color: remaining > 0 ? Colors.black54 : AppColors.success,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ── Unlocked sheet ────────────────────────────────────────────────────────

class _UnlockedSheet extends StatelessWidget {
  final BadgeItem badge;
  final Color categoryColor;
  final IconData categoryIcon;

  const _UnlockedSheet({
    required this.badge,
    required this.categoryColor,
    required this.categoryIcon,
  });

  @override
  Widget build(BuildContext context) {
    final earnedDateText = badge.earnedAt != null
        ? DateFormat('dd/MM/yyyy').format(badge.earnedAt!)
        : '—';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Hexagon — unlocked state
          SizedBox(
            width: 80,
            height: 80,
            child: CustomPaint(
              painter: BadgeHexagonPainter(
                categoryColor: categoryColor,
                categoryIcon: categoryIcon,
                isLocked: false,
                level: badge.level,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Badge name
          Text(
            badge.name,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          // Level label
          Text(
            'Nivell: ${_levelLabel(badge.level)}',
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _levelColor(badge.level),
            ),
          ),
          const SizedBox(height: 6),

          // Earned date
          Text(
            'Obtinguda el $earnedDateText',
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 12),

          // Description
          if (badge.description.isNotEmpty)
            Text(
              badge.description,
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: Colors.black54,
              ),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
