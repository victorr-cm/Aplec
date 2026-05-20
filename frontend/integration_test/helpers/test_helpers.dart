/// Helpers compartidos para todos los tests de integración de L'APLEC.
///
/// Provee: clases mock, datos de prueba, funciones de setup y builders de widgets.
// ignore_for_file: avoid_print

import 'package:aplec/models/event_model.dart';
import 'package:aplec/models/owned_event_model.dart';
import 'package:aplec/models/user_model.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/providers/badge_provider.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/providers/notification_provider.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/providers/swipe_provider.dart';
import 'package:aplec/screens/login_screen.dart';
import 'package:aplec/screens/main_screen.dart';
import 'package:aplec/screens/manage_requests_screen.dart';
import 'package:aplec/screens/my_events_screen.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:aplec/services/badge_service.dart';
import 'package:aplec/services/private_event_service.dart';
import 'package:aplec/services/saved_event_service.dart';
import 'package:aplec/services/swipe_service.dart';
import 'package:aplec/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

// ─── Mock classes ─────────────────────────────────────────────────────────────

class MockAuthService extends Mock implements AuthService {}

class MockSavedEventService extends Mock implements SavedEventService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

class MockPrivateEventService extends Mock implements PrivateEventService {}

class MockSwipeService extends Mock implements SwipeService {}

class MockBadgeService extends Mock implements BadgeService {}

class MockNotificationService extends Mock implements NotificationService {}

// ─── Pantalla stub para rutas de navegación ───────────────────────────────────

class StubScreen extends StatelessWidget {
  final String label;
  const StubScreen(this.label, {super.key});

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(label)));
}

// ─── Datos de prueba ──────────────────────────────────────────────────────────

final UserModel testUser = UserModel(
  id: 1,
  email: 'test@aplec.cat',
  username: 'testuser',
  avatar: null,
);

const List<EventModel> testEvents = [
  EventModel(
    id: '1',
    title: 'Fira de Santa Llúcia',
    date: '2026-12-13',
    imageUrl: '',
    location: 'Barcelona',
    category: 'Festes',
    price: 0.0,
  ),
  EventModel(
    id: '2',
    title: 'Castellers de la Mercè',
    date: '2026-09-24',
    imageUrl: '',
    location: 'Barcelona',
    category: 'Tradicions',
    price: 5.0,
  ),
  EventModel(
    id: '3',
    title: 'Sant Jordi a les Rambles',
    date: '2026-04-23',
    imageUrl: '',
    location: 'Barcelona',
    category: 'Festes',
    price: 0.0,
  ),
  EventModel(
    id: '4',
    title: 'Patum de Berga',
    date: '2026-06-04',
    imageUrl: '',
    location: 'Berga',
    category: 'Tradicions',
    price: 2.0,
  ),
];

// ─── Funciones de setup de mocks ──────────────────────────────────────────────

/// Configura AuthService con usuario autenticado como testUser.
void setupDefaultAuthMocks(MockAuthService mockAuth) {
  when(() => mockAuth.getCurrentUser()).thenAnswer((_) async => testUser);
  when(() => mockAuth.logout()).thenAnswer((_) async => true);
}

/// Configura AuthService para que el usuario NO esté autenticado.
void setupUnauthenticated(MockAuthService mockAuth) {
  when(() => mockAuth.getCurrentUser()).thenAnswer((_) async => null);
}

/// Configura el servicio de filtros para devolver los eventos dados (o testEvents
/// por defecto) para cualquier combinación de filtros.
void stubFilteredEvents(
  MockApiServiceFiltros mockFiltros, {
  List<EventModel>? events,
}) {
  when(
    () => mockFiltros.getFilteredEvents(
      categorias: any(named: 'categorias'),
      ciudad: any(named: 'ciudad'),
      comarca: any(named: 'comarca'),
      fechaDesde: any(named: 'fechaDesde'),
      fechaHasta: any(named: 'fechaHasta'),
      precioMax: any(named: 'precioMax'),
      esGratuito: any(named: 'esGratuito'),
      search: any(named: 'search'),
    ),
  ).thenAnswer((_) async => events ?? testEvents);
}

/// Configura el servicio de eventos guardados para devolver [events] o lanzar
/// excepción si [throwError] es verdadero.
void stubSavedEvents(
  MockSavedEventService mockSaved, {
  List<EventModel>? events,
  bool throwError = false,
}) {
  if (throwError) {
    when(
      () => mockSaved.getSavedEvents(),
    ).thenThrow(Exception('Error de prueba'));
  } else {
    when(
      () => mockSaved.getSavedEvents(),
    ).thenAnswer((_) async => events ?? []);
  }
}

