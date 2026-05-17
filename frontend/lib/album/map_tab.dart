import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/utils/constants.dart';
import 'package:aplec/providers/badge_provider.dart';
import 'badge_model.dart';
import 'comarca_model.dart';
import 'catalonia_map_widget.dart';

// ── Comarca data (duplicated from album_screen to allow independent use) ──────

const _comarcaColors = [
  Color(0xFFE63946),
  Color(0xFFE76F51),
  Color(0xFFF4A261),
  Color(0xFFE9C46A),
  Color(0xFF2A9D8F),
  Color(0xFF57B8A8),
  Color(0xFF4895EF),
  Color(0xFF4361EE),
  Color(0xFF7B2D8B),
  Color(0xFFC77DFF),
  Color(0xFF06D6A0),
  Color(0xFF8AC926),
  Color(0xFFFFBE0B),
  Color(0xFFFF6B6B),
  Color(0xFF48CAE4),
  Color(0xFF0077B6),
  Color(0xFF6A4C93),
  Color(0xFFFF9F1C),
  Color(0xFF2EC4B6),
  Color(0xFFCB4335),
  Color(0xFF1B998B),
  Color(0xFFFF595E),
  Color(0xFF6EEB83),
  Color(0xFF3D405B),
  Color(0xFFB5838D),
  Color(0xFFE07A5F),
  Color(0xFF3D9970),
  Color(0xFFF7B731),
  Color(0xFF45B7D1),
  Color(0xFFFF85A1),
  Color(0xFF9B59B6),
  Color(0xFF1ABC9C),
  Color(0xFFE74C3C),
];

const _comarcaData = [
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
  ('path136', "Pla d'Urgell"),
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
  ('path1662', "Ribera d'Ebre"),
  ('path1664', 'Terra Alta'),
  ('path1828', 'Baix Ebre'),
  ('path1852', 'Montsià'),
];

List<Comarca> _buildComarcas(Map<String, bool> status) {
  return List.generate(_comarcaData.length, (i) {
    final (id, name) = _comarcaData[i];
    final isUnlocked = status[name] ?? false;
    return Comarca(
      id: id,
      name: name,
      color: _comarcaColors[i % _comarcaColors.length],
      isUnlocked: isUnlocked,
    );
  });
}

// ── MapTab ────────────────────────────────────────────────────────────────────

/// The map tab of [AlbumScreen].
///
/// Owns:
/// - A [TransformationController] for the [InteractiveViewer].
/// - The transient [_selectedComarcaId] (reset when dialog/snack is dismissed).
/// - The badge-load guard ([_badgesRequested]) so it only fires once.
class MapTab extends StatefulWidget {
  const MapTab({super.key});

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  final TransformationController _ctrl = TransformationController();
  String? _selectedComarcaId;
  bool _badgesRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_badgesRequested) {
      _badgesRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final p = context.read<BadgeProvider>();
          p.loadBadges();
          p.loadComarcas();
        }
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onComarcaTap(Comarca comarca) {
    setState(() => _selectedComarcaId = comarca.id);
    if (comarca.isUnlocked) {
      _showUnlockedDialog(comarca);
    } else {
      _showLockedSnack(comarca);
    }
  }

  void _showLockedSnack(Comarca c) {
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side:
                  BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            content: Row(
              children: [
                const Icon(
                  Icons.lock_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.comarcaBlocada(c.name),
                    style: GoogleFonts.outfit(color: Colors.black87),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 2),
          ),
        )
        .closed
        .then((_) {
      if (mounted) setState(() => _selectedComarcaId = null);
    });
  }

  void _showUnlockedDialog(Comarca c) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
          l10n.obreAlbumComarca(c.name),
          style: GoogleFonts.outfit(color: Colors.black54),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              l10n.cancella,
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
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.obre),
          ),
        ],
      ),
    ).then((_) {
      if (mounted) setState(() => _selectedComarcaId = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Consumer<BadgeProvider>(
      builder: (context, badgeProvider, _) {
        final comarcas = _buildComarcas(badgeProvider.comarcasStatus);
        final total = comarcas.length;
        final unlocked = comarcas.where((c) => c.isUnlocked).length;

        return Column(
          children: [
            // ── Header ────────────────────────────────────────────────────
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
                        l10n.albumCultural,
                        style: GoogleFonts.outfit(
                          color: AppColors.primary,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.descobreixCatalunyaComarques,
                        style: GoogleFonts.outfit(
                          color: Colors.grey[600],
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Animated comarca counter pill
                  TweenAnimationBuilder<int>(
                    tween: IntTween(begin: 0, end: unlocked),
                    duration: const Duration(milliseconds: 800),
                    builder: (_, value, __) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$value / $total',
                        style: GoogleFonts.outfit(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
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

            const SizedBox(height: 12),

            // ── Map + reset button ────────────────────────────────────────
            Expanded(
              child: Stack(
                children: [
                  Padding(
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
                        child: InteractiveViewer(
                          transformationController: _ctrl,
                          minScale: 1.0,
                          maxScale: 4.0,
                          child: CataloniaMapWidget(
                            comarcas: comarcas,
                            onComarcaTap: _onComarcaTap,
                            selectedId: _selectedComarcaId,
                            transformationController: _ctrl,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Reset zoom button
                  Positioned(
                    top: 12,
                    right: 24,
                    child: Material(
                      color: Colors.white,
                      elevation: 2,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() {
                            _ctrl.value = Matrix4.identity();
                          });
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(
                            Icons.zoom_out_map,
                            size: 20,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
          ],
        );
      },
    );
  }
}
