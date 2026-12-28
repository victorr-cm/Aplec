import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:mocktail/mocktail.dart';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/owned_event_model.dart';
import 'package:aplec/screens/edit_private_event_screen.dart';
import 'package:aplec/screens/participants_screen.dart';
import 'package:aplec/screens/private_event_hub_screen.dart';
import 'package:aplec/screens/qr_scanner_screen.dart';
import 'package:aplec/services/private_event_service.dart';

class MockPrivateEventService extends Mock implements PrivateEventService {}

class _TestNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> pushedRoutes = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushedRoutes.add(route);
  }
}

Widget _wrap(Widget child, {NavigatorObserver? observer}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: const [Locale('es')],
    locale: const Locale('es'),
    navigatorObservers: observer != null ? [observer] : [],
    home: child,
  );
}

const _privateEvent = OwnedEventModel(
  eventoUsuarioId: 7,
  eventoId: 99,
  title: 'Festa Privada',
  description: '',
  fechaInicio: null,
  fechaFin: null,
  maxParticipantes: 10,
  visibilidad: 'privado',
);

const _publicEvent = OwnedEventModel(
  eventoUsuarioId: 8,
  eventoId: 60,
  title: 'Festival Públic',
  description: '',
  fechaInicio: null,
  fechaFin: null,
  maxParticipantes: 100,
  visibilidad: 'publico',
);

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockPrivateEventService mockService;

  setUp(() {
    mockService = MockPrivateEventService();
    when(() => mockService.getReceivedRequests(any())).thenAnswer(
      (_) async => [
        {'id': 1, 'estado': 'pendiente'},
        {'id': 2, 'estado': 'pendiente'},
      ],
    );
    when(() => mockService.getParticipants(any())).thenAnswer(
      (_) async => [
        {'id': 3, 'estado': 'aceptada'},
      ],
    );
  });

  testWidgets('TC-HUB-01: private hub shows five action tiles', (tester) async {
    await tester.pumpWidget(
      _wrap(PrivateEventHubScreen(event: _privateEvent, service: mockService)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Festa Privada'), findsOneWidget);
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    expect(find.byIcon(Icons.people_outline), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.byIcon(Icons.share_rounded), findsOneWidget);
    expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
  });

  testWidgets('TC-HUB-02: public hub shows only edit action', (tester) async {
    await tester.pumpWidget(
      _wrap(PrivateEventHubScreen(event: _publicEvent, service: mockService)),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.byIcon(Icons.inbox_outlined), findsNothing);
    expect(find.byIcon(Icons.qr_code_scanner), findsNothing);
    expect(find.byIcon(Icons.share_rounded), findsNothing);
  });

  testWidgets('TC-HUB-03: tap solicitudes opens ParticipantsScreen tab 0', (
    tester,
  ) async {
    final observer = _TestNavigatorObserver();

    await tester.pumpWidget(
      _wrap(
        PrivateEventHubScreen(event: _privateEvent, service: mockService),
        observer: observer,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('hub-action-requests')));
    await tester.pumpAndSettle();

    expect(find.byType(ParticipantsScreen), findsOneWidget);
    final screen = tester.widget<ParticipantsScreen>(
      find.byType(ParticipantsScreen),
    );
    expect(screen.initialTabIndex, 0);
  });

  testWidgets(
    'TC-HUB-04: tap escanear pushes QrScannerScreen with eventoUsuarioId 7',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final observer = _TestNavigatorObserver();

      await tester.pumpWidget(
        _wrap(
          PrivateEventHubScreen(event: _privateEvent, service: mockService),
          observer: observer,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('hub-action-scan')));
      await tester.pumpAndSettle();

      expect(find.byType(QrScannerScreen), findsOneWidget);
      final screen = tester.widget<QrScannerScreen>(
        find.byType(QrScannerScreen),
      );
      expect(screen.eventoId, 7);
      expect(screen.eventoId, isNot(99));
    },
  );

  testWidgets('TC-HUB-05: tap edit pushes EditPrivateEventScreen', (
    tester,
  ) async {
    final observer = _TestNavigatorObserver();

    await tester.pumpWidget(
      _wrap(
        PrivateEventHubScreen(event: _privateEvent, service: mockService),
        observer: observer,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(EditPrivateEventScreen), findsOneWidget);
  });
}