/// Escribe en flutter_secure_storage la clave de onboarding para el usuario
/// de prueba (id=1), de modo que MainScreen no muestre el diálogo de gustos.
Future<void> markOnboardingSeenForTest() async {
  const storage = FlutterSecureStorage();
  await storage.write(key: 'gustos_onboarding_seen_v4_1', value: 'seen');
}

// ─── Supresión de errores de imagen en tests ─────────────────────────────────

/// Instala un handler de FlutterError que ignora excepciones asíncronas de
/// carga de imágenes de red (HandshakeException, SocketException). Llamar en
/// [setUp] de tests que rendericen pantallas con [NetworkImage].
void suppressNetworkImageErrors() {
  final previous = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    final lib = details.library ?? '';
    final err = details.exception.toString();
    if (lib.contains('image') ||
        err.contains('HandshakeException') ||
        err.contains('SocketException') ||
        err.contains('Connection terminated') ||
        err.contains('Connection refused')) {
      return;
    }
    previous?.call(details);
  };
}

// ─── Builders de widgets ──────────────────────────────────────────────────────

/// App montada en [LoginScreen] con providers mockeados.
/// El test es responsable de stubear [mockAuth.getCurrentUser()] antes de llamar
/// a [tester.pumpWidget].
Widget buildAppFromLogin(MockAuthService mockAuth) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(authService: mockAuth),
      ),
      ChangeNotifierProvider<EventProvider>(create: (_) => EventProvider()),
      ChangeNotifierProvider<SavedEventsProvider>(
        create: (_) => SavedEventsProvider(),
      ),
    ],
    child: MaterialApp(
      home: const LoginScreen(),
      routes: {
        '/register': (_) => const StubScreen('Registro'),
        '/location_permission': (_) => const StubScreen('Permiso ubicación'),
        '/home': (_) => const StubScreen('Pantalla principal'),
      },
    ),
  );
}

/// App montada en [MainScreen] (estado autenticado).
/// Requiere mocks preconfigurados: [mockAuth] → testUser, [mockFiltros] y [mockSaved]
/// stubeados. [mockPrivateEvent] es opcional; si no se pasa, se crea uno interno
/// con respuesta vacía para que [NotificationProvider] no haga llamadas reales.
Widget buildAppFromMain({
  required MockAuthService mockAuth,
  required MockSavedEventService mockSaved,
  required MockApiServiceFiltros mockFiltros,
  MockPrivateEventService? mockPrivateEvent,
  MockSwipeService? mockSwipe,
  MockNotificationService? mockNotification,
}) {
  // Llamado aquí (dentro del cuerpo del test) para envolver el handler del
  // binding, que se instala al inicio de cada test body. Así el HandshakeException
  // de CachedNetworkImageProvider queda suprimido sin necesitar anotarlo en cada test.
  suppressNetworkImageErrors();

  final privateService = mockPrivateEvent ?? MockPrivateEventService();
  if (mockPrivateEvent == null) {
    when(() => privateService.getMyEvents()).thenAnswer((_) async => []);
  }

  final swipeService = mockSwipe ?? MockSwipeService();
  if (mockSwipe == null) {
    when(() => swipeService.getFeed()).thenAnswer((_) async => []);
  }

  final badgeService = MockBadgeService();
  when(() => badgeService.fetchBadges()).thenAnswer((_) async => null);

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(authService: mockAuth),
      ),
      ChangeNotifierProvider<EventProvider>(
        create: (_) => EventProvider(filtrosService: mockFiltros),
      ),
      ChangeNotifierProvider<SavedEventsProvider>(
        create: (_) => SavedEventsProvider(service: mockSaved),
      ),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => NotificationProvider(
          service: mockNotification ?? MockNotificationService(),
        ),
      ),
      ChangeNotifierProvider<SwipeProvider>(
        create: (_) => SwipeProvider(service: swipeService),
      ),
      ChangeNotifierProvider<BadgeProvider>(
        create: (_) => BadgeProvider(badgeService: badgeService),
      ),
    ],
    child: MaterialApp(
      initialRoute: '/main',
      routes: {
        '/main': (_) => const MainScreen(),
        '/': (_) => const StubScreen('Login'),
      },
    ),
  );
}

