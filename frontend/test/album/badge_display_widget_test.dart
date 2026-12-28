import 'package:aplec/album/badge_display_widget.dart';
import 'package:aplec/album/badge_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('falls back to the .jpeg asset when the .png is missing', (
    tester,
  ) async {
    final badge = BadgeItem(
      id: 1,
      name: 'Música Bronce',
      description: '',
      category: 'musica',
      level: 'bronce',
      iconUrl: 'assets/insignas/InsigneaMusicaBronce.png',
      earned: true,
      currentProgress: 1,
      requiredProgress: 1,
    );

    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 100,
              height: 100,
              child: BadgeDisplayWidget(
                badge: badge,
                categoryColor: Colors.purple,
                categoryIcon: Icons.music_note,
                isLocked: false,
              ),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();

    final assetNames = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as AssetImage).assetName);
    expect(assetNames, contains('assets/insignas/InsigneaMusicaBronce.jpeg'));
  });
}
