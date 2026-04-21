import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/widgets/swipe_card.dart';

void main() {
  const event = EventModel(
    id: '1',
    title: 'Festival Test',
    date: '15 ago 2026',
    imageUrl: '',
    location: 'Barcelona',
    category: 'Festival',
  );

  testWidgets('SwipeCard muestra título, fecha, ubicación y categoría', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SwipeCard(event: event),
        ),
      ),
    );

    expect(find.text('Festival Test'), findsOneWidget);
    expect(find.text('15 ago 2026'), findsOneWidget);
    expect(find.text('Barcelona'), findsOneWidget);
    expect(find.text('Festival'), findsOneWidget);
  });

  testWidgets('SwipeCard muestra placeholder cuando imageUrl está vacío', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SwipeCard(event: event),
        ),
      ),
    );

    expect(find.byIcon(Icons.image_not_supported), findsOneWidget);
  });
}