/// Pantalla individual envuelta en los providers mínimos necesarios.
/// Útil para tests de pantallas que solo requieren [AuthProvider] y [EventProvider].
Widget buildScreenWithAuth(
  Widget screen,
  MockAuthService mockAuth, {
  MockSavedEventService? mockSaved,
}) {
  final providers = <ChangeNotifierProvider>[
    ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(authService: mockAuth),
    ),
    ChangeNotifierProvider<EventProvider>(create: (_) => EventProvider()),
  ];

  if (mockSaved != null) {
    providers.add(
      ChangeNotifierProvider<SavedEventsProvider>(
        create: (_) => SavedEventsProvider(service: mockSaved),
      ),
    );
  }

  return MultiProvider(
    providers: providers,
    child: MaterialApp(home: screen),
  );
}

/// Pantalla individual con [SavedEventsProvider] mockeado (sin AuthProvider).
/// Útil para tests de SavedEventsScreen.
Widget buildSavedEventsScreen(MockSavedEventService mockSaved) {
  return ChangeNotifierProvider<SavedEventsProvider>(
    create: (_) => SavedEventsProvider(service: mockSaved),
    child: const MaterialApp(
      home: Scaffold(body: Center(child: Text('dummy'))),
    ),
  );
}

/// Configura [MockPrivateEventService] para que [getMyEvents] devuelva los
/// eventos dados (o lista vacía por defecto). Si [throwError] es true, lanza
/// una excepción.
void stubMyEvents(
  MockPrivateEventService mockService, {
  List<Map<String, dynamic>>? events,
  bool throwError = false,
}) {
  if (throwError) {
    when(() => mockService.getMyEvents()).thenThrow(Exception('Error de red'));
  } else {
    when(() => mockService.getMyEvents()).thenAnswer((_) async => events ?? []);
  }
  when(() => mockService.getEventDetail(any())).thenAnswer(
    (_) async => {
      'titulo': testOwnedEvent.title,
      'descripcion': '',
      'fecha_inicio': '2026-06-01',
      'fecha_fin': null,
    },
  );
  when(
    () => mockService.getReceivedRequests(any()),
  ).thenAnswer((_) async => []);
  when(() => mockService.getParticipants(any())).thenAnswer((_) async => []);
}

/// Configura [MockPrivateEventService] para que [getReceivedRequests] devuelva
/// los datos dados (o lista vacía). Si [throwError] lanza excepción.
void stubReceivedRequests(
  MockPrivateEventService mockService, {
  List<Map<String, dynamic>>? requests,
  bool throwError = false,
}) {
  if (throwError) {
    when(
      () => mockService.getReceivedRequests(any()),
    ).thenThrow(Exception('Error de red'));
  } else {
    when(
      () => mockService.getReceivedRequests(any()),
    ).thenAnswer((_) async => requests ?? []);
  }
}

/// [MyEventsScreen] montada con servicio mockeado en un MaterialApp mínimo.
Widget buildMyEventsScreen(MockPrivateEventService mockService) {
  return MaterialApp(home: MyEventsScreen(service: mockService));
}

/// [ManageRequestsScreen] montada con servicio mockeado.
Widget buildManageRequestsScreen(
  MockPrivateEventService mockService, {
  int eventoUsuarioId = 42,
  String eventTitle = 'Cercavila de Primavera',
}) {
  return MaterialApp(
    home: ManageRequestsScreen(
      eventoUsuarioId: eventoUsuarioId,
      eventTitle: eventTitle,
      service: mockService,
    ),
  );
}

/// Datos de prueba — evento de OwnedEventModel para tests de MyEventsScreen.
final OwnedEventModel testOwnedEvent = OwnedEventModel(
  eventoUsuarioId: 1,
  eventoId: 10,
  title: 'Cercavila de Primavera',
  description: 'Descripción del evento',
  fechaInicio: DateTime(2026, 6, 1),
  fechaFin: DateTime(2026, 6, 2),
  maxParticipantes: 20,
  visibilidad: 'privado',
);

/// Raw map equivalente a [testOwnedEvent] para stubearlo en [getMyEvents].
final Map<String, dynamic> testOwnedEventRaw = {
  'id': 1,
  'evento_id': 10,
  'titulo': 'Cercavila de Primavera',
  'descripcion': 'Descripción del evento',
  'fecha_inicio': '2026-06-01',
  'fecha_fin': '2026-06-02',
  'max_participantes': 20,
  'visibilidad': 'privado',
  'imagen_url': null,
  'categorias': [
    {'nombre': 'Música'},
  ],
  'ubicacion': {'ciudad': 'Barcelona', 'direccion': 'Plaça Major'},
};
