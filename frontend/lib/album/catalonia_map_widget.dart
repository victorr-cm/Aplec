import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:xml/xml.dart';
import 'package:path_drawing/path_drawing.dart';
import 'package:aplec/utils/constants.dart';
import 'package:google_fonts/google_fonts.dart';
import 'comarca_model.dart';
import 'map_coordinate_utils.dart';

class CataloniaMapWidget extends StatefulWidget {
  final List<Comarca> comarcas;

  /// Selected comarca — drives highlight stroke in the painter.
  final Comarca? selectedComarca;

  const CataloniaMapWidget({
    super.key,
    required this.comarcas,
    this.selectedComarca,
  });

  @override
  State<CataloniaMapWidget> createState() => CataloniaMapWidgetState();
}

class CataloniaMapWidgetState extends State<CataloniaMapWidget>
    with SingleTickerProviderStateMixin {
  // Parsed SVG paths are expensive to compute — cache them for the app's lifetime.
  static List<_ComarcaPath>? _cachedPaths;
  static Rect? _cachedBounds;

  List<_ComarcaPath> _paths = [];
  bool _isLoading = true;
  Rect _bounds = Rect.fromLTWH(0, 0, 425, 400);
  String? _hoveredId;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  MapCoordinateMapper get _mapper => MapCoordinateMapper(bounds: _bounds);

  /// Hit-test in scene coordinates (child space, before InteractiveViewer transform).
  Comarca? comarcaAtScenePoint(Offset scene, Size size) {
    final svgPt = _mapper.toSvgCoord(scene, size);
    for (final cp in _paths) {
      if (cp.path.contains(svgPt)) {
        return widget.comarcas.firstWhere(
          (c) => c.id == cp.id,
          orElse: () => Comarca(id: cp.id, name: cp.id),
        );
      }
    }
    return null;
  }

  /// Scene centroid for anchoring the callout overlay.
  Offset? centroidFor(String id, Size size) {
    final cp = _paths.where((p) => p.id == id).firstOrNull;
    if (cp == null) return null;
    return _mapper.fromSvgCoord(cp.bounds.center, size);
  }

  /// Updates hover highlight from a scene-coordinate pointer position.
  void updateHoverAtScenePoint(Offset? scene, Size size) {
    if (scene == null) {
      if (_hoveredId != null) setState(() => _hoveredId = null);
      return;
    }
    final svgPt = _mapper.toSvgCoord(scene, size);
    String? found;
    for (final cp in _paths) {
      if (cp.path.contains(svgPt)) {
        found = cp.id;
        break;
      }
    }
    if (found != _hoveredId) setState(() => _hoveredId = found);
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    if (_cachedPaths != null) {
      _paths = _cachedPaths!;
      _bounds = _cachedBounds!;
      _isLoading = false;
    } else {
      _loadSvg();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadSvg() async {
    try {
      final svgStr = await rootBundle.loadString(
        'assets/maps/catalonia_comarcas.svg',
      );
      final doc = XmlDocument.parse(svgStr);
      final pathEls = doc.findAllElements('path');

      Rect? total;
      final loaded = <_ComarcaPath>[];

      for (final el in pathEls) {
        final id = el.getAttribute('id') ?? '';
        final d = el.getAttribute('d') ?? '';
        if (id == 'path6' || d.isEmpty) continue;
        final path = parseSvgPathData(d);
        final b = path.getBounds();
        if (b.isEmpty) continue;
        total = total == null ? b : total.expandToInclude(b);
        loaded.add(_ComarcaPath(id: id, path: path, bounds: b));
      }

      _cachedPaths = loaded;
      if (total != null) _cachedBounds = total;

      if (!mounted) return;
      setState(() {
        _paths = loaded;
        if (total != null) _bounds = total;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading SVG: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppColors.primary),
            const SizedBox(height: 12),
            Text(
              'Carregant el mapa…',
              style: GoogleFonts.outfit(color: Colors.black54),
            ),
          ],
        ),
      );
    }
    if (_paths.isEmpty) {
      return Center(
        child: Text(
          'No s\'ha pogut carregar el mapa.',
          style: GoogleFonts.outfit(color: Colors.black54),
        ),
      );
    }

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final selected = widget.selectedComarca;

        return AnimatedBuilder(
          animation: _pulseAnim,
          builder: (_, _) => CustomPaint(
            painter: _MapPainter(
              paths: _paths,
              bounds: _bounds,
              comarcas: widget.comarcas,
              hoveredId: _hoveredId,
              pulse: _pulseAnim.value,
              selectedId: selected?.id,
            ),
            size: size,
          ),
        );
      },
    );
  }
}

