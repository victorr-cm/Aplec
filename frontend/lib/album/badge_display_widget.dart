import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'badge_model.dart';
import 'badge_hexagon_painter.dart';

/// A premium widget that displays badges, supporting custom image assets.
/// Renders as a smooth rounded rectangular image, with greyscale filter for locked states,
/// and a level indicator dot at the bottom right.
class BadgeDisplayWidget extends StatelessWidget {
  final BadgeItem badge;
  final Color categoryColor;
  final IconData categoryIcon;
  final bool isLocked;

  const BadgeDisplayWidget({
    super.key,
    required this.badge,
    required this.categoryColor,
    required this.categoryIcon,
    required this.isLocked,
  });

  // Level indicator colors
  Color get _levelColor {
    switch (badge.level.toLowerCase()) {
      case 'oro':
        return const Color(0xFFFFD700); // Gold
      case 'plata':
        return const Color(0xFFC0C0C0); // Silver
      case 'bronce':
      default:
        return const Color(0xFFCD7F32); // Bronze
    }
  }

  // Greyscale filter matrix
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

  @override
  Widget build(BuildContext context) {
    final String? iconUrl = badge.displayIconUrl;

    // Check if we should render a local asset image
    if (iconUrl != null && iconUrl.startsWith('assets/')) {
      Widget imageWidget = Image.asset(
        iconUrl,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        errorBuilder: (context, error, stackTrace) {
          // If the PNG fails, try the JPEG variant (common mismatch).
          try {
            if (iconUrl != null && iconUrl.endsWith('.png')) {
              final alt = iconUrl.replaceFirst(RegExp(r'\.png\$'), '.jpeg');
              if (kDebugMode)
                debugPrint(
                  'BadgeDisplayWidget: primary asset failed, trying alt: $alt',
                );
              return Image.asset(
                alt,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                errorBuilder: (ctx2, err2, st2) {
                  if (kDebugMode) {
                    debugPrint(
                      'BadgeDisplayWidget: failed to load assets for $iconUrl and $alt',
                    );
                    debugPrint('Primary error: $error');
                    debugPrint('Alt error: $err2');
                  }
                  return _buildVectorFallback();
                },
              );
            }
          } catch (e) {
            if (kDebugMode)
              debugPrint(
                'BadgeDisplayWidget: error in errorBuilder fallback: $e',
              );
          }

          if (kDebugMode)
            debugPrint(
              'BadgeDisplayWidget: failed to load asset $iconUrl -> $error',
            );
          return _buildVectorFallback();
        },
      );

      // Apply greyscale filter if locked
      if (isLocked) {
        imageWidget = ColorFiltered(
          colorFilter: const ColorFilter.matrix(_greyscaleMatrix),
          child: Opacity(opacity: 0.85, child: imageWidget),
        );
      }

      return LayoutBuilder(
        builder: (context, constraints) {
          final size = math.min(constraints.maxWidth, constraints.maxHeight);
          final indicatorRadius = size * 0.085;

          return SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 1. Rounded Rectangular Image
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: imageWidget,
                  ),
                ),
                // 2. Level Indicator dot in bottom-right area
                Positioned(
                  right: size * 0.04,
                  bottom: size * 0.04,
                  child: Container(
                    width: (indicatorRadius * 2) + 2,
                    height: (indicatorRadius * 2) + 2,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: indicatorRadius * 2,
                      height: indicatorRadius * 2,
                      decoration: BoxDecoration(
                        color: _levelColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                // 3. Overlaid Lock Icon
                if (isLocked)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        color: Colors.black.withOpacity(0.4),
                        child: Center(
                          child: Icon(
                            Icons.lock_outline_rounded,
                            color: Colors.white.withOpacity(0.9),
                            size: size * 0.28,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      );
    }

    // Default vector HexagonPainter fallback
    return _buildVectorFallback();
  }

  Widget _buildVectorFallback() {
    return CustomPaint(
      painter: BadgeHexagonPainter(
        categoryColor: categoryColor,
        categoryIcon: categoryIcon,
        isLocked: isLocked,
        level: badge.level,
      ),
    );
  }
}
