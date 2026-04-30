/// Tests de integración — Journey de descubrimiento (TC-IT-DISC-01 a TC-IT-DISC-17)
///
/// Cubre los flujos de descubrimiento de eventos: HomeScreen (campo de
/// búsqueda, loading, cards, FAB), overlay de búsqueda, EventDetailScreen
/// (título, fecha, ubicación, categoría, botones público/privado) y
/// SwipeFeedScreen (cards, drag thresholds).
// ignore_for_file: avoid_print

import 'dart:async';

import 'package:aplec/models/event_model.dart';
import 'package:aplec/providers/swipe_provider.dart';
import 'package:aplec/screens/create_private_event_screen.dart';
import 'package:aplec/screens/event_detail_screen.dart';
import 'package:aplec/screens/swipe_feed/mock_events.dart';
import 'package:aplec/screens/swipe_feed/swipe_feed_screen.dart';
import 'package:aplec/utils/constants.dart';
import 'package:aplec/widgets/swipe_card_draggable.dart';
import 'package:aplec/widgets/swipe_card_stack.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'helpers/test_helpers.dart';

// ── Fixtures para EventDetailScreen ─────────────────────────────────────────

const EventModel _publicEvent = EventModel(
  id: 'det1',
  title: 'Fira de Sant Medir',
  date: '2026-03-03',
  imageUrl: '',
  location: 'Gràcia, Barcelona',
  category: 'Festes i tradicions',
  price: 0.0,
  isPrivate: false,
);