// ─── Painter ────────────────────────────────────────────────────────────────

class _MapPainter extends CustomPainter {
  final List<_ComarcaPath> paths;
  final Rect bounds;
  final List<Comarca> comarcas;
  final String? hoveredId;
  final double pulse;

  /// When non-null, this comarca is drawn with a shadow + white highlight.
  final String? selectedId;

  static final _lockedFill = const Color(0xFFF8F9FA);
  static final _lockedStroke = const Color(0xFFE9ECEF);
  static final _unlockedStroke = const Color(0xFFFFFFFF);
  static final _hoverOverlay = const Color(0xFFFF9F1C).withValues(alpha: 0.15);

  _MapPainter({
    required this.paths,
    required this.bounds,
    required this.comarcas,
    required this.hoveredId,
    required this.pulse,
    this.selectedId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / bounds.width;
    final scaleY = size.height / bounds.height;
    final scale = scaleX < scaleY ? scaleX : scaleY;
    final dx = (size.width - bounds.width * scale) / 2;
    final dy = (size.height - bounds.height * scale) / 2;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);
    canvas.translate(-bounds.left, -bounds.top);

    // Pass 1: draw all comarca fills, borders, icons, and glows
    for (final cp in paths) {
      final comarca = comarcas.firstWhere(
        (c) => c.id == cp.id,
        orElse: () => Comarca(id: cp.id, name: cp.id),
      );

      final isHovered = cp.id == hoveredId;
      final isUnlocked = comarca.isUnlocked;

      // Shadow
      canvas.drawPath(
        cp.path,
        Paint()
          ..color = Colors.black.withValues(alpha: isUnlocked ? 0.18 : 0.10)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );

      // Fill
      final fillColor = isUnlocked ? comarca.color : _lockedFill;
      canvas.drawPath(
        cp.path,
        Paint()
          ..style = PaintingStyle.fill
          ..color = isHovered
              ? Color.lerp(fillColor, Colors.white, 0.2)!
              : fillColor,
      );

      // Hover overlay
      if (isHovered) {
        canvas.drawPath(
          cp.path,
          Paint()
            ..style = PaintingStyle.fill
            ..color = _hoverOverlay,
        );
      }

      // Border
      final strokeColor = isUnlocked ? _unlockedStroke : _lockedStroke;
      canvas.drawPath(
        cp.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = strokeColor
          ..strokeWidth = (isUnlocked ? 1.2 : 0.8) / scale
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Lock icon on locked comarcas
      if (!isUnlocked) {
        _drawLock(canvas, cp.bounds.center, scale);
      }

      // Glow outline on unlocked comarcas (pulsing)
      if (isUnlocked) {
        canvas.drawPath(
          cp.path,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = comarca.color.withValues(alpha: 0.4 * pulse)
            ..strokeWidth = 3.0 / scale
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // Pass 2: draw selection highlight on top of everything so no adjacent
    // comarca fill overwrites it.
    if (selectedId != null) {
      final selected = paths.where((cp) => cp.id == selectedId).firstOrNull;
      if (selected != null) {
        // Outer shadow
        canvas.drawPath(
          selected.path,
          Paint()
            ..color = Colors.black.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6.0 / scale
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
        // White highlight
        canvas.drawPath(
          selected.path,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5 / scale
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }

    canvas.restore();
  }

  void _drawLock(Canvas canvas, Offset center, double scale) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(Icons.lock_rounded.codePoint),
        style: TextStyle(
          fontSize: 10.0 / scale,
          fontFamily: Icons.lock_rounded.fontFamily,
          package: Icons.lock_rounded.fontPackage,
          color: Colors.black.withValues(alpha: 0.2),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) =>
      old.hoveredId != hoveredId ||
      old.pulse != pulse ||
      old.comarcas != comarcas ||
      old.selectedId != selectedId;
}

// ─── Data class ─────────────────────────────────────────────────────────────

class _ComarcaPath {
  final String id;
  final Path path;
  final Rect bounds;
  _ComarcaPath({required this.id, required this.path, required this.bounds});
}
