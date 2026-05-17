import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:xml/xml.dart';
import 'package:path_drawing/path_drawing.dart';
import 'package:aplec/utils/constants.dart';
import 'package:google_fonts/google_fonts.dart';
import 'comarca_model.dart';

class CataloniaMapWidget extends StatefulWidget {
  final List<Comarca> comarcas;
  final Function(Comarca) onComarcaTap;

  /// When non-null, the matching comarca shape is highlighted with a white
  /// border and a dark shadow. Owned by [MapTab] (transient selection state).
  final String? selectedId;

  /// When provided, tap coordinates are corrected through the inverse of the
  /// InteractiveViewer transform before SVG-coordinate mapping.
  final TransformationController? transformationController;

  const CataloniaMapWidget({
    super.key,
    required this.comarcas,
    required this.onComarcaTap,
    this.selectedId,
    this.transformationController,
  });

  @override
  State<CataloniaMapWidget> createState() => _CataloniaMapWidgetState();
}

class _CataloniaMapWidgetState extends State<CataloniaMapWidget>
    with SingleTickerProviderStateMixin {
  List<_ComarcaPath> _paths = [];
  bool _isLoading = true;
  Rect _bounds = Rect.fromLTWH(0, 0, 425, 400);
  String? _hoveredId;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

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
    _loadSvg();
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

  Offset _toSvgCoord(Offset local, Size size) {
    final scaleX = size.width / _bounds.width;
    final scaleY = size.height / _bounds.height;
    final scale = scaleX < scaleY ? scaleX : scaleY;
    final dx = (size.width - _bounds.width * scale) / 2;
    final dy = (size.height - _bounds.height * scale) / 2;
    return Offset(
      (local.dx - dx) / scale + _bounds.left,
      (local.dy - dy) / scale + _bounds.top,
    );
  }

  void _onTap(Offset local, Size size) {
    // When wrapped in an InteractiveViewer, `local` is in the viewer's
    // untransformed coordinate space. We must invert the transformation matrix
    // to map back to scene (SVG) space before calling _toSvgCoord.
    final corrected = widget.transformationController != null
        ? MatrixUtils.transformPoint(
            Matrix4.inverted(widget.transformationController!.value),
            local,
          )
        : local;

    final svgPt = _toSvgCoord(corrected, size);
    for (final cp in _paths) {
      if (cp.path.contains(svgPt)) {
        final comarca = widget.comarcas.firstWhere(
          (c) => c.id == cp.id,
          orElse: () => Comarca(id: cp.id, name: cp.id),
        );
        widget.onComarcaTap(comarca);
        break;
      }
    }
  }

  void _onHover(Offset local, Size size) {
    final svgPt = _toSvgCoord(local, size);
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
        return AnimatedBuilder(
          animation: _pulseAnim,
          builder: (_, _) => MouseRegion(
            onHover: (e) => _onHover(e.localPosition, size),
            onExit: (_) => setState(() => _hoveredId = null),
            child: GestureDetector(
              onTapUp: (d) => _onTap(d.localPosition, size),
              child: CustomPaint(
                painter: _MapPainter(
                  paths: _paths,
                  bounds: _bounds,
                  comarcas: widget.comarcas,
                  hoveredId: _hoveredId,
                  pulse: _pulseAnim.value,
                  selectedId: widget.selectedId,
                ),
                size: size,
              ),
            ),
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
