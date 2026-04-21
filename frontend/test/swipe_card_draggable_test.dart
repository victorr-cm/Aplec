import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/widgets/swipe_card.dart';
import 'package:aplec/widgets/swipe_card_draggable.dart';

const _event = EventModel(
  id: '1',
  title: 'Evento Test',
  date: '2026-01-01',
  imageUrl: '',
  location: 'Barcelona',
  category: 'Festival',
);

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('renderiza SwipeCard con los datos del evento', (tester) async {
    await tester.pumpWidget(_wrap(const SwipeCardDraggable(event: _event)));
    expect(find.byType(SwipeCard), findsOneWidget);
    expect(find.text('Evento Test'), findsOneWidget);
  });

  testWidgets('drag derecha por encima del umbral dispara onSwipeRight', (
    tester,
  ) async {
    var rightCalled = false;
    await tester.pumpWidget(
      _wrap(
        SwipeCardDraggable(
          event: _event,
          onSwipeRight: () => rightCalled = true,
        ),
      ),
    );

    await tester.drag(find.byType(SwipeCardDraggable), const Offset(350, 0));
    await tester.pumpAndSettle();

    expect(rightCalled, isTrue);
  });

  testWidgets('drag izquierda por encima del umbral dispara onSwipeLeft', (
    tester,
  ) async {
    var leftCalled = false;
    await tester.pumpWidget(
      _wrap(
        SwipeCardDraggable(event: _event, onSwipeLeft: () => leftCalled = true),
      ),
    );

    await tester.drag(find.byType(SwipeCardDraggable), const Offset(-350, 0));
    await tester.pumpAndSettle();

    expect(leftCalled, isTrue);
  });

  testWidgets('drag por debajo del umbral no dispara ningún callback', (
    tester,
  ) async {
    var called = false;
    await tester.pumpWidget(
      _wrap(
        SwipeCardDraggable(
          event: _event,
          onSwipeLeft: () => called = true,
          onSwipeRight: () => called = true,
        ),
      ),
    );

    await tester.drag(find.byType(SwipeCardDraggable), const Offset(80, 0));
    await tester.pumpAndSettle();

    expect(called, isFalse);
  });

  testWidgets('no falla cuando los callbacks son null', (tester) async {
    await tester.pumpWidget(_wrap(const SwipeCardDraggable(event: _event)));
    await tester.drag(find.byType(SwipeCardDraggable), const Offset(350, 0));
    await tester.pumpAndSettle();
  });
}
