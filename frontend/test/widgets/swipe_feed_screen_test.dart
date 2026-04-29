import 'package:aplec/models/event_model.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/providers/swipe_provider.dart';
import 'package:aplec/screens/swipe_feed/swipe_feed_screen.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/services/swipe_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

class _MockSwipeService extends Mock implements SwipeService {}

class _MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

const _events = [
  EventModel(
    id: '1',
    title: 'Event A',
    date: '2026-05-01',
    imageUrl: '',
    location: 'BCN',
    category: 'Festa',
  ),
  EventModel(
    id: '2',
    title: 'Event B',
    date: '2026-06-01',
    imageUrl: '',
    location: 'BCN',
    category: 'Música',
  ),
];

Widget _buildTestApp({
  required _MockSwipeService swipe,
  _MockApiServiceFiltros? filtros,
}) {
  final f = filtros ?? _MockApiServiceFiltros();
  if (filtros == null) {
    when(
      () => f.getFilteredEvents(
        categorias: any(named: 'categorias'),
        ciudad: any(named: 'ciudad'),
        comarca: any(named: 'comarca'),
        fechaDesde: any(named: 'fechaDesde'),
        fechaHasta: any(named: 'fechaHasta'),
        precioMax: any(named: 'precioMax'),
        esGratuito: any(named: 'esGratuito'),
        search: any(named: 'search'),
      ),
    ).thenAnswer((_) async => []);
  }

  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => SwipeProvider(service: swipe),
      ),
      ChangeNotifierProvider(
        create: (_) => EventProvider(filtrosService: f),
      ),
    ],
    child: const MaterialApp(home: SwipeFeedScreen()),
  );
}

void main() {
  late _MockSwipeService mockSwipe;

  setUp(() {
    mockSwipe = _MockSwipeService();
    when(
      () => mockSwipe.postSwipe(
        eventId: any(named: 'eventId'),
        direction: any(named: 'direction'),
      ),
    ).thenAnswer((_) async {});
  });

  // TC-STACK-06
  testWidgets(
    'SwipeFeedScreen muestra botones Like y Dislike cuando hay eventos',
    (tester) async {
      when(() => mockSwipe.getFeed()).thenAnswer((_) async => _events);

      await tester.pumpWidget(_buildTestApp(swipe: mockSwipe));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);
    },
  );

  testWidgets('botón Like llama a swipe con "like"', (tester) async {
    when(() => mockSwipe.getFeed()).thenAnswer((_) async => _events);

    await tester.pumpWidget(_buildTestApp(swipe: mockSwipe));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pumpAndSettle();

    verify(
      () => mockSwipe.postSwipe(eventId: '1', direction: 'like'),
    ).called(1);
  });

  testWidgets('botón Dislike llama a swipe con "dislike"', (tester) async {
    when(() => mockSwipe.getFeed()).thenAnswer((_) async => _events);

    await tester.pumpWidget(_buildTestApp(swipe: mockSwipe));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    verify(
      () => mockSwipe.postSwipe(eventId: '1', direction: 'dislike'),
    ).called(1);
  });

  testWidgets('estado vacío muestra mensaje y botón de reintento', (
    tester,
  ) async {
    when(() => mockSwipe.getFeed()).thenAnswer((_) async => []);

    await tester.pumpWidget(_buildTestApp(swipe: mockSwipe));
    await tester.pumpAndSettle();

    expect(
      find.text('No hi ha més esdeveniments per ara'),
      findsOneWidget,
    );
    expect(find.text('Actualitzar'), findsOneWidget);
  });
}
