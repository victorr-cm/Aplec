import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/screens/my_events_screen.dart';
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

Widget _buildTestable(Widget child, {_TestNavigatorObserver? observer}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: const [Locale('ca'), Locale('es'), Locale('en')],
    locale: const Locale('es'),
    navigatorObservers: observer != null ? [observer] : [],
    home: child,
  );
}

Future<void> _openHubFromList(WidgetTester tester) async {
  await tester.tap(find.text('Festa Privada'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockPrivateEventService mockService;

  setUp(() {
    mockService = MockPrivateEventService();
    when(
      () => mockService.getReceivedRequests(any()),
    ).thenAnswer((_) async => []);
    when(() => mockService.getParticipants(any())).thenAnswer((_) async => []);
  });

  group('MyEventsScreen — hub navigation', () {
    testWidgets(
      'TC-MES-HUB-01: tapping event card opens PrivateEventHubScreen',
      (tester) async {
        when(() => mockService.getMyEvents()).thenAnswer(
          (_) async => [
            {
              'id': 5,
              'evento_id': 50,
              'titulo': 'Festa Privada',
              'visibilidad': 'privado',
              'max_participantes': 10,
              'fecha_inicio': '2026-06-01',
              'fecha_fin': null,
              'descripcion': '',
              'imagen_url': null,
              'ocultar_fechas': false,
              'es_permanente': false,
              'modalidad': null,
              'ubicacion': {
                'direccion': 'C/ Major 1',
                'ciudad': 'BCN',
                'codigo_postal': '08001',
              },
            },
          ],
        );

        await tester.pumpWidget(
          _buildTestable(MyEventsScreen(service: mockService)),
        );
        await tester.pumpAndSettle();

        await _openHubFromList(tester);

        expect(find.byType(PrivateEventHubScreen), findsOneWidget);
        expect(find.byIcon(Icons.share), findsNothing);
      },
    );

    testWidgets('TC-D1-1: share action available in hub for private event', (
      tester,
    ) async {
      when(() => mockService.getMyEvents()).thenAnswer(
        (_) async => [
          {
            'id': 5,
            'evento_id': 50,
            'titulo': 'Festa Privada',
            'visibilidad': 'privado',
            'max_participantes': 10,
            'fecha_inicio': '2026-06-01',
            'fecha_fin': null,
            'descripcion': '',
            'imagen_url': null,
            'ocultar_fechas': false,
            'es_permanente': false,
            'modalidad': null,
            'ubicacion': {'direccion': 'C/ Major 1', 'ciudad': 'BCN'},
          },
        ],
      );

      await tester.pumpWidget(
        _buildTestable(MyEventsScreen(service: mockService)),
      );
      await tester.pumpAndSettle();
      await _openHubFromList(tester);

      expect(find.byIcon(Icons.share_rounded), findsOneWidget);
    });

    testWidgets('TC-D1-2: public event hub has no share action', (
      tester,
    ) async {
      when(() => mockService.getMyEvents()).thenAnswer(
        (_) async => [
          {
            'id': 6,
            'evento_id': 60,
            'titulo': 'Festival Públic',
            'visibilidad': 'publico',
            'max_participantes': 100,
            'fecha_inicio': '2026-06-01',
            'fecha_fin': null,
            'descripcion': '',
            'imagen_url': null,
            'ocultar_fechas': false,
            'es_permanente': false,
            'modalidad': null,
            'ubicacion': {'direccion': 'C/ Nou 5', 'ciudad': 'Barcelona'},
          },
        ],
      );

      await tester.pumpWidget(
        _buildTestable(MyEventsScreen(service: mockService)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Festival Públic'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.share_rounded), findsNothing);
    });
  });

  group('MyEventsScreen — scanner navigation via hub', () {
    testWidgets(
      'TC-MES-SCAN-01: hub Escanear pushes QrScannerScreen with eventoUsuarioId (7)',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        when(() => mockService.getMyEvents()).thenAnswer(
          (_) async => [
            {
              'id': 7,
              'evento_id': 99,
              'titulo': 'Fira de Tardor',
              'visibilidad': 'privado',
              'max_participantes': 20,
              'fecha_inicio': '2026-06-15',
              'fecha_fin': null,
              'descripcion': '',
              'imagen_url': null,
              'ocultar_fechas': false,
              'es_permanente': false,
              'modalidad': null,
              'ubicacion': {
                'direccion': 'Carrer Major 1',
                'ciudad': 'Barcelona',
              },
            },
          ],
        );

        final observer = _TestNavigatorObserver();

        await tester.pumpWidget(
          _buildTestable(
            MyEventsScreen(service: mockService),
            observer: observer,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Fira de Tardor'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('hub-action-scan')));
        await tester.pumpAndSettle();

        expect(find.byType(QrScannerScreen), findsOneWidget);
        final qrScreen = tester.widget<QrScannerScreen>(
          find.byType(QrScannerScreen),
        );
        expect(qrScreen.eventoId, equals(7));
        expect(qrScreen.eventoId, isNot(equals(99)));
      },
    );
  });
}
