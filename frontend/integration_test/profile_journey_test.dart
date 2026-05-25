/// Tests de integración — Journey de perfil (TC-IT-PROF-01 a TC-IT-PROF-29)
///
/// Cubre: ProfileScreen (username, secciones, navegación, edición, logout),
/// SavedEventsScreen (estados loading/vacío/datos/error),
/// CreatePrivateEventScreen (campos, validación, submit, back),
/// MyEventsScreen (loading, AppBar, error, refresh) y
/// ManageRequestsScreen (loading, AppBar, solicitudes, accept/reject).
// ignore_for_file: avoid_print

import 'dart:async';

import 'package:aplec/models/event_model.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/screens/my_events_screen.dart';
import 'package:aplec/screens/private_event_hub_screen.dart';
import 'package:aplec/screens/profile_screen.dart';
import 'package:aplec/screens/saved_events/saved_events_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'helpers/test_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthService mockAuth;
  late MockSavedEventService mockSaved;
  late MockApiServiceFiltros mockFiltros;
  late MockPrivateEventService mockPrivate;

  setUpAll(() async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
    await markOnboardingSeenForTest();
  });

  setUp(() {
    suppressNetworkImageErrors();
    mockAuth = MockAuthService();
    mockSaved = MockSavedEventService();
    mockFiltros = MockApiServiceFiltros();
    mockPrivate = MockPrivateEventService();
    setupDefaultAuthMocks(mockAuth);
    stubSavedEvents(mockSaved);
    stubFilteredEvents(mockFiltros, events: testEvents);
  });

  /// Helper: navega al tab de Perfil.
  Future<void> goToProfile(WidgetTester tester) async {
    await tester.pumpWidget(
      buildAppFromMain(
        mockAuth: mockAuth,
        mockSaved: mockSaved,
        mockFiltros: mockFiltros,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perfil').last);
    await tester.pumpAndSettle();
  }

  // ══════════════════════════════════════════════════════════════════
  // Grupo: ProfileScreen
  // ══════════════════════════════════════════════════════════════════

  group('ProfileScreen', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-01: ProfileScreen muestra el username del usuario
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Equivalence Class válida: usuario con username → texto visible
    testWidgets(
      'TC-IT-PROF-01: ProfileScreen muestra el username del usuario autenticado',
      (tester) async {
        await goToProfile(tester);

        expect(find.text(testUser.username!), findsWidgets);

        print(
          'TC-IT-PROF-01 PASSED: username "${testUser.username}" visible en perfil',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-02: Sección "MIS LISTAS" muestra tiles esperados
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-PROF-02: sección "MIS LISTAS" muestra Guardados, Próximos e Historial',
      (tester) async {
        await goToProfile(tester);

        expect(find.text('Guardados'), findsWidgets);
        expect(find.text('Próximos'), findsWidgets);
        expect(find.text('Historial'), findsWidgets);

        print('TC-IT-PROF-02 PASSED: tiles de "MIS LISTAS" visibles');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-03: Sección "CREADOR" muestra tiles esperados
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-PROF-03: sección "CREADOR" muestra Mis eventos y Escáner QR',
      (tester) async {
        await goToProfile(tester);

        expect(find.text('Mis eventos'), findsOneWidget);
        expect(find.text('Escáner QR'), findsOneWidget);

        print('TC-IT-PROF-03 PASSED: tiles de sección "CREADOR" visibles');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-04: Tap en "Guardados" navega a SavedEventsScreen
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-PROF-04: tap en "Guardados" navega a SavedEventsScreen',
      (tester) async {
        await goToProfile(tester);

        await tester.tap(find.text('Guardados').last);
        await tester.pumpAndSettle();

        expect(find.byType(SavedEventsScreen), findsOneWidget);

        print('TC-IT-PROF-04 PASSED: navegación a SavedEventsScreen correcta');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-05: Tap en "Mis eventos" navega a MyEventsScreen
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets('TC-IT-PROF-05: tap en "Mis eventos" navega a MyEventsScreen', (
      tester,
    ) async {
      await goToProfile(tester);

      await tester.tap(find.text('Mis eventos'));
      await tester.pumpAndSettle();

      expect(find.byType(MyEventsScreen), findsOneWidget);

      print('TC-IT-PROF-05 PASSED: navegación a MyEventsScreen correcta');
    });

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-06: Tap en "Editar perfil" abre BottomSheet de edición
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-PROF-06: tap en "Editar perfil" abre BottomSheet con campo de usuario',
      (tester) async {
        await goToProfile(tester);

        await tester.scrollUntilVisible(
          find.text('Editar perfil'),
          50,
          scrollable: find.descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Editar perfil'));
        await tester.pumpAndSettle();

        expect(find.text('Nombre de usuario'), findsWidgets);
        expect(find.text('Guardar cambios'), findsOneWidget);

        print('TC-IT-PROF-06 PASSED: BottomSheet de edición de perfil visible');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-07: Botón "Cerrar Sesión" visible con icono de logout
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-PROF-07: botón "Cerrar Sesión" visible con icono de logout',
      (tester) async {
        await goToProfile(tester);

        await tester.scrollUntilVisible(
          find.text('Cerrar Sesión'),
          100,
          scrollable: find.descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          ),
        );

        expect(find.text('Cerrar Sesión'), findsOneWidget);
        expect(find.byIcon(Icons.logout), findsOneWidget);

        print('TC-IT-PROF-07 PASSED: botón "Cerrar Sesión" con icono visible');
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: SavedEventsScreen
  // ══════════════════════════════════════════════════════════════════

  group('SavedEventsScreen', () {
    Widget buildSavedScreen(MockSavedEventService s) =>
        ChangeNotifierProvider<SavedEventsProvider>(
          create: (_) => SavedEventsProvider(service: s),
          child: const MaterialApp(home: SavedEventsScreen()),
        );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-08: Loading indicator visible al inicio
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    testWidgets(
      'TC-IT-PROF-08: CircularProgressIndicator visible durante la carga',
      (tester) async {
        final completer = Completer<List<EventModel>>();
        when(
          () => mockSaved.getSavedEvents(),
        ).thenAnswer((_) => completer.future);

        await tester.pumpWidget(buildSavedScreen(mockSaved));
        await tester.pump();
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        completer.complete([]);
        await tester.pumpAndSettle();

        print(
          'TC-IT-PROF-08 PASSED: spinner visible durante carga de guardados',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-09: Estado vacío muestra mensaje correcto
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    testWidgets(
      'TC-IT-PROF-09: estado vacío muestra "Aún no tienes eventos guardados"',
      (tester) async {
        stubSavedEvents(mockSaved, events: []);

        await tester.pumpWidget(buildSavedScreen(mockSaved));
        await tester.pumpAndSettle();

        expect(find.text('Aún no tienes eventos guardados'), findsOneWidget);

        print('TC-IT-PROF-09 PASSED: mensaje de estado vacío visible');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-10: Tarjetas con títulos cuando hay eventos guardados
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    testWidgets(
      'TC-IT-PROF-10: tarjetas de eventos guardados muestran títulos',
      (tester) async {
        stubSavedEvents(mockSaved, events: List<EventModel>.from(testEvents));

        await tester.pumpWidget(buildSavedScreen(mockSaved));
        await tester.pumpAndSettle();

        expect(find.text(testEvents.first.title), findsOneWidget);

        print('TC-IT-PROF-10 PASSED: tarjetas de eventos guardados visibles');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-11: Estado de error muestra botón "Reintentar"
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class inválida
    testWidgets('TC-IT-PROF-11: estado de error muestra botón "Reintentar"', (
      tester,
    ) async {
      stubSavedEvents(mockSaved, throwError: true);

      await tester.pumpWidget(buildSavedScreen(mockSaved));
      await tester.pumpAndSettle();

      expect(find.text('Reintentar'), findsOneWidget);

      print(
        'TC-IT-PROF-11 PASSED: botón "Reintentar" visible en estado de error',
      );
    });
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: CreatePrivateEventScreen
  // ══════════════════════════════════════════════════════════════════

  group('CreatePrivateEventScreen', () {
    /// Navega a CreatePrivateEventScreen vía FAB en HomeScreen.
    Future<void> navigateToCreate(WidgetTester tester) async {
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
    }

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-12: Formulario muestra todos los campos esperados
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-PROF-12: CreatePrivateEventScreen muestra campos de título, descripción y fechas',
      (tester) async {
        await navigateToCreate(tester);

        expect(find.text('Crear evento privado'), findsWidgets);
        expect(find.text('Titulo *'), findsOneWidget);
        expect(find.text('Descripcion'), findsOneWidget);
        expect(find.textContaining('Inicio:'), findsOneWidget);
        expect(find.text('Latitud *'), findsOneWidget);
        expect(find.text('Longitud *'), findsOneWidget);

        print(
          'TC-IT-PROF-12 PASSED: todos los campos del formulario de creación visibles',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-13: Título vacío al hacer submit — error de validación
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    testWidgets(
      'TC-IT-PROF-13: submit con título vacío muestra "El titulo es obligatorio"',
      (tester) async {
        await navigateToCreate(tester);

        final submitBtn = find.widgetWithText(
          ElevatedButton,
          'Crear evento privado',
        );
        await tester.ensureVisible(submitBtn);
        await tester.pump();
        await tester.tap(submitBtn);
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.textContaining('titulo es obligatorio'), findsOneWidget);

        print('TC-IT-PROF-13 PASSED: validación de título vacío funciona');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-14: Submit con datos válidos no crashea la app
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    testWidgets(
      'TC-IT-PROF-14: submit con datos válidos maneja el ciclo sin crashear',
      (tester) async {
        await navigateToCreate(tester);

        await tester.enterText(
          find.widgetWithText(TextField, 'Titulo *'),
          'Cercavila de Primavera',
        );
        await tester.pump();

        final submitBtn = find.widgetWithText(
          ElevatedButton,
          'Crear evento privado',
        );
        await tester.ensureVisible(submitBtn);
        await tester.pump();
        await tester.tap(submitBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // La pantalla no debe haber crasheado
        expect(find.text('Crear evento privado'), findsWidgets);

        print('TC-IT-PROF-14 PASSED: submit no genera crash en la app');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-15: Botón back devuelve a la pantalla anterior
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-PROF-15: botón de retroceso vuelve desde CreatePrivateEventScreen',
      (tester) async {
        await navigateToCreate(tester);

        expect(find.text('Crear evento privado'), findsWidgets);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.text('Crear evento privado'), findsNothing);

        print(
          'TC-IT-PROF-15 PASSED: botón back vuelve desde CreatePrivateEventScreen',
        );
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: MyEventsScreen
  // ══════════════════════════════════════════════════════════════════

  group('MyEventsScreen', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-16: AppBar muestra "Mis eventos"
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets('TC-IT-PROF-16: AppBar muestra el título "Mis eventos"', (
      tester,
    ) async {
      stubMyEvents(mockPrivate);
      await tester.pumpWidget(buildMyEventsScreen(mockPrivate));
      await tester.pump();

      expect(find.text('Mis eventos'), findsOneWidget);

      print('TC-IT-PROF-16 PASSED: AppBar "Mis eventos" visible');
    });

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-17: Spinner de carga visible al inicio
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    testWidgets(
      'TC-IT-PROF-17: CircularProgressIndicator visible durante la carga inicial',
      (tester) async {
        final completer = Completer<List<Map<String, dynamic>>>();
        when(
          () => mockPrivate.getMyEvents(),
        ).thenAnswer((_) => completer.future);

        await tester.pumpWidget(buildMyEventsScreen(mockPrivate));
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        completer.complete([]);
        await tester.pumpAndSettle();

        print(
          'TC-IT-PROF-17 PASSED: spinner visible al iniciar carga de MyEventsScreen',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-18: MyEventsScreen muestra lista de eventos del mock
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    testWidgets(
      'TC-IT-PROF-18: MyEventsScreen muestra el título del evento del servicio mockeado',
      (tester) async {
        stubMyEvents(mockPrivate, events: [testOwnedEventRaw]);
        await tester.pumpWidget(buildMyEventsScreen(mockPrivate));
        await tester.pumpAndSettle();

        expect(find.text(testOwnedEvent.title), findsWidgets);

        print(
          'TC-IT-PROF-18 PASSED: evento de MyEventsScreen visible con mock',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-19: RefreshIndicator presente
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box (smoke)
    testWidgets(
      'TC-IT-PROF-19: RefreshIndicator presente en el árbol de la pantalla',
      (tester) async {
        stubMyEvents(mockPrivate);
        await tester.pumpWidget(buildMyEventsScreen(mockPrivate));
        await tester.pump();

        expect(find.byType(RefreshIndicator), findsOneWidget);

        print(
          'TC-IT-PROF-19 PASSED: RefreshIndicator presente en MyEventsScreen',
        );
      },
    );

    testWidgets('TC-IT-PROF-20: tap en evento abre PrivateEventHubScreen', (
      tester,
    ) async {
      stubMyEvents(mockPrivate, events: [testOwnedEventRaw]);
      await tester.pumpWidget(buildMyEventsScreen(mockPrivate));
      await tester.pumpAndSettle();

      await tester.tap(find.text(testOwnedEvent.title));
      await tester.pumpAndSettle();

      expect(find.byType(PrivateEventHubScreen), findsOneWidget);

      print('TC-IT-PROF-20 PASSED: navegación a PrivateEventHubScreen');
    });
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: ManageRequestsScreen
  // ══════════════════════════════════════════════════════════════════

  group('ManageRequestsScreen', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-20: AppBar muestra "Gestion de solicitudes"
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-PROF-20: AppBar muestra el título "Gestion de solicitudes"',
      (tester) async {
        stubReceivedRequests(mockPrivate);
        await tester.pumpWidget(buildManageRequestsScreen(mockPrivate));
        await tester.pump();

        expect(find.text('Gestion de solicitudes'), findsOneWidget);

        print('TC-IT-PROF-20 PASSED: AppBar "Gestion de solicitudes" visible');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-21: Spinner de carga visible al inicio
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    testWidgets(
      'TC-IT-PROF-21: CircularProgressIndicator visible durante la carga inicial',
      (tester) async {
        final completer = Completer<List<Map<String, dynamic>>>();
        when(
          () => mockPrivate.getReceivedRequests(any()),
        ).thenAnswer((_) => completer.future);

        await tester.pumpWidget(buildManageRequestsScreen(mockPrivate));
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        completer.complete([]);
        await tester.pumpAndSettle();

        print(
          'TC-IT-PROF-21 PASSED: spinner visible al iniciar carga de ManageRequestsScreen',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-22: Pantalla monta con eventoUsuarioId y eventTitle
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-PROF-22: pantalla monta correctamente con parámetros del constructor',
      (tester) async {
        stubReceivedRequests(mockPrivate);
        await tester.pumpWidget(buildManageRequestsScreen(mockPrivate));
        await tester.pumpAndSettle();

        expect(find.text('Gestion de solicitudes'), findsOneWidget);
        expect(find.byType(RefreshIndicator), findsOneWidget);

        print(
          'TC-IT-PROF-22 PASSED: ManageRequestsScreen monta con parámetros correctos',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-23: Pantalla estable tras error de red
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class inválida
    testWidgets(
      'TC-IT-PROF-23: pantalla no genera crash tras error de conexión',
      (tester) async {
        stubReceivedRequests(mockPrivate, throwError: true);
        await tester.pumpWidget(buildManageRequestsScreen(mockPrivate));
        await tester.pumpAndSettle();

        expect(find.text('Gestion de solicitudes'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        print(
          'TC-IT-PROF-23 PASSED: ManageRequestsScreen estable tras error de red',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-24: ManageRequestsScreen muestra solicitudes del mock
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    testWidgets(
      'TC-IT-PROF-24: ManageRequestsScreen muestra solicitudes recibidas del mock',
      (tester) async {
        stubReceivedRequests(
          mockPrivate,
          requests: [
            {'id': 10, 'solicitante': 5},
            {'id': 11, 'solicitante': 6},
          ],
        );
        await tester.pumpWidget(buildManageRequestsScreen(mockPrivate));
        await tester.pumpAndSettle();

        expect(find.text('Usuario #5'), findsOneWidget);
        expect(find.text('Usuario #6'), findsOneWidget);

        print(
          'TC-IT-PROF-24 PASSED: solicitudes visibles en ManageRequestsScreen',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-25: Aceptar solicitud llama a respondToRequest con 'aceptada'
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-PROF-25: aceptar solicitud llama a respondToRequest con estado="aceptada"',
      (tester) async {
        stubReceivedRequests(
          mockPrivate,
          requests: [
            {'id': 10, 'solicitante': 5},
          ],
        );
        when(
          () => mockPrivate.respondToRequest(
            eventoUsuarioId: any(named: 'eventoUsuarioId'),
            solicitudId: any(named: 'solicitudId'),
            estado: any(named: 'estado'),
          ),
        ).thenAnswer((_) async => {'success': true});

        await tester.pumpWidget(buildManageRequestsScreen(mockPrivate));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Aceptar'));
        await tester.pumpAndSettle();

        verify(
          () => mockPrivate.respondToRequest(
            eventoUsuarioId: 42,
            solicitudId: 10,
            estado: 'aceptada',
          ),
        ).called(1);

        print(
          'TC-IT-PROF-25 PASSED: respondToRequest llamado con estado="aceptada"',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-PROF-26: Rechazar solicitud llama a respondToRequest con 'rechazada'
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    testWidgets(
      'TC-IT-PROF-26: rechazar solicitud llama a respondToRequest con estado="rechazada"',
      (tester) async {
        stubReceivedRequests(
          mockPrivate,
          requests: [
            {'id': 10, 'solicitante': 5},
          ],
        );
        when(
          () => mockPrivate.respondToRequest(
            eventoUsuarioId: any(named: 'eventoUsuarioId'),
            solicitudId: any(named: 'solicitudId'),
            estado: any(named: 'estado'),
          ),
        ).thenAnswer((_) async => {'success': true});

        await tester.pumpWidget(buildManageRequestsScreen(mockPrivate));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Rechazar'));
        await tester.pumpAndSettle();

        verify(
          () => mockPrivate.respondToRequest(
            eventoUsuarioId: 42,
            solicitudId: 10,
            estado: 'rechazada',
          ),
        ).called(1);

        print(
          'TC-IT-PROF-26 PASSED: respondToRequest llamado con estado="rechazada"',
        );
      },
    );
  });
}
