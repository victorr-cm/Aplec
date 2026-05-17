import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:aplec/utils/constants.dart';
import 'package:aplec/providers/badge_provider.dart';
import 'badge_model.dart';
import 'badge_hexagon_painter.dart';
import 'badge_bottom_sheet.dart';

// ── Category visual mappings ──────────────────────────────────────────────────

Color _categoryColor(String category) {
  const map = {
    'musica': Color(0xFF219EBC),
    'deporte': Color(0xFF06D6A0),
    'gastronomia': Color(0xFFE76F51),
    'cultura': Color(0xFFEE9B00),
    'fiesta': Color(0xFFD81159),
    'otros': Color(0xFF9B5DE5),
  };
  return map[category] ?? const Color(0xFFF15BB5);
}

IconData _categoryIcon(String category) {
  const map = {
    'musica': Icons.music_note_rounded,
    'deporte': Icons.sports_soccer_rounded,
    'gastronomia': Icons.restaurant_rounded,
    'cultura': Icons.theater_comedy_rounded,
    'fiesta': Icons.festival_rounded,
    'otros': Icons.auto_awesome_rounded,
  };
  return map[category] ?? Icons.emoji_events_rounded;
}

// ── BadgesTab ─────────────────────────────────────────────────────────────────

/// The badges tab of [AlbumScreen].
///
/// Renders each badge category as a section header + 3-column grid.
/// Special badges (where [BadgeItem.isSpecial] is true) are collected at the
/// bottom in a golden "Especials" section with a pulsing border animation.
class BadgesTab extends StatefulWidget {
  const BadgesTab({super.key});

  @override
  State<BadgesTab> createState() => _BadgesTabState();
}

class _BadgesTabState extends State<BadgesTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;
  bool _loadRequested = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadRequested) {
      _loadRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final p = context.read<BadgeProvider>();
        if (!p.hasData && !p.isLoading) {
          p.loadBadges();
          p.loadComarcas();
        }
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BadgeProvider>(
      builder: (context, badgeProvider, _) {
        if (badgeProvider.isLoading && badgeProvider.categories.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (!badgeProvider.hasData &&
            !badgeProvider.isLoading &&
            badgeProvider.error == null) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (badgeProvider.hasData && badgeProvider.categories.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.emoji_events_outlined, size: 48, color: Colors.grey[300]),
                const SizedBox(height: 12),
                Text(
                  'Encara no hi ha insígnies disponibles.',
                  style: GoogleFonts.outfit(color: Colors.grey[400]),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        if (badgeProvider.error != null && badgeProvider.categories.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.emoji_events_outlined,
                  size: 48,
                  color: Colors.grey[300],
                ),
                const SizedBox(height: 12),
                Text(
                  badgeProvider.error!,
                  style: GoogleFonts.outfit(color: Colors.grey[400]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => badgeProvider.refreshBadges(),
                  child: Text(
                    'Reintenta',
                    style: GoogleFonts.outfit(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final specials = badgeProvider.specialBadges;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Per-category sections ─────────────────────────────────────
            ...badgeProvider.categories.map((cat) {
              final color = _categoryColor(cat.category);
              final icon = _categoryIcon(cat.category);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CategorySectionHeader(
                    title: cat.displayName,
                    earned: cat.earnedBadges,
                    total: cat.totalBadges,
                    color: color,
                    icon: icon,
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: cat.badges.length,
                    itemBuilder: (_, i) => _BadgeCard(
                      badge: cat.badges[i],
                      color: color,
                      icon: icon,
                      onTap: () => showBadgeBottomSheet(
                        context,
                        cat.badges[i],
                        color,
                        icon,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              );
            }),

            // ── Specials section (only when there are special badges) ─────
            if (specials.isNotEmpty) ...[
              _SpecialsSectionHeader(),
              const SizedBox(height: 8),
              AnimatedBuilder(
                animation: _pulseAnim,
                builder: (_, __) => GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: specials.length,
                  itemBuilder: (_, i) {
                    final badge = specials[i];
                    final color = _categoryColor(badge.category);
                    final icon = _categoryIcon(badge.category);
                    return _SpecialBadgeCard(
                      badge: badge,
                      color: color,
                      icon: icon,
                      pulseOpacity: _pulseAnim.value,
                      onTap: () => showBadgeBottomSheet(
                        context,
                        badge,
                        color,
                        icon,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          ],
        );
      },
    );
  }
}

// ── Section header widgets ────────────────────────────────────────────────────

class _CategorySectionHeader extends StatelessWidget {
  final String title;
  final int earned;
  final int total;
  final Color color;
  final IconData icon;

  const _CategorySectionHeader({
    required this.title,
    required this.earned,
    required this.total,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                ),
              ),
              Text(
                '$earned / $total insígnies',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
        ),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            border:
                Border.all(color: color.withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$earned / $total',
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

class _SpecialsSectionHeader extends StatelessWidget {
  const _SpecialsSectionHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFFFD700).withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.auto_awesome,
            color: Color(0xFFFFD700),
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Especials',
          style: GoogleFonts.outfit(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}

// ── Badge card widgets ────────────────────────────────────────────────────────

class _BadgeCard extends StatelessWidget {
  final BadgeItem badge;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _BadgeCard({
    required this.badge,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Expanded(
            child: SizedBox.expand(
              child: CustomPaint(
                painter: BadgeHexagonPainter(
                  categoryColor: color,
                  categoryIcon: icon,
                  isLocked: !badge.earned,
                  level: badge.level,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            badge.name,
            style: GoogleFonts.outfit(
              fontSize: 9,
              color: badge.earned ? color : Colors.grey[400],
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SpecialBadgeCard extends StatelessWidget {
  final BadgeItem badge;
  final Color color;
  final IconData icon;
  final double pulseOpacity;
  final VoidCallback onTap;

  static const _goldenColor = Color(0xFFFFD700);

  const _SpecialBadgeCard({
    required this.badge,
    required this.color,
    required this.icon,
    required this.pulseOpacity,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _goldenColor.withValues(alpha: pulseOpacity),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  _goldenColor.withValues(alpha: pulseOpacity * 0.3),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              child: SizedBox.expand(
                child: CustomPaint(
                  painter: BadgeHexagonPainter(
                    categoryColor: _goldenColor,
                    categoryIcon: icon,
                    isLocked: !badge.earned,
                    level: badge.level,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                badge.name,
                style: GoogleFonts.outfit(
                  fontSize: 9,
                  color: _goldenColor,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
