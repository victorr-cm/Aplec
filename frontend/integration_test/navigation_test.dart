/// Tests de integración — Navegación principal por tabs (TC-IT-17 a TC-IT-20)
///
/// Verifica que MainScreen renderiza correctamente la barra de navegación
/// inferior y que cambiar de tab muestra el contenido de la pantalla destino.
// ignore_for_file: avoid_print

import 'package:aplec/screens/swipe_feed/swipe_feed_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers/test_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthService mockAuth;
  late MockSavedEventService mockSaved;
  late MockApiServiceFiltros mockFiltros;

  setUpAll(() async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
    // Marcar onboarding como visto para que MainScreen no lance peticiones
    // de categorías ni muestre el diálogo de gustos en estos tests.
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

  // ─────────────────────────────────────────────────────────────────
  // TC-IT-17: MainScreen renderiza BottomNavigationBar con 5 ítems
  // ─────────────────────────────────────────────────────────────────
  // Tipo: Integration Test — Black-box
  // Equivalence Class válida: usuario autenticado → 5 tabs visibles
  testWidgets(
    'TC-IT-17: MainScreen muestra BottomNavigationBar con 5 ítems',
    (tester) async {
      await tester.pumpWidget(
        buildAppFromMain(
          mockAuth: mockAuth,
          mockSaved: mockSaved,
          mockFiltros: mockFiltros,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BottomNavigationBar), findsOneWidget);

      final navBar = tester.widget<BottomNavigationBar>(
        find.byType(BottomNavigationBar),
      );
      expect(navBar.items.length, 5);

      print('TC-IT-17 PASSED: BottomNavigationBar con 5 ítems visible');
    },
  );

  // ─────────────────────────────────────────────────────────────────
  // TC-IT-18: Labels de los 5 tabs correctos
  // ─────────────────────────────────────────────────────────────────
  // Tipo: Integration Test — Black-box
  // Verifica texto de cada tab según AppStrings
  testWidgets(
    'TC-IT-18: labels de los tabs son Inicio, Descubrir, Mapa, Album cultural, Perfil',
    (tester) async {
      await tester.pumpWidget(
        buildAppFromMain(
          mockAuth: mockAuth,
          mockSaved: mockSaved,
          mockFiltros: mockFiltros,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Inicio'), findsWidgets);
      expect(find.text('Descubrir'), findsWidgets);
      expect(find.text('Mapa'), findsWidgets);
      expect(find.text('Album cultural'), findsWidgets);
      expect(find.text('Perfil'), findsWidgets);

      print('TC-IT-18 PASSED: todos los labels de tabs son correctos');
    },
  );

  // ─────────────────────────────────────────────────────────────────
  // TC-IT-19: Tap en tab Perfil muestra contenido de ProfileScreen
  // ─────────────────────────────────────────────────────────────────
  // Tipo: Integration Test — Black-box
  // Verifica que la sección "MIS LISTAS" de ProfileScreen es visible
  testWidgets(
    'TC-IT-19: tap en tab "Perfil" muestra secciones de ProfileScreen',
    (tester) async {
      await tester.pumpWidget(
        buildAppFromMain(
          mockAuth: mockAuth,
          mockSaved: mockSaved,
          mockFiltros: mockFiltros,
        ),
      );
      await tester.pumpAndSettle();

      // Tap en el tab Perfil (último ítem)
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();

      // ProfileScreen muestra secciones de lista
      expect(find.text('Guardados'), findsWidgets);
      expect(find.text('Mis eventos'), findsOneWidget);

      print('TC-IT-19 PASSED: ProfileScreen visible tras tap en tab Perfil');
    },
  );

  // ─────────────────────────────────────────────────────────────────
  // TC-IT-20: Tap en tab Descubrir muestra SwipeFeedScreen
  // ─────────────────────────────────────────────────────────────────
  // Tipo: Integration Test — Black-box (smoke test)
  // Verifica que SwipeFeedScreen se renderiza al seleccionar tab Descubrir
  testWidgets(
    'TC-IT-20: tap en tab "Descubrir" muestra SwipeFeedScreen',
    (tester) async {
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

      // SwipeFeedScreen muestra un AppBar con título "Descubrir"
      expect(find.byType(SwipeFeedScreen), findsOneWidget);

      print('TC-IT-20 PASSED: SwipeFeedScreen visible tras tap en Descubrir');
    },
  );
}
