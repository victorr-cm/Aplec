import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/utils/constants.dart';
import 'package:aplec/providers/badge_provider.dart';
import 'comarca_model.dart';
import 'catalonia_map_widget.dart';
import 'comarca_map_callout.dart';
import 'map_coordinate_utils.dart';

const _calloutWidth = 280.0;
const _calloutHeight = 130.0;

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
  ('path12', 'Pallars Sobirà'),
  ('path18', 'Alta Ribagorça'),
  ('path24', 'Cerdanya'),
  ('path30', 'Alt Urgell'),
  ('path40', 'Alt Empordà'),
  ('path42', 'Garrotxa'),
  ('path50', 'Pallars Jussà'),
  ('path62', 'Solsonès'), 
  ('path74', 'Berguedà'), 
  ('path76', "Pla de l'Estany"),
  ('path80', 'Noguera'),
  ('path84', 'Osona'),
  ('path90', 'La Selvas'), 
  ('path100', 'Baix Empordà'),
  ('path104', 'Gironès'),
  ('path106', 'Segarra'),
  ('path116', 'Vallès Oriental'),
  ('path120', 'Segrià'),
  ('path122', 'Bages'), 
  ('path136', "Urgell"),
  ('path138', 'Vallès Occidental'),
  ('path140', 'Anoia'),
  ('path144', 'Alt Penedès'),
  ('path152', 'Alt Camp'),
  ('path156', 'Baix Penedès'),
  ('path166', 'Baix Camp'),
  ('path238', 'Ripollès'),
  ('path982', "Pla d'Urgell"),
  ('path1014', 'Maresme'),
  ('path1202', 'Baix Llobregat'),
  ('path1210', 'Garrigues'),
  ('path1242', 'Conca de Barberà'),
  ('path1414', 'Barcelonès'),
  ('path1538', 'Priorat'),
  ('path1562', "Ribera d'Ebre"),
  ('path1588', 'Garraf'),
  ('path1662', 'Terra Alta'),
  ('path1664', 'Tarragonès'),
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
/// - The transient [_selectedComarca] (highlight + callout share this state).
/// - The badge-load guard ([_badgesRequested]) so it only fires once.
class MapTab extends StatefulWidget {
  const MapTab({super.key});

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  final TransformationController _ctrl = TransformationController();
  final GlobalKey<CataloniaMapWidgetState> _mapKey =
      GlobalKey<CataloniaMapWidgetState>();
  Comarca? _selectedComarca;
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

  void _clearSelection() => setState(() => _selectedComarca = null);

  void _onComarcaTap(Comarca comarca) {
    setState(() {
      _selectedComarca =
          _selectedComarca?.id == comarca.id ? null : comarca;
    });
  }

  void _onOpenAlbum(Comarca comarca) {
    // TODO: navigate to comarca album when route exists.
    _clearSelection();
  }

  void _handleMapTap(Offset viewportPoint, Size mapSize) {
    final scenePoint = _ctrl.toScene(viewportPoint);
    final comarca =
        _mapKey.currentState?.comarcaAtScenePoint(scenePoint, mapSize);
    if (comarca != null) {
      _onComarcaTap(comarca);
    } else {
      _clearSelection();
    }
  }

  void _handleMapHover(Offset? viewportPoint, Size mapSize) {
    final scene = viewportPoint != null
        ? _ctrl.toScene(viewportPoint)
        : null;
    _mapKey.currentState?.updateHoverAtScenePoint(scene, mapSize);
  }

  Widget _buildCalloutOverlay(Size mapSize, Comarca selected) {
    final sceneCentroid =
        _mapKey.currentState?.centroidFor(selected.id, mapSize);
    if (sceneCentroid == null) return const SizedBox.shrink();

    final viewportPos = sceneToViewport(_ctrl, sceneCentroid);
    return Positioned(
      left: (viewportPos.dx - _calloutWidth / 2)
          .clamp(8.0, mapSize.width - _calloutWidth - 8),
      top: (viewportPos.dy - _calloutHeight - 12)
          .clamp(8.0, mapSize.height - _calloutHeight - 8),
      width: _calloutWidth,
      child: ComarcaMapCallout(
        comarca: selected,
        onDismiss: _clearSelection,
        onOpen: selected.isUnlocked ? () => _onOpenAlbum(selected) : null,
      ),
    );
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
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final mapSize = Size(
                              constraints.maxWidth,
                              constraints.maxHeight,
                            );
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                MouseRegion(
                                  onHover: (e) =>
                                      _handleMapHover(e.localPosition, mapSize),
                                  onExit: (_) =>
                                      _handleMapHover(null, mapSize),
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTapUp: (d) => _handleMapTap(
                                      d.localPosition,
                                      mapSize,
                                    ),
                                    child: InteractiveViewer(
                                      transformationController: _ctrl,
                                      minScale: 1.0,
                                      maxScale: 4.0,
                                      child: CataloniaMapWidget(
                                        key: _mapKey,
                                        comarcas: comarcas,
                                        selectedComarca: _selectedComarca,
                                      ),
                                    ),
                                  ),
                                ),
                                if (_selectedComarca != null)
                                  ListenableBuilder(
                                    listenable: _ctrl,
                                    builder: (context, _) => _buildCalloutOverlay(
                                      mapSize,
                                      _selectedComarca!,
                                    ),
                                  ),
                              ],
                            );
                          },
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
