import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:aplec/utils/category_utils.dart';
import 'package:aplec/utils/constants.dart';
import 'package:aplec/providers/badge_provider.dart';
import 'package:aplec/gen_l10n/app_localizations.dart';
import 'badge_model.dart';
import 'badge_bottom_sheet.dart';
import 'badge_display_widget.dart';

// ── Category visual mappings ──────────────────────────────────────────────────

Color _categoryColor(String category) {
  const map = {
    'musica': Color(0xFF219EBC),
    'teatre': Color(0xFF7209B7),
    'dansa': Color(0xFFD81159),
    'cinema': Color(0xFF023E8A),
    'museus i patrimoni': Color(0xFF6A4C93),
    'gastronomia': Color(0xFFE76F51),
    'esports i natura': Color(0xFF06D6A0),
    'tradicions i cultura popular': Color(0xFFEE9B00),
    'infantil i familiar': Color(0xFFF77F00),
    'literatura': Color(0xFF4361EE),
    'exposicions': Color(0xFF3A86FF),
    'altres': Color(0xFF9B5DE5),
    'natura i esport': Color(0xFF06D6A0),
  };
  return map[category] ?? const Color(0xFFF15BB5);
}

IconData _categoryIcon(String category) {
  const map = {
    'musica': Icons.music_note_rounded,
    'teatre': Icons.theater_comedy_rounded,
    'dansa': Icons.directions_run_rounded,
    'cinema': Icons.movie_rounded,
    'museus i patrimoni': Icons.museum_rounded,
    'gastronomia': Icons.restaurant_rounded,
    'esports i natura': Icons.sports_soccer_rounded,
    'tradicions i cultura popular': Icons.festival_rounded,
    'infantil i familiar': Icons.child_care_rounded,
    'literatura': Icons.menu_book_rounded,
    'exposicions': Icons.palette_rounded,
    'altres': Icons.auto_awesome_rounded,
    'natura i esport': Icons.nature_rounded,
  };
  return map[category] ?? Icons.emoji_events_rounded;
}

// ── BadgesTab ─────────────────────────────────────────────────────────────────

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
                Icon(
                  Icons.emoji_events_outlined,
                  size: 48,
                  color: Colors.grey[300],
                ),
                const SizedBox(height: 12),
                Text(
                  AppLocalizations.of(context)!.encaraNoInsignies,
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
                    AppLocalizations.of(context)!.reintenta,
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

        final categories = badgeProvider.categories;
        final specials = badgeProvider.specialBadges;
        final locale = Localizations.localeOf(context).languageCode;

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: categories.length + (specials.isNotEmpty ? 1 : 0),
          itemBuilder: (context, index) {
            if (index < categories.length) {
              final cat = categories[index];
              final color = _categoryColor(cat.category);
              final icon = _categoryIcon(cat.category);

              return Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Category progress card ──────────────────────────
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                        border: Border.all(
                          color: Colors.grey.withValues(alpha: 0.1),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(icon, color: color, size: 28),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  translateCategoryName(cat.category, locale),
                                  style: GoogleFonts.outfit(
                                    color: Colors.black87,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  AppLocalizations.of(context)!.badgesProgress(
                                    cat.earnedBadges,
                                    cat.totalBadges,
                                  ),
                                  style: GoogleFonts.outfit(
                                    color: Colors.grey[600],
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: color.withValues(alpha: 0.3),
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${cat.earnedBadges} / ${cat.totalBadges}',
                              style: GoogleFonts.outfit(
                                color: color,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Badge grid ─────────────────────────────────────
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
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
                  ],
                ),
              );
            }

            // ── Specials section ────────────────────────────────────────
            const color = Color(0xFFFFD700);
            const icon = Icons.auto_awesome;

            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                      border: Border.all(
                        color: Colors.grey.withValues(alpha: 0.1),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(icon, color: color, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(
                                  context,
                                )!.insigniesEspecials,
                                style: GoogleFonts.outfit(
                                  color: Colors.black87,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                AppLocalizations.of(
                                  context,
                                )!.insigniesEspecDesc,
                                style: GoogleFonts.outfit(
                                  color: Colors.grey[600],
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedBuilder(
                    animation: _pulseAnim,
                    builder: (context, _) => GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            childAspectRatio: 0.85,
                          ),
                      itemCount: specials.length,
                      itemBuilder: (_, i) {
                        final badge = specials[i];
                        final catColor = _categoryColor(badge.category);
                        final catIcon = _categoryIcon(badge.category);
                        return _SpecialBadgeCard(
                          badge: badge,
                          color: catColor,
                          icon: catIcon,
                          pulseOpacity: _pulseAnim.value,
                          onTap: () => showBadgeBottomSheet(
                            context,
                            badge,
                            catColor,
                            catIcon,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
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
              child: BadgeDisplayWidget(
                badge: badge,
                categoryColor: color,
                categoryIcon: icon,
                isLocked: !badge.earned,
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
              color: _goldenColor.withValues(alpha: pulseOpacity * 0.3),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              child: SizedBox.expand(
                child: BadgeDisplayWidget(
                  badge: badge,
                  categoryColor: _goldenColor,
                  categoryIcon: icon,
                  isLocked: !badge.earned,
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