const EventModel _privateEvent = EventModel(
  id: 'det2',
  title: 'Assaig de Gegants',
  date: '2026-05-15',
  imageUrl: '',
  location: 'Sarrià, Barcelona',
  category: 'Cultura popular',
  price: 3.0,
  isPrivate: true,
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthService mockAuth;
  late MockSavedEventService mockSaved;
  late MockApiServiceFiltros mockFiltros;

  setUpAll(() async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
    await markOnboardingSeenForTest();
  });

  setUp(() {
    suppressNetworkImageErrors();
    mockAuth = MockAuthService();
    mockSaved = MockSavedEventService();
    mockFiltros = MockApiServiceFiltros();
    setupDefaultAuthMocks(mockAuth);
    stubSavedEvents(mockSaved);
    stubFilteredEvents(mockFiltros, events: testEvents);
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: HomeScreen
  // ══════════════════════════════════════════════════════════════════

  group('HomeScreen', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-01: HomeScreen contiene campo de búsqueda
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Equivalence Class válida: HomeScreen cargada → barra de búsqueda visible
    testWidgets('TC-IT-DISC-01: HomeScreen tiene campo de búsqueda', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildAppFromMain(
          mockAuth: mockAuth,
          mockSaved: mockSaved,
          mockFiltros: mockFiltros,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.decoration?.hintText?.toLowerCase().contains('buscar') ??
                  false),
        ),
        findsOneWidget,
      );

      print('TC-IT-DISC-01 PASSED: campo de búsqueda visible en HomeScreen');
    });

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-02: Loading indicator visible mientras los eventos cargan
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    // Verifica el estado de carga inicial (isLoading=true) antes de resolución
    testWidgets(
      'TC-IT-DISC-02: CircularProgressIndicator visible durante la carga de eventos',
      (tester) async {
        final completer = Completer<List<EventModel>>();
        final slowFiltros = MockApiServiceFiltros();
        when(
          () => slowFiltros.getFilteredEvents(
            categorias: any(named: 'categorias'),
            ciudad: any(named: 'ciudad'),
            comarca: any(named: 'comarca'),
            fechaDesde: any(named: 'fechaDesde'),
            fechaHasta: any(named: 'fechaHasta'),
            precioMax: any(named: 'precioMax'),
            esGratuito: any(named: 'esGratuito'),
            search: any(named: 'search'),
          ),
        ).thenAnswer((_) => completer.future);

        await tester.pumpWidget(
          buildAppFromMain(
            mockAuth: mockAuth,
            mockSaved: mockSaved,
            mockFiltros: slowFiltros,
          ),
        );
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsWidgets);

        completer.complete(testEvents);
        await tester.pumpAndSettle();

        print(
          'TC-IT-DISC-02 PASSED: CircularProgressIndicator visible durante la carga',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-03: Cards de eventos visibles después de la carga
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    // Input: mock devuelve testEvents → cards con títulos visibles
    testWidgets(
      'TC-IT-DISC-03: cards de eventos con títulos visibles tras carga exitosa',
      (tester) async {
        await tester.pumpWidget(
          buildAppFromMain(
            mockAuth: mockAuth,
            mockSaved: mockSaved,
            mockFiltros: mockFiltros,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(testEvents.first.title), findsWidgets);

        print('TC-IT-DISC-03 PASSED: cards de eventos con títulos visibles');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-04: FAB "Crear evento" visible en HomeScreen
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Verifica presencia del FloatingActionButton de creación de evento
    testWidgets('TC-IT-DISC-04: FAB "Crear evento" visible en HomeScreen', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildAppFromMain(
          mockAuth: mockAuth,
          mockSaved: mockSaved,
          mockFiltros: mockFiltros,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Crear evento'), findsOneWidget);

      print('TC-IT-DISC-04 PASSED: FAB "Crear evento" visible');
    });

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-05: Tap en FAB navega a CreatePrivateEventScreen
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Verifica la integración FAB ↔ Navigator ↔ CreatePrivateEventScreen
    testWidgets(
      'TC-IT-DISC-05: tap en FAB "Crear evento" navega a CreatePrivateEventScreen',
      (tester) async {
        await tester.pumpWidget(
          buildAppFromMain(
            mockAuth: mockAuth,
            mockSaved: mockSaved,
            mockFiltros: mockFiltros,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Crear evento'));
        await tester.pumpAndSettle();

        expect(find.byType(CreatePrivateEventScreen), findsOneWidget);
        expect(find.text('Crear evento privado'), findsWidgets);

        print('TC-IT-DISC-05 PASSED: FAB navega a CreatePrivateEventScreen');
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: Búsqueda
  // ══════════════════════════════════════════════════════════════════

  group('Búsqueda', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-06: Borrar texto de búsqueda elimina el overlay
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    // Input: query = "" → no se muestra overlay de resultados
    testWidgets(
      'TC-IT-DISC-06: campo de búsqueda vacío no muestra overlay de resultados',
      (tester) async {
        await tester.pumpWidget(
          buildAppFromMain(
            mockAuth: mockAuth,
            mockSaved: mockSaved,
            mockFiltros: mockFiltros,
          ),
        );
        await tester.pumpAndSettle();

        final searchField = find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.decoration?.hintText?.toLowerCase().contains('buscar') ??
                  false),
        );

        await tester.enterText(searchField, 'fira');
        await tester.pump(const Duration(milliseconds: 100));
        await tester.enterText(searchField, '');
        await tester.pump();

        expect(find.text(AppStrings.appTitle), findsOneWidget);

        print(
          'TC-IT-DISC-06 PASSED: overlay de búsqueda desaparece con texto vacío',
        );
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: EventDetailScreen
  // ══════════════════════════════════════════════════════════════════

  group('EventDetailScreen', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-07: EventDetailScreen muestra el título del evento
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Equivalence Class válida: evento cargado → título visible en SliverAppBar
    testWidgets(
      'TC-IT-DISC-07: EventDetailScreen muestra el título del evento',
      (tester) async {
        await tester.pumpWidget(
          buildScreenWithAuth(EventDetailScreen(event: _publicEvent), mockAuth),
        );
        await tester.pumpAndSettle();

        expect(find.text(_publicEvent.title), findsWidgets);

        print('TC-IT-DISC-07 PASSED: título del evento visible');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-08: EventDetailScreen muestra fecha, ubicación y categoría
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-DISC-08: EventDetailScreen muestra fecha, ubicación y categoría',
      (tester) async {
        await tester.pumpWidget(
          buildScreenWithAuth(EventDetailScreen(event: _publicEvent), mockAuth),
        );
        await tester.pumpAndSettle();

        expect(find.text('Fecha inicio'), findsOneWidget);
        expect(find.text(_publicEvent.date), findsOneWidget);
        expect(find.text('Ubicación'), findsOneWidget);
        expect(find.text(_publicEvent.location), findsOneWidget);
        expect(find.text('Categoría'), findsOneWidget);
        expect(find.text(_publicEvent.category), findsOneWidget);

        print('TC-IT-DISC-08 PASSED: fecha, ubicación y categoría visibles');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-09: Evento público muestra botón "Reservar / Entradas"
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    // Input: isPrivate = false → botón de reserva visible
    testWidgets(
      'TC-IT-DISC-09: evento público muestra botón "Reservar / Entradas"',
      (tester) async {
        await tester.pumpWidget(
          buildScreenWithAuth(
            const EventDetailScreen(event: _publicEvent, isPrivate: false),
            mockAuth,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Reservar / Entradas'), findsOneWidget);
        expect(find.text('Solicitar unirse'), findsNothing);

        print(
          'TC-IT-DISC-09 PASSED: botón de reserva visible para evento público',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-10: Evento privado muestra botón "Solicitar unirse"
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    // Input: isPrivate = true → botón de solicitud visible
    testWidgets(
      'TC-IT-DISC-10: evento privado muestra botón "Solicitar unirse"',
      (tester) async {
        await tester.pumpWidget(
          buildScreenWithAuth(
            const EventDetailScreen(event: _privateEvent, isPrivate: true),
            mockAuth,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Solicitar unirse'), findsOneWidget);
        expect(find.text('Reservar / Entradas'), findsNothing);

        print(
          'TC-IT-DISC-10 PASSED: botón de solicitud visible para evento privado',
        );
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: SwipeFeed
  // ══════════════════════════════════════════════════════════════════

  group('SwipeFeed', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-11: SwipeFeedScreen renderiza un SwipeCardStack
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Equivalence Class válida: pantalla cargada → stack de cards visible
    testWidgets('TC-IT-DISC-11: SwipeFeedScreen renderiza un SwipeCardStack', (
      tester,
    ) async {
      final mockSwipe = MockSwipeService();
      when(() => mockSwipe.getFeed()).thenAnswer((_) async => mockSwipeEvents);

      await tester.pumpWidget(
        ChangeNotifierProvider<SwipeProvider>(
          create: (_) => SwipeProvider(service: mockSwipe),
          child: const MaterialApp(home: SwipeFeedScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SwipeCardStack), findsOneWidget);

      print('TC-IT-DISC-11 PASSED: SwipeCardStack visible en SwipeFeedScreen');
    });

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-12: Card superior muestra el título del primer evento
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-DISC-12: card superior muestra título del primer evento de mockSwipeEvents',
      (tester) async {
        final mockSwipe = MockSwipeService();
        when(
          () => mockSwipe.getFeed(),
        ).thenAnswer((_) async => mockSwipeEvents);

        await tester.pumpWidget(
          ChangeNotifierProvider<SwipeProvider>(
            create: (_) => SwipeProvider(service: mockSwipe),
            child: const MaterialApp(home: SwipeFeedScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(mockSwipeEvents.first.title), findsWidgets);

        print('TC-IT-DISC-12 PASSED: título del primer evento visible en card');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-13: Drag derecho ≥ 350px dispara onSwipeRight
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    // Valor límite superior: 350px → callback ejecutado
    testWidgets(
      'TC-IT-DISC-13: drag derecho de 350px dispara swipe right (umbral exacto)',
      (tester) async {
        int swipeRightCount = 0;
        int swipeLeftCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SwipeCardStack(
                  events: mockSwipeEvents,
                  topIndex: 0,
                  onSwipeRight: () => swipeRightCount++,
                  onSwipeLeft: () => swipeLeftCount++,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardCenter = tester.getCenter(find.byType(SwipeCardStack));
        await tester.dragFrom(cardCenter, const Offset(350, 0));
        await tester.pumpAndSettle();

        expect(swipeRightCount, 1);
        expect(swipeLeftCount, 0);

        print('TC-IT-DISC-13 PASSED: drag 350px derecho dispara onSwipeRight');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-14: Drag izquierdo ≥ 350px dispara onSwipeLeft
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    // Valor límite superior: -350px → callback ejecutado
    testWidgets(
      'TC-IT-DISC-14: drag izquierdo de 350px dispara swipe left (umbral exacto)',
      (tester) async {
        int swipeRightCount = 0;
        int swipeLeftCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SwipeCardStack(
                  events: mockSwipeEvents,
                  topIndex: 0,
                  onSwipeRight: () => swipeRightCount++,
                  onSwipeLeft: () => swipeLeftCount++,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardCenter = tester.getCenter(find.byType(SwipeCardStack));
        await tester.dragFrom(cardCenter, const Offset(-350, 0));
        await tester.pumpAndSettle();

        expect(swipeLeftCount, 1);
        expect(swipeRightCount, 0);

        print('TC-IT-DISC-14 PASSED: drag 350px izquierdo dispara onSwipeLeft');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-15: Drag de 349px NO dispara callback (bajo umbral)
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    // Valor límite inferior: 349px < 350px → tarjeta vuelve, sin callback
    testWidgets(
      'TC-IT-DISC-15: drag de 349px no supera el umbral y no dispara callbacks',
      (tester) async {
        int swipeRightCount = 0;
        int swipeLeftCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SwipeCardStack(
                  events: mockSwipeEvents,
                  topIndex: 0,
                  onSwipeRight: () => swipeRightCount++,
                  onSwipeLeft: () => swipeLeftCount++,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardCenter = tester.getCenter(find.byType(SwipeCardStack));
        await tester.dragFrom(cardCenter, const Offset(349, 0));
        await tester.pumpAndSettle();

        expect(swipeRightCount, 0);
        expect(swipeLeftCount, 0);

        print('TC-IT-DISC-15 PASSED: drag 349px no dispara ningún callback');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-16: Arrastrar derecha desplaza visualmente la tarjeta
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Verifica que durante el drag la tarjeta se mueve (Transform aplicado)
    testWidgets(
      'TC-IT-DISC-16: arrastrar la card hacia la derecha desplaza visualmente',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SwipeCardStack(
                  events: mockSwipeEvents,
                  topIndex: 0,
                  onSwipeRight: () {},
                  onSwipeLeft: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardCenter = tester.getCenter(find.byType(SwipeCardStack));
        final gesture = await tester.startGesture(cardCenter);
        await gesture.moveBy(const Offset(150, 0));
        await tester.pump();

        // Transform.translate no cambia el layout (getCenter devuelve siempre lo mismo),
        // por eso comprobamos la traslación X directamente en la matrix del Transform.
        // storage[12] es la componente X de traslación en una Matrix4 column-major.
        final translateWidget = tester.firstWidget<Transform>(
          find.descendant(
            of: find.byType(SwipeCardDraggable),
            matching: find.byType(Transform),
          ),
        );
        expect(translateWidget.transform.storage[12], greaterThan(0));

        await gesture.up();
        await tester.pumpAndSettle();

        print(
          'TC-IT-DISC-16 PASSED: card se desplaza visualmente durante el drag',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-DISC-17: SwipeFeedScreen accesible desde tab "Descubrir"
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Verifica la integración BottomNavigationBar → SwipeFeedScreen
    testWidgets('TC-IT-DISC-17: tab "Descubrir" muestra SwipeFeedScreen', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildAppFromMain(
          mockAuth: mockAuth,
          mockSaved: mockSaved,
          mockFiltros: mockFiltros,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Descubrir').last);
      await tester.pumpAndSettle();

      expect(find.byType(SwipeFeedScreen), findsOneWidget);

      print(
        'TC-IT-DISC-17 PASSED: SwipeFeedScreen accesible desde tab Descubrir',
      );
    });
  });
}
