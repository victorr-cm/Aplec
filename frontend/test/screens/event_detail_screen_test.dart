import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/screens/event_detail_screen.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/services/saved_event_service.dart';

class MockApiService extends Mock implements ApiService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

class MockSavedEventService extends Mock implements SavedEventService {}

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
}) {
  final mockApi = MockApiService();
  final mockFiltros = MockApiServiceFiltros();
  final mockSavedService = MockSavedEventService();

  when(
    () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
  ).thenAnswer((_) async => http.Response('{}', 404));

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

  final eventProvider = EventProvider(
    apiService: mockApi,
    filtrosService: mockFiltros,
  );
  final savedProvider = SavedEventsProvider(service: mockSavedService);

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<EventProvider>.value(value: eventProvider),
      ChangeNotifierProvider<SavedEventsProvider>.value(value: savedProvider),
    ],
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: EventDetailScreen(event: event, isAttending: isAttending),
    ),
  );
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
      // The button sits below the 300px SliverAppBar — enlarge viewport to make it tappable.
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildScreen(isAttending: true));
      await tester.pump();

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
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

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
}
