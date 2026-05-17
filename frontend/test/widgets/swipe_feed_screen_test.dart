import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/providers/swipe_provider.dart';
import 'package:aplec/screens/swipe_feed/swipe_feed_screen.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/services/swipe_service.dart';
import 'package:aplec/widgets/swipe_card_draggable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

class _MockSwipeService extends Mock implements SwipeService {}

class _MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

class _MockApiService extends Mock implements ApiService {}

const _events = [
  EventModel(
    id: '1',
    title: 'Event A',
    date: '2026-05-01',
    imageUrl: '',
    location: 'BCN',
    category: 'Festa',
    description: 'Descripció de prova',
  ),
  EventModel(
    id: '2',
    title: 'Event B',
    date: '2026-06-01',
    imageUrl: '',
    location: 'BCN',
    category: 'Música',
    description: 'Descripció de prova',
  ),
];

Widget _buildTestApp({
  required _MockSwipeService swipe,
  _MockApiServiceFiltros? filtros,
  _MockApiService? api,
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

  final a = api ?? _MockApiService();
  if (api == null) {
    when(
      () => a.get(any()),
    ).thenAnswer((_) async => http.Response('{"detail":"Not found"}', 404));
  }

  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => SwipeProvider(service: swipe)),
      ChangeNotifierProvider(
        create: (_) => EventProvider(filtrosService: f, apiService: a),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('ca'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ca'), Locale('es'), Locale('en')],
      home: const SwipeFeedScreen(),
    ),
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

    expect(find.text('No hi ha més esdeveniments per ara'), findsOneWidget);
    expect(find.text('Actualitzar'), findsOneWidget);
  });

  // TC-IT-DISC-18
  testWidgets('TC-IT-DISC-18: swipe-up abre overlay con título del evento', (
    tester,
  ) async {
    when(() => mockSwipe.getFeed()).thenAnswer((_) async => _events);

    await tester.pumpWidget(_buildTestApp(swipe: mockSwipe));
    await tester.pumpAndSettle();

    await tester.fling(
      find.byType(SwipeCardDraggable),
      const Offset(0, -200),
      600,
    );
    await tester.pumpAndSettle();

    expect(find.text('Descarta'), findsOneWidget);
  });

  // TC-IT-DISC-19
  testWidgets('TC-IT-DISC-19: botón X del overlay cierra el overlay', (
    tester,
  ) async {
    when(() => mockSwipe.getFeed()).thenAnswer((_) async => _events);

    await tester.pumpWidget(_buildTestApp(swipe: mockSwipe));
    await tester.pumpAndSettle();

    await tester.fling(
      find.byType(SwipeCardDraggable),
      const Offset(0, -200),
      600,
    );
    await tester.pumpAndSettle();
    expect(find.text('Descarta'), findsOneWidget);

    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is Icon && w.icon == Icons.close && w.color == Colors.white,
      ),
    );
    // AnimationController records _startTime on its FIRST tick, not when
    // reverse() is called. Pump pattern:
    //   pump()      → first tick at T₀ (sets _startTime, elapsed = 0)
    //   pump(350ms) → second tick at T₀+350ms, elapsed = 350ms > 300ms → complete
    //                 → _dismiss resumes, onClose called, Overlay.setState queued
    //   pump()      → Overlay.setState rebuild flushes → entry removed
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(find.text('Descarta'), findsNothing);
  });

  // TC-IT-DISC-20
  testWidgets("TC-IT-DISC-20: botón Like del overlay llama a swipe like", (
    tester,
  ) async {
    when(() => mockSwipe.getFeed()).thenAnswer((_) async => _events);

    await tester.pumpWidget(_buildTestApp(swipe: mockSwipe));
    await tester.pumpAndSettle();

    await tester.fling(
      find.byType(SwipeCardDraggable),
      const Offset(0, -200),
      600,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("M'agrada"));
    await tester.pump();

    verify(
      () => mockSwipe.postSwipe(eventId: '1', direction: 'like'),
    ).called(1);
  });

  // TC-IT-DISC-21
  testWidgets(
    'TC-IT-DISC-21: botón Dislike del overlay llama a swipe dislike',
    (tester) async {
      when(() => mockSwipe.getFeed()).thenAnswer((_) async => _events);

      await tester.pumpWidget(_buildTestApp(swipe: mockSwipe));
      await tester.pumpAndSettle();

      await tester.fling(
        find.byType(SwipeCardDraggable),
        const Offset(0, -200),
        600,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Descarta'));
      await tester.pump();

      verify(
        () => mockSwipe.postSwipe(eventId: '1', direction: 'dislike'),
      ).called(1);
    },
  );
}
