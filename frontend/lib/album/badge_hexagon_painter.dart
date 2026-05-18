import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A [CustomPainter] that draws a badge hexagon with:
///
/// - A regular, pointy-top hexagon fill
///   - Unlocked: filled with [categoryColor]
///   - Locked: filled with a muted grey (`#CCCCCC`)
/// - The [categoryIcon] drawn centered via [TextPainter] using the Material
///   Icons font; when locked, a greyscale [ColorFilter] is applied via
///   [Canvas.saveLayer]
/// - A level indicator: small filled circle in the bottom-right quadrant
///   whose color reflects the badge level (bronze/silver/gold)
///
/// All comparisons are field-by-field in [shouldRepaint] so Flutter only
/// repaints when something actually changed.
class BadgeHexagonPainter extends CustomPainter {
  final Color categoryColor;
  final IconData categoryIcon;
  final bool isLocked;

  /// Badge level string: `'bronce'`, `'plata'`, or `'oro'`.
  final String level;

  const BadgeHexagonPainter({
    required this.categoryColor,
    required this.categoryIcon,
    required this.isLocked,
    required this.level,
  });

  // ── Geometry helpers ────────────────────────────────────────────────────

  /// Returns the 6 vertices of a regular pointy-top hexagon inscribed in
  /// [radius], centred at [centre].
  List<Offset> _hexVertices(Offset centre, double radius) {
    return List.generate(6, (i) {
      // Pointy-top: start angle is -90° (π/2 behind 0)
      final angle = (math.pi / 180) * (60 * i - 90);
      return Offset(
        centre.dx + radius * math.cos(angle),
        centre.dy + radius * math.sin(angle),
      );
    });
  }

  Path _hexPath(Offset centre, double radius) {
    final verts = _hexVertices(centre, radius);
    final path = Path()..moveTo(verts[0].dx, verts[0].dy);
    for (int i = 1; i < verts.length; i++) {
      path.lineTo(verts[i].dx, verts[i].dy);
    }
    path.close();
    return path;
  }

  // ── Level indicator colour ──────────────────────────────────────────────

  Color get _levelColor {
    switch (level) {
      case 'oro':
        return const Color(0xFFFFD700); // gold
      case 'plata':
        return const Color(0xFFC0C0C0); // silver
      case 'bronce':
      default:
        return const Color(0xFFCD7F32); // bronze
    }
  }

  // ── Greyscale matrix ────────────────────────────────────────────────────

  static const List<double> _greyscaleMatrix = [
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];

  // ── Paint ───────────────────────────────────────────────────────────────

  @override
  void paint(Canvas canvas, Size size) {
    // Guard: nothing to paint if the canvas has no area.
    if (size.width <= 0 || size.height <= 0) return;

    const padding = 6.0;
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - padding;

    // Guard: radius must be positive before drawing anything.
    if (radius <= 0) return;

    // 1. Hexagon fill ────────────────────────────────────────────────────────

    final fillColor = isLocked ? const Color(0xFFCCCCCC) : categoryColor;
    final hexPath = _hexPath(centre, radius);

    canvas.drawPath(hexPath, Paint()..color = fillColor);

    // 2. Hexagon border ───────────────────────────────────────────────────────

    canvas.drawPath(
      hexPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // 3. Icon (with optional greyscale when locked) ───────────────────────────

    final iconSize = radius * 0.9;
    final iconParagraph = _buildIconPainter(iconSize);

    final iconOffset = Offset(
      centre.dx - iconSize / 2,
      centre.dy - iconSize / 2,
    );

    if (isLocked) {
      // Clip to hexagon before saving layer so the grey filter doesn't bleed
      canvas.save();
      canvas.clipPath(hexPath);
      canvas.saveLayer(
        Rect.fromCenter(center: centre, width: size.width, height: size.height),
        Paint()..colorFilter = const ColorFilter.matrix(_greyscaleMatrix),
      );
      iconParagraph.paint(canvas, iconOffset);
      canvas.restore(); // restore saveLayer
      canvas.restore(); // restore clipPath
    } else {
      canvas.save();
      canvas.clipPath(hexPath);
      iconParagraph.paint(canvas, iconOffset);
      canvas.restore();
    }

    // 4. Level indicator ──────────────────────────────────────────────────────

    const indicatorRadius = 6.0;
    // Bottom-right inside the hex bounding box
    final indicatorCenter = Offset(
      centre.dx + radius * 0.55,
      centre.dy + radius * 0.55,
    );

    // White ring for contrast
    canvas.drawCircle(
      indicatorCenter,
      indicatorRadius + 1.5,
      Paint()..color = Colors.white,
    );

    // Coloured fill
    canvas.drawCircle(
      indicatorCenter,
      indicatorRadius,
      Paint()..color = _levelColor,
    );
  }

  // ── Icon paragraph builder ─────────────────────────────────────────────

  TextPainter _buildIconPainter(double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(categoryIcon.codePoint),
        style: TextStyle(
          fontSize: size,
          fontFamily: categoryIcon.fontFamily,
          package: categoryIcon.fontPackage,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    return tp;
  }

  // ── shouldRepaint ──────────────────────────────────────────────────────

  @override
  bool shouldRepaint(BadgeHexagonPainter oldDelegate) {
    return oldDelegate.categoryColor != categoryColor ||
        oldDelegate.categoryIcon != categoryIcon ||
        oldDelegate.isLocked != isLocked ||
        oldDelegate.level != level;
  }
}
