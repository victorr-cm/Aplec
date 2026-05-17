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

  testWidgets('SwipeCard muestra título, fecha, ubicación y categoría', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SwipeCard(event: event)),
      ),
    );

    expect(find.text('Festival Test'), findsOneWidget);
    expect(find.text('15 ago 2026'), findsOneWidget);
    expect(find.text('Barcelona'), findsOneWidget);
    expect(find.text('Festival'), findsOneWidget);
  });

  testWidgets(
    'SwipeCard muestra gradiente sin icono roto cuando imageUrl está vacío',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SwipeCard(event: event)),
        ),
      );

      expect(find.byIcon(Icons.image_not_supported), findsNothing);
    },
  );

  // TC-CARD-03 — pill movido fuera de SwipeCard (ahora vive en SwipeFeedScreen)
  testWidgets('SwipeCard no contiene el pill Més detalls', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SwipeCard(event: event)),
      ),
    );

    expect(find.text('Més detalls'), findsNothing);
  });

  // TC-CARD-04
  testWidgets('SwipeCard muestra badge Gratuït cuando isFree = true', (
    tester,
  ) async {
    const freeEvent = EventModel(
      id: '2',
      title: 'Concert Gratuït',
      date: '2026-06-01',
      imageUrl: '',
      location: 'Girona',
      category: 'Música',
      isFree: true,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SwipeCard(event: freeEvent)),
      ),
    );

    expect(find.text('Gratuït'), findsOneWidget);
  });

  testWidgets('SwipeCard muestra precio en € cuando price > 0 y no es gratis', (
    tester,
  ) async {
    const paidEvent = EventModel(
      id: '3',
      title: 'Concert de Pagament',
      date: '2026-07-01',
      imageUrl: '',
      location: 'Lleida',
      category: 'Música',
      price: 15.0,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SwipeCard(event: paidEvent)),
      ),
    );

    expect(find.text('15€'), findsOneWidget);
  });

  // TC-CARD-05 — T-4.1: shadowColor param accepted; no legacy Card widget in tree
  testWidgets('SwipeCard acepta shadowColor y no usa el widget Card', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SwipeCard(event: event, shadowColor: Colors.green),
        ),
      ),
    );

    expect(find.byType(Card), findsNothing);
  });
}
