import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/widgets/swipe_card.dart';
import 'package:aplec/widgets/swipe_card_draggable.dart';
import 'package:aplec/widgets/swipe_card_stack.dart';

EventModel _event(String id) => EventModel(
      id: id,
      title: 'Evento $id',
      date: '2026-01-01',
      imageUrl: '',
      location: 'Barcelona',
      category: 'Test',
    );

final _fiveEvents = List.generate(5, (i) => _event('$i'));

void main() {
  testWidgets('renderiza exactamente 3 SwipeCard cuando hay 5 eventos', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SwipeCardStack(events: _fiveEvents)),
      ),
    );
    expect(find.byType(SwipeCard), findsNWidgets(3));
  });

  testWidgets('renderiza 2 cartas cuando solo quedan 2 eventos', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SwipeCardStack(events: _fiveEvents, topIndex: 3),
        ),
      ),
    );
    expect(find.byType(SwipeCard), findsNWidgets(2));
  });

  testWidgets('renderiza SizedBox cuando la lista está vacía', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SwipeCardStack(events: [])),
      ),
    );
    expect(find.byType(SwipeCard), findsNothing);
    expect(find.byType(SizedBox), findsWidgets);
  });

  testWidgets('renderiza SizedBox cuando topIndex supera la lista', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SwipeCardStack(events: _fiveEvents, topIndex: 5),
        ),
      ),
    );
    expect(find.byType(SwipeCard), findsNothing);
  });

  testWidgets('la carta top es SwipeCardDraggable y hay 3 SwipeCard en total', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SwipeCardStack(events: _fiveEvents)),
      ),
    );
    expect(find.byType(SwipeCardDraggable), findsOneWidget);
    expect(find.byType(SwipeCard), findsNWidgets(3));
  });
}
