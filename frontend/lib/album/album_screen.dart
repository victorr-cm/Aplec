import 'package:flutter/material.dart';
import 'package:aplec/utils/constants.dart';
import 'package:google_fonts/google_fonts.dart';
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
  ('path50', 'Pallars Jussà'),
  ('path24', 'Cerdanya'),
  ('path30', 'Ripollès'),
  ('path238', 'Osona'),
  ('path40', 'Alt Empordà'),
  ('path74', 'Berguedà'),
  ('path42', 'Garrotxa'),
  ('path62', 'Solsonès'),
  ('path76', 'Baix Empordà'),
  ('path80', 'Segarra'),
  ('path84', 'La Selva'),
  ('path90', 'Gironès'),
  ('path100', "Pla de l'Estany"),
  ('path104', 'Alt Urgell'),
  ('path120', 'Segrià'),
  ('path106', 'Anoia'),
  ('path122', 'Vallès Oriental'),
  ('path116', 'Vallès Occidental'),
  ('path136', 'Urgell'),
  ('path140', 'Alt Penedès'),
  ('path138', 'Barcelonès'),
  ('path982', 'Garrigues'),
  ('path1014', 'Maresme'),
  ('path1242', 'Conca de Barberà'),
  ('path1202', 'Garraf'),
  ('path1210', 'Priorat'),
  ('path144', 'Alt Camp'),
  ('path152', 'Tarragonès'),
  ('path156', 'Baix Camp'),
  ('path166', 'Ribera d\'Ebre'),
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

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                                  color:
                                      c.isUnlocked ? c.color : Colors.grey[600],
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
                    Icon(Icons.arrow_forward_ios, size: 10, color: Colors.grey[400]),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ),

            // ── CATEGORY PAGES ──────────────────────────────────────────────
            const _CategoryPage(
              title: 'Teatre',
              subtitle: 'Arts escèniques i dramatúrgia',
              accentColor: Color(0xFFE76F51),
              icon: Icons.theater_comedy_rounded,
            ),
            const _CategoryPage(
              title: 'Música',
              subtitle: 'Melodies i ritmes de la terra',
              accentColor: Color(0xFF219EBC),
              icon: Icons.music_note_rounded,
            ),
            const _CategoryPage(
              title: 'Literatura',
              subtitle: 'Lletres i històries immortalitzades',
              accentColor: Color(0xFF8AB17D),
              icon: Icons.menu_book_rounded,
            ),
            const _CategoryPage(
              title: 'Dansa',
              subtitle: 'Moviment i tradició en dansa',
              accentColor: Color(0xFFD81159),
              icon: Icons.accessibility_new_rounded,
            ),
            const _CategoryPage(
              title: 'Tradicions / Cultura',
              subtitle: 'Festes i llegat popular',
              accentColor: Color(0xFFEE9B00),
              icon: Icons.festival_rounded,
            ),
            const _CategoryPage(
              title: 'Museus',
              subtitle: 'Patrimoni i art compartit',
              accentColor: Color(0xFF9B5DE5),
              icon: Icons.museum_rounded,
            ),
            const _CategoryPage(
              title: 'Categoria especial',
              subtitle: 'Tresors únics de Catalunya',
              accentColor: Color(0xFFF15BB5),
              icon: Icons.auto_awesome_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Supporting Widgets ───────────────────────────────────────────────────────

class _CategoryPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color accentColor;
  final IconData icon;

  const _CategoryPage({
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.icon,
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '0 / 12',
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
                  itemCount: 12,
                  itemBuilder: (context, index) {
                    // Demo: first two are unlocked
                    final isUnlocked = index < 2;
                    return _StickerWidget(
                      index: index,
                      color: accentColor,
                      isUnlocked: isUnlocked,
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
            style: GoogleFonts.outfit(
              color: Colors.grey[400],
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}

class _StickerWidget extends StatelessWidget {
  final int index;
  final Color color;
  final bool isUnlocked;

  const _StickerWidget({
    required this.index,
    required this.color,
    required this.isUnlocked,
  });

  @override
  Widget build(BuildContext context) {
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

          if (!isUnlocked)
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_rounded, color: Colors.grey[300], size: 20),
                const SizedBox(height: 4),
                Text(
                  '${index + 1}',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: Colors.grey[300],
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),

          if (isUnlocked)
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.auto_awesome, color: color, size: 24),
                ),
                const SizedBox(height: 4),
                Text(
                  'TROBAT',
                  style: GoogleFonts.outfit(
                    fontSize: 9,
                    color: color,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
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
        ],
      ),
    );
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
