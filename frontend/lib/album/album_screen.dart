import 'package:flutter/material.dart';
import 'package:aplec/utils/constants.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:aplec/providers/badge_provider.dart';
import 'badge_model.dart';
import 'comarca_model.dart';
import 'catalonia_map_widget.dart';

// ── Comarca color palette ─────────────────────────────────────────────────
const _colors = [
  Color(0xFFE63946), // red
  Color(0xFFE76F51), // orange-red
  Color(0xFFF4A261), // orange
  Color(0xFFE9C46A), // golden
  Color(0xFF2A9D8F), // teal
  Color(0xFF57B8A8), // light teal
  Color(0xFF4895EF), // blue
  Color(0xFF4361EE), // indigo
  Color(0xFF7B2D8B), // purple
  Color(0xFFC77DFF), // lavender
  Color(0xFF06D6A0), // mint
  Color(0xFF8AC926), // lime
  Color(0xFFFFBE0B), // amber
  Color(0xFFFF6B6B), // coral
  Color(0xFF48CAE4), // sky
  Color(0xFF0077B6), // deep blue
  Color(0xFF6A4C93), // violet
  Color(0xFFFF9F1C), // bright orange
  Color(0xFF2EC4B6), // turquoise
  Color(0xFFCB4335), // brick
  Color(0xFF1B998B), // sea green
  Color(0xFFFF595E), // salmon
  Color(0xFF6EEB83), // green
  Color(0xFF3D405B), // dark blue-gray
  Color(0xFFB5838D), // rose
  Color(0xFFE07A5F), // terracotta
  Color(0xFF3D9970), // olive green
  Color(0xFFF7B731), // sunflower
  Color(0xFF45B7D1), // cerulean
  Color(0xFFFF85A1), // pink
  Color(0xFF9B59B6), // amethyst
  Color(0xFF1ABC9C), // emerald
  Color(0xFFE74C3C), // crimson
];

// ── SVG path ID → Comarca name mapping ──────────────────────────────────────
// IDs come directly from the Wikimedia "Mapa_comarcal_de_Catalunya.svg".
// Order follows geographic position (N→S, W→E).
final _comarcaData = [
  ('path8', "Val d'Aran"),
  ('path12', 'Alta Ribagorça'),
  ('path18', 'Pallars Sobirà'),
  ('path24', 'Cerdanya'),
  ('path30', 'Alt Urgell'),
  ('path40', 'Alt Empordà'),
  ('path42', 'Garrotxa'),
  ('path50', 'Pallars Jussà'),
  ('path62', 'Berguedà'),
  ('path74', 'Ripollès'),
  ('path76', 'Baix Empordà'),
  ('path80', 'Noguera'),
  ('path84', 'Osona'),
  ('path90', 'Gironès'),
  ('path100', "Pla de l'Estany"),
  ('path104', 'La Selva'),
  ('path106', 'Segarra'),
  ('path116', 'Vallès Oriental'),
  ('path120', 'Segrià'),
  ('path122', 'Vallès Occidental'),
  ('path136', 'Pla d\'Urgell'),
  ('path138', 'Maresme'),
  ('path140', 'Urgell'),
  ('path144', 'Anoia'),
  ('path152', 'Bages'),
  ('path156', 'Barcelonès'),
  ('path166', 'Baix Llobregat'),
  ('path238', 'Solsonès'),
  ('path982', 'Garrigues'),
  ('path1014', 'Alt Penedès'),
  ('path1202', 'Garraf'),
  ('path1210', 'Baix Penedès'),
  ('path1242', 'Conca de Barberà'),
  ('path1414', 'Alt Camp'),
  ('path1538', 'Tarragonès'),
  ('path1562', 'Priorat'),
  ('path1588', 'Baix Camp'),
  ('path1662', 'Ribera d\'Ebre'),
  ('path1664', 'Terra Alta'),
  ('path1828', 'Baix Ebre'),
  ('path1852', 'Montsià'),
];

List<Comarca> _buildComarcas() {
  return List.generate(_comarcaData.length, (i) {
    final (id, name) = _comarcaData[i];
    return Comarca(id: id, name: name, color: _colors[i % _colors.length]);
  });
}

// ─────────────────────────────────────────────────────────────────────────────

