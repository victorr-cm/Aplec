import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/album/badge_hexagon_painter.dart';

void main() {
  // ── BadgeHexagonPainter smoke tests ─────────────────────────────────────

  group('BadgeHexagonPainter — smoke tests', () {
    testWidgets('HP-01: renders locked variant without throwing', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 80,
                height: 80,
                child: CustomPaint(
                  painter: BadgeHexagonPainter(
                    categoryColor: Colors.blue,
                    categoryIcon: Icons.music_note,
                    isLocked: true,
                    level: 'bronce',
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      // No throw means success; verify the CustomPaint widget is present.
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('HP-02: renders unlocked variant without throwing', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 80,
                height: 80,
                child: CustomPaint(
                  painter: BadgeHexagonPainter(
                    categoryColor: Colors.purple,
                    categoryIcon: Icons.theater_comedy,
                    isLocked: false,
                    level: 'plata',
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('HP-03: renders with level "oro" without throwing', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 80,
                height: 80,
                child: CustomPaint(
                  painter: BadgeHexagonPainter(
                    categoryColor: Colors.orange,
                    categoryIcon: Icons.restaurant,
                    isLocked: false,
                    level: 'oro',
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('HP-04: CustomPaint widget is present in tree', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomPaint(
              painter: BadgeHexagonPainter(
                categoryColor: Colors.green,
                categoryIcon: Icons.sports_soccer,
                isLocked: false,
                level: 'bronce',
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CustomPaint), findsWidgets);
    });
  });
}
