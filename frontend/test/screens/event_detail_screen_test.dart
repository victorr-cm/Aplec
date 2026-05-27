import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/chat_model.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/providers/chat_provider.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/screens/chat_screen.dart';
import 'package:aplec/screens/event_detail_screen.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:aplec/services/chat_service.dart';
import 'package:aplec/services/event_service.dart';
import 'package:aplec/services/saved_event_service.dart';

class MockApiService extends Mock implements ApiService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

class MockSavedEventService extends Mock implements SavedEventService {}

class MockChatService extends Mock implements ChatService {}

class MockAuthService extends Mock implements AuthService {}

class MockUrlLauncher extends Mock
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {}

class FakeLaunchOptions extends Fake implements LaunchOptions {}

const _testEvent = EventModel(
  id: '42',
  title: 'Festival Test',
  date: '2026-06-01',
  imageUrl: '',
  location: 'Barcelona',
  category: 'Música',
);

String _todayDate() => DateTime.now().toIso8601String().split('T').first;

Map<String, dynamic> _detailedEventJson(String id) {
  final today = _todayDate();
  return {
    'id': int.parse(id),
    'titulo': 'Festival Test',
    'subtitulo': 'Subtítulo del evento',
    'descripcion': 'Descripción detallada del evento',
    'fecha_inicio': today,
    'fecha_fin': today,
    'imagen_url': '',
    'ubicacion': {'ciudad': 'Barcelona', 'direccion': 'Carrer Example 1'},
    'categorias': [
      {'nombre': 'Música'},
    ],
    'precio': 15.0,
    'es_gratuito': false,
  };
}

void _stubChatAndAuth(MockChatService mockChat, MockAuthService mockAuth) {
  when(() => mockAuth.getCurrentUser()).thenAnswer((_) async => null);
  when(() => mockChat.getChatHistory(any())).thenAnswer(
    (_) async =>
        ChatHistoryResponse(messages: [], hasMore: false, canModerate: false),
  );
  when(
    () => mockChat.connectWebSocket(
      eventoId: any(named: 'eventoId'),
      onMessage: any(named: 'onMessage'),
      onError: any(named: 'onError'),
      onDone: any(named: 'onDone'),
    ),
  ).thenAnswer((_) async {});
  when(() => mockChat.sendReadUpdate()).thenReturn(null);
  when(() => mockChat.closeConnection()).thenAnswer((_) async {});
  when(() => mockChat.isConnected).thenReturn(true);
  when(() => mockChat.sendMessage(any())).thenReturn(null);
  when(() => mockChat.sendTypingIndicator(any())).thenReturn(null);
}