class AlbumScreen extends StatefulWidget {
  const AlbumScreen({super.key});

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> {
  final List<Comarca> _comarcas = _buildComarcas();
  late final PageController _pageController;
  bool _badgesRequested = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_badgesRequested) {
      _badgesRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<BadgeProvider>().loadBadges();
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTap(Comarca comarca) {
    if (comarca.isUnlocked) {
      _showUnlockedDialog(comarca);
    } else {
      _showLockedSnack(comarca);
    }
  }

  void _showLockedSnack(Comarca c) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
        ),
        content: Row(
          children: [
            const Icon(Icons.lock_rounded, color: AppColors.primary, size: 20),
            const SizedBox(width: 10),
            Text(
              '${c.name} encara no s\'ha desbloquejat',
              style: GoogleFonts.outfit(color: Colors.black87),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showUnlockedDialog(Comarca c) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: c.color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              c.name,
              style: GoogleFonts.outfit(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          'Obre l\'àlbum cultural de ${c.name}?',
          style: GoogleFonts.outfit(color: Colors.black54),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel·la',
              style: GoogleFonts.outfit(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: c.color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(context);
              // TODO: navega a l'àlbum de la comarca
            },
            child: const Text('Obre'),
          ),
        ],
      ),
    );
  }

  // TEST: unlock / lock a comarca for demo
  void _toggleDemo(int index) {
    setState(() {
      final c = _comarcas[index];
      _comarcas[index] = c.copyWith(isUnlocked: !c.isUnlocked);
    });
  }

  @override
  Widget build(BuildContext context) {
    final badgeProvider = context.watch<BadgeProvider>();
    final unlocked = _comarcas.where((c) => c.isUnlocked).length;
    final total = _comarcas.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: PageView(
          controller: _pageController,
          physics: const BouncingScrollPhysics(),
          children: [
            // ── PAGE 0: Portada (Mapa de Catalunya) ──────────────────────────
            Column(
              children: [
                // ── Header ──────────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Àlbum Cultural',
                            style: GoogleFonts.outfit(
                              color: AppColors.primary,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Descobreix Catalunya comarca a comarca',
                            style: GoogleFonts.outfit(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      // progress pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$unlocked / $total',
                          style: GoogleFonts.outfit(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Progress bar ─────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: total > 0 ? unlocked / total : 0,
                      minHeight: 6,
                      backgroundColor: Colors.grey[200],
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Map ──────────────────────────────────────────────────────
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                        border: Border.all(
                          color: Colors.grey.withValues(alpha: 0.1),
                          width: 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: CataloniaMapWidget(
                          comarcas: _comarcas,
                          onComarcaTap: _onTap,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // ── Comarca list (horizontal chips) ──────────────────────────
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _comarcas.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = _comarcas[i];
                      return GestureDetector(
                        onTap: () => _toggleDemo(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: c.isUnlocked
                                ? c.color.withValues(alpha: 0.1)
                                : Colors.grey[100],
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: c.isUnlocked
                                  ? c.color.withValues(alpha: 0.5)
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (c.isUnlocked)
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(right: 6),
                                  decoration: BoxDecoration(
                                    color: c.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              if (!c.isUnlocked)
                                Icon(
                                  Icons.lock_rounded,
                                  size: 12,
                                  color: Colors.grey[400],
                                ),
                              const SizedBox(width: 4),
                              Text(
                                c.name,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: c.isUnlocked
                                      ? c.color
                                      : Colors.grey[600],
                                  fontWeight: c.isUnlocked
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 14),

                // ── Swipe Indicator ──────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Llisca per veure les col·leccions',
                      style: GoogleFonts.outfit(
                        color: Colors.grey[400],
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 10,
                      color: Colors.grey[400],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ),

            // ── CATEGORY PAGES (from API) ───────────────────────────────
            ...badgeProvider.categories.map(
              (cat) => _CategoryPage(
                title: cat.displayName,
                subtitle: '${cat.earnedBadges} de ${cat.totalBadges} insígnies',
                accentColor: _categoryColor(cat.category),
                icon: _categoryIcon(cat.category),
                badgeCategory: cat,
              ),
            ),

            // Show a loading/empty page if no categories loaded yet
            if (badgeProvider.categories.isEmpty)
              Center(
                child: badgeProvider.isLoading
                    ? const CircularProgressIndicator(color: AppColors.primary)
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.emoji_events_outlined,
                            size: 48,
                            color: Colors.grey[300],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            badgeProvider.error ??
                                'Llisca per veure les insígnies',
                            style: GoogleFonts.outfit(color: Colors.grey[400]),
                            textAlign: TextAlign.center,
                          ),
                          if (badgeProvider.error != null) ...[
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: () => badgeProvider.refreshBadges(),
                              child: Text(
                                'Reintentar',
                                style: GoogleFonts.outfit(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Category visual mappings ─────────────────────────────────────────
  static Color _categoryColor(String category) {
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

  static IconData _categoryIcon(String category) {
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
}

// ── Supporting Widgets ───────────────────────────────────────────────────────

class _CategoryPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color accentColor;
  final IconData icon;
  final BadgeCategory? badgeCategory;

  const _CategoryPage({
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.icon,
    this.badgeCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Header ────────────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: accentColor, size: 24),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      color: Colors.black87,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.outfit(
                      color: Colors.grey[500],
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Mini progress for this category
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${badgeCategory?.earnedBadges ?? 0} / ${badgeCategory?.totalBadges ?? 0}',
                  style: GoogleFonts.outfit(
                    color: accentColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── Sticker Grid ──────────────────────────────────────────────────────
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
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
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: GridView.builder(
                  padding: const EdgeInsets.all(20),
                  physics: const BouncingScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: badgeCategory?.badges.length ?? 0,
                  itemBuilder: (context, index) {
                    final badge = badgeCategory!.badges[index];
                    return _StickerWidget(
                      badge: badge,
                      index: index,
                      color: accentColor,
                    );
                  },
                ),
              ),
            ),
          ),
        ),

        // ── Footer hint ──────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Text(
            'Llisca per canviar de categoria',
            style: GoogleFonts.outfit(color: Colors.grey[400], fontSize: 11),
          ),
        ),
      ],
    );
  }
}

class _StickerWidget extends StatelessWidget {
  final BadgeItem badge;
  final int index;
  final Color color;

  const _StickerWidget({
    required this.badge,
    required this.index,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isUnlocked = badge.earned;
    final hasIcon =
        badge.displayIconUrl != null && badge.displayIconUrl!.isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: isUnlocked ? Colors.white : Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        boxShadow: isUnlocked
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : [],
        border: Border.all(
          color: isUnlocked ? color.withValues(alpha: 0.4) : Colors.grey[200]!,
          width: 1.5,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background pattern if locked
          if (!isUnlocked)
            Opacity(
              opacity: 0.05,
              child: Icon(Icons.grid_3x3_rounded, size: 40, color: color),
            ),

          // ── LOCKED state ──────────────────────────────────────────
          if (!isUnlocked)
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (hasIcon)
                  Opacity(
                    opacity: 0.3,
                    child: CachedNetworkImage(
                      imageUrl: badge.displayIconUrl!,
                      width: 32,
                      height: 32,
                      color: Colors.grey[400],
                      colorBlendMode: BlendMode.srcIn,
                      placeholder: (_, __) => Icon(
                        Icons.lock_rounded,
                        color: Colors.grey[300],
                        size: 20,
                      ),
                      errorWidget: (_, __, ___) => Icon(
                        Icons.lock_rounded,
                        color: Colors.grey[300],
                        size: 20,
                      ),
                    ),
                  )
                else
                  Icon(Icons.lock_rounded, color: Colors.grey[300], size: 20),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    badge.name.isNotEmpty ? badge.name : '${index + 1}',
                    style: GoogleFonts.outfit(
                      fontSize: 8,
                      color: Colors.grey[400],
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Progress indicator
                if (badge.requiredProgress > 0) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 40,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: badge.progressFraction,
                        minHeight: 3,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation(
                          color.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),

          // ── UNLOCKED state ────────────────────────────────────────
          if (isUnlocked)
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (hasIcon)
                  CachedNetworkImage(
                    imageUrl: badge.displayIconUrl!,
                    width: 36,
                    height: 36,
                    placeholder: (_, __) => Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.auto_awesome, color: color, size: 20),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.auto_awesome, color: color, size: 20),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.auto_awesome, color: color, size: 24),
                  ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    badge.name.isNotEmpty ? badge.name : 'TROBAT',
                    style: GoogleFonts.outfit(
                      fontSize: 8,
                      color: color,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

          // Peel effect (corner fold decoration)
          if (isUnlocked)
            Positioned(
              top: 0,
              right: 0,
              child: CustomPaint(
                size: const Size(15, 15),
                painter: _CornerPeelPainter(color: color),
              ),
            ),

          // Level indicator (bronce/plata/oro)
          if (badge.level.isNotEmpty)
            Positioned(
              bottom: 4,
              right: 6,
              child: Text(
                _levelEmoji(badge.level),
                style: const TextStyle(fontSize: 10),
              ),
            ),
        ],
      ),
    );
  }

  String _levelEmoji(String level) {
    switch (level) {
      case 'oro':
        return '🥇';
      case 'plata':
        return '🥈';
      case 'bronce':
        return '🥉';
      default:
        return '';
    }
  }
}

class _CornerPeelPainter extends CustomPainter {
  final Color color;
  _CornerPeelPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.2)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width - size.height, 0)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