void _configureDefaultApiMocks(
  MockApiService mockApi,
  EventModel event, {
  bool attending = false,
  String? attendanceStatus,
  bool loadDetailedEvent = false,
}) {
  when(
    () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
  ).thenAnswer((invocation) async {
    final path = invocation.positionalArguments[0] as String;
    if (path == '/eventos/${event.id}/' && loadDetailedEvent) {
      return http.Response(
        jsonEncode(_detailedEventJson(event.id)),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (path == '/eventos/asistencias/${event.id}/') {
      if (attending) {
        final body = attendanceStatus != null
            ? jsonEncode({'status': attendanceStatus})
            : '{}';
        return http.Response(body, 200);
      }
      return http.Response('{}', 404);
    }
    return http.Response('{}', 404);
  });

  when(
    () => mockApi.post(any(), any(), requiresAuth: any(named: 'requiresAuth')),
  ).thenAnswer((_) async => http.Response('{}', 201));

  when(
    () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
  ).thenAnswer((_) async => http.Response('', 204));
}

Widget _buildScreen({required bool isAttending, bool isSaved = false}) {
  return _buildScreenWithEvent(
    _testEvent,
    isAttending: isAttending,
    isSaved: isSaved,
  );
}

Widget _buildScreenWithEvent(
  EventModel event, {
  required bool isAttending,
  bool isSaved = false,
  bool isPrivate = false,
  String? tokenQr,
  bool tokenQrUsat = false,
  bool attendingFromApi = false,
  String? attendanceStatus,
  bool loadDetailedEvent = false,
  void Function(MockApiService mockApi)? configureApi,
}) {
  final mockApi = MockApiService();
  final mockFiltros = MockApiServiceFiltros();
  final mockSavedService = MockSavedEventService();
  final mockChatService = MockChatService();
  final mockAuthService = MockAuthService();

  _configureDefaultApiMocks(
    mockApi,
    event,
    attending: attendingFromApi || isAttending,
    attendanceStatus: attendanceStatus,
    loadDetailedEvent: loadDetailedEvent,
  );
  configureApi?.call(mockApi);
  _stubChatAndAuth(mockChatService, mockAuthService);

  final savedEvent = EventModel(
    id: event.id,
    title: event.title,
    date: event.date,
    imageUrl: event.imageUrl,
    location: event.location,
    category: event.category,
  );
  when(
    () => mockSavedService.getSavedEvents(),
  ).thenAnswer((_) async => isSaved ? [savedEvent] : []);
  when(() => mockSavedService.saveEvent(any())).thenAnswer((_) async {});
  when(() => mockSavedService.removeSavedEvent(any())).thenAnswer((_) async {});

  final eventProvider = EventProvider(
    apiService: mockApi,
    filtrosService: mockFiltros,
  );
  final savedProvider = SavedEventsProvider(service: mockSavedService);
  final eventService = EventService.forTesting(mockApi);

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<EventProvider>.value(value: eventProvider),
      ChangeNotifierProvider<SavedEventsProvider>.value(value: savedProvider),
      ChangeNotifierProvider(
        create: (_) => ChatProvider(chatService: mockChatService),
      ),
      ChangeNotifierProvider(
        create: (_) => AuthProvider(authService: mockAuthService),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: EventDetailScreen(
        event: event,
        isAttending: isAttending,
        isPrivate: isPrivate,
        tokenQr: tokenQr,
        tokenQrUsat: tokenQrUsat,
        eventService: eventService,
      ),
    ),
  );
}

void _largeViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  late MockUrlLauncher mockUrlLauncher;

  setUpAll(() {
    registerFallbackValue(FakeLaunchOptions());
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  setUp(() {
    mockUrlLauncher = MockUrlLauncher();
    UrlLauncherPlatform.instance = mockUrlLauncher;
  });

  group('EventDetailScreen — isAttending flag', () {
    testWidgets('TC-EDS-01: shows Apuntarse button when isAttending is false', (
      tester,
    ) async {
      await tester.pumpWidget(_buildScreen(isAttending: false));
      await tester.pump(); // allow initState async

      expect(find.text('Apuntarse'), findsOneWidget);
      expect(find.text('Cancelar inscripción'), findsNothing);
    });

    testWidgets(
      'TC-EDS-02: shows Cancelar inscripción button when isAttending is true',
      (tester) async {
        await tester.pumpWidget(_buildScreen(isAttending: true));
        await tester.pump();

        expect(find.text('Cancelar inscripción'), findsOneWidget);
        expect(find.text('Apuntarse'), findsNothing);
      },
    );

    testWidgets('TC-EDS-03: tapping cancel button shows confirmation dialog', (
      tester,
    ) async {
      _largeViewport(tester);

      await tester.pumpWidget(_buildScreen(isAttending: true));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Cancelar inscripción'));
      await tester.tap(find.text('Cancelar inscripción'));
      await tester.pumpAndSettle();

      // Dialog body text
      expect(
        find.text(
          '¿Seguro que quieres cancelar tu inscripción en este evento?',
        ),
        findsOneWidget,
      );
    });
  });

  group('EventDetailScreen — Ticket Button Redirection', () {
    testWidgets('TC-EDS-04: redirects to urlEntrades if available', (
      tester,
    ) async {
      _largeViewport(tester);

      const eventWithEntrades = EventModel(
        id: '43',
        title: 'Event with Tickets',
        date: '2026-06-01',
        imageUrl: '',
        location: 'Barcelona',
        category: 'Música',
        urlEntrades: 'https://tickets.example.com',
        urlWeb: 'https://web.example.com',
        isPrivate: false,
      );

      when(
        () => mockUrlLauncher.launchUrl(any(), any()),
      ).thenAnswer((_) async => true);

      await tester.pumpWidget(
        _buildScreenWithEvent(eventWithEntrades, isAttending: false),
      );
      await tester.pump();

      await tester.ensureVisible(find.text('Reservar / Entradas'));
      await tester.tap(find.text('Reservar / Entradas'));
      await tester.pumpAndSettle();

      verify(
        () => mockUrlLauncher.launchUrl('https://tickets.example.com', any()),
      ).called(1);
    });

    testWidgets('TC-EDS-05: redirects to urlWeb if urlEntrades is empty/null', (
      tester,
    ) async {
      _largeViewport(tester);

      const eventWithWeb = EventModel(
        id: '44',
        title: 'Event with Web Only',
        date: '2026-06-01',
        imageUrl: '',
        location: 'Barcelona',
        category: 'Música',
        urlWeb: 'https://web.example.com',
        isPrivate: false,
      );

      when(
        () => mockUrlLauncher.launchUrl(any(), any()),
      ).thenAnswer((_) async => true);

      await tester.pumpWidget(
        _buildScreenWithEvent(eventWithWeb, isAttending: false),
      );
      await tester.pump();

      await tester.ensureVisible(find.text('Reservar / Entradas'));
      await tester.tap(find.text('Reservar / Entradas'));
      await tester.pumpAndSettle();

      verify(
        () => mockUrlLauncher.launchUrl('https://web.example.com', any()),
      ).called(1);
    });

    testWidgets(
      'TC-EDS-06: shows Coming soon snackbar if neither url is available',
      (tester) async {
        _largeViewport(tester);

        const eventNoUrls = EventModel(
          id: '45',
          title: 'Event No Urls',
          date: '2026-06-01',
          imageUrl: '',
          location: 'Barcelona',
          category: 'Música',
          isPrivate: false,
        );

        await tester.pumpWidget(
          _buildScreenWithEvent(eventNoUrls, isAttending: false),
        );
        await tester.pump();

        await tester.ensureVisible(find.text('Reservar / Entradas'));
        await tester.tap(find.text('Reservar / Entradas'));
        await tester.pumpAndSettle();

        expect(
          find.text('Este evento no tiene ninguna web asociada.'),
          findsOneWidget,
        );
        verifyNever(() => mockUrlLauncher.launchUrl(any(), any()));
      },
    );
  });

  group('EventDetailScreen — bookmark button', () {
    testWidgets(
      'TC-EDS-07: shows bookmark_border icon when event is not saved',
      (tester) async {
        await tester.pumpWidget(
          _buildScreen(isAttending: false, isSaved: false),
        );
        await tester.pump();

        expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
        expect(find.byIcon(Icons.bookmark), findsNothing);
      },
    );

    testWidgets(
      'TC-EDS-08: shows filled bookmark icon when event is already saved',
      (tester) async {
        await tester.pumpWidget(
          _buildScreen(isAttending: false, isSaved: true),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.bookmark), findsOneWidget);
        expect(find.byIcon(Icons.bookmark_border), findsNothing);
      },
    );
  });

  group('EventDetailScreen — detailed content and interactions', () {
    testWidgets('TC-EDS-09: loads detailed event and shows subtitle', (
      tester,
    ) async {
      _largeViewport(tester);

      await tester.pumpWidget(
        _buildScreenWithEvent(
          _testEvent,
          isAttending: false,
          loadDetailedEvent: true,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Subtítulo del evento'), findsOneWidget);
      expect(find.text('Descripción detallada del evento'), findsOneWidget);
      expect(find.text('15.0€'), findsOneWidget);
    });

    testWidgets('TC-EDS-10: tapping bookmark saves event', (tester) async {
      await tester.pumpWidget(_buildScreen(isAttending: false, isSaved: false));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.bookmark_border));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.bookmark), findsOneWidget);
    });

    testWidgets('TC-EDS-11: tapping bookmark removes saved event', (
      tester,
    ) async {
      await tester.pumpWidget(_buildScreen(isAttending: false, isSaved: true));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.bookmark));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
    });

    testWidgets('TC-EDS-12: register attendance shows calendar dialog', (
      tester,
    ) async {
      _largeViewport(tester);

      final todayEvent = EventModel(
        id: '42',
        title: 'Festival Test',
        date: _todayDate(),
        imageUrl: '',
        location: 'Barcelona',
        category: 'Música',
      );

      await tester.pumpWidget(
        _buildScreenWithEvent(todayEvent, isAttending: false),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.ensureVisible(find.text('Apuntarse'));
      await tester.tap(find.text('Apuntarse'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('¿Guardar en Google Calendar?'), findsOneWidget);
    });

    testWidgets('TC-EDS-13: cancel attendance calls delete endpoint', (
      tester,
    ) async {
      _largeViewport(tester);
      late MockApiService mockApi;

      await tester.pumpWidget(
        _buildScreenWithEvent(
          _testEvent,
          isAttending: true,
          attendingFromApi: true,
          configureApi: (api) => mockApi = api,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.ensureVisible(find.text('Cancelar inscripción'));
      await tester.tap(find.text('Cancelar inscripción'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Confirmar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      verify(
        () => mockApi.delete('/eventos/asistencias/42/', requiresAuth: true),
      ).called(1);
    });

    testWidgets('TC-EDS-14: private event with token shows QR button', (
      tester,
    ) async {
      _largeViewport(tester);

      await tester.pumpWidget(
        _buildScreenWithEvent(
          _testEvent,
          isAttending: false,
          isPrivate: true,
          tokenQr: 'QR-TOKEN-123',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ver entrada'), findsOneWidget);
    });

    testWidgets('TC-EDS-15: private event request access calls API', (
      tester,
    ) async {
      _largeViewport(tester);
      late MockApiService mockApi;

      await tester.pumpWidget(
        _buildScreenWithEvent(
          _testEvent,
          isAttending: false,
          isPrivate: true,
          configureApi: (api) => mockApi = api,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.ensureVisible(find.text('Solicitar unirse'));
      await tester.tap(find.text('Solicitar unirse'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      verify(
        () => mockApi.post(
          '/eventos-privados/42/solicitar/',
          {},
          requiresAuth: true,
        ),
      ).called(1);
    });

    testWidgets('TC-EDS-16: shows validated banner when check-in is done', (
      tester,
    ) async {
      _largeViewport(tester);

      final todayEvent = EventModel(
        id: '42',
        title: 'Festival Test',
        date: _todayDate(),
        imageUrl: '',
        location: 'Barcelona',
        category: 'Música',
      );

      await tester.pumpWidget(
        _buildScreenWithEvent(
          todayEvent,
          isAttending: true,
          attendingFromApi: true,
          attendanceStatus: 'completada',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Asistencia validada ✓'), findsOneWidget);
    });

    testWidgets('TC-EDS-17: chat button opens ChatScreen', (tester) async {
      _largeViewport(tester);

      await tester.pumpWidget(_buildScreen(isAttending: false));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Chat del evento'));
      await tester.tap(find.text('Chat del evento'));
      await tester.pumpAndSettle();

      expect(find.byType(ChatScreen), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('TC-EDS-18: dismisses calendar dialog with No', (tester) async {
      _largeViewport(tester);

      final todayEvent = EventModel(
        id: '42',
        title: 'Festival Test',
        date: _todayDate(),
        imageUrl: '',
        location: 'Barcelona',
        category: 'Música',
      );

      await tester.pumpWidget(
        _buildScreenWithEvent(todayEvent, isAttending: false),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.ensureVisible(find.text('Apuntarse'));
      await tester.tap(find.text('Apuntarse'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('No, gracias'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('¿Guardar en Google Calendar?'), findsNothing);
    });
  });
}
