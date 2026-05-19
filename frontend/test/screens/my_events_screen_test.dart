import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/screens/my_events_screen.dart';
import 'package:aplec/screens/qr_scanner_screen.dart';
import 'package:aplec/services/private_event_service.dart';

class MockPrivateEventService extends Mock implements PrivateEventService {}

/// Captures the routes pushed to Navigator for inspection.
class _TestNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> pushedRoutes = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushedRoutes.add(route);
  }
}

Widget _buildTestable(
  Widget child, {
  _TestNavigatorObserver? observer,
}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: const [Locale('ca'), Locale('es'), Locale('en')],
    locale: const Locale('es'),
    navigatorObservers: observer != null ? [observer] : [],
    home: child,
  );
}

void main() {
  setUpAll(() async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockPrivateEventService mockService;

  setUp(() {
    mockService = MockPrivateEventService();
  });

  group('MyEventsScreen — share button (T25)', () {
    testWidgets(
      'TC-D1-1: share button (Icons.share) present for private event card',
      (tester) async {
        when(
          () => mockService.getMyEvents(),
        ).thenAnswer(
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
                'municipio': 'BCN',
                'codigo_postal': '08001',
                'region': 'Barcelona',
              },
            },
          ],
        );

        await tester.pumpWidget(
          _buildTestable(MyEventsScreen(service: mockService)),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.share), findsOneWidget);
      },
    );

    testWidgets(
      'TC-D1-2: share button absent for public event card',
      (tester) async {
        when(
          () => mockService.getMyEvents(),
        ).thenAnswer(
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
              'ubicacion': {
                'direccion': 'C/ Nou 5',
                'municipio': 'Barcelona',
                'codigo_postal': '08002',
                'region': 'Barcelona',
              },
            },
          ],
        );

        await tester.pumpWidget(
          _buildTestable(MyEventsScreen(service: mockService)),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.share), findsNothing);
      },
    );
  });

  group('MyEventsScreen — scanner navigation', () {
    testWidgets(
      'TC-MES-SCAN-01: tapping Escanear pushes QrScannerScreen with eventoUsuarioId (7), not eventoId (99)',
      (tester) async {
        // Service returns one private event with eventoUsuarioId=7 and eventoId=99
        when(
          () => mockService.getMyEvents(),
        ).thenAnswer(
          (_) async => [
            {
              'id': 7, // this becomes eventoUsuarioId
              'evento_id': 99, // this becomes eventoId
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
                'municipio': 'Barcelona',
                'codigo_postal': '08001',
                'region': 'Barcelona',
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

        // Find and tap the scan button
        expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
        await tester.tap(find.byIcon(Icons.qr_code_scanner));
        await tester.pumpAndSettle();

        // The pushed route should be a MaterialPageRoute rendering QrScannerScreen
        final pushedQrRoute = observer.pushedRoutes
            .whereType<MaterialPageRoute<dynamic>>()
            .lastOrNull;

        expect(pushedQrRoute, isNotNull);

        // Build the route widget in a separate pumpWidget to inspect it
        await tester.pumpWidget(
          _buildTestable(
            QrScannerScreen(
              eventoId: 0, // placeholder — we verify via the built widget
              eventTitle: '',
              useMockScanner: true,
            ),
          ),
        );

        // Access the widget that was actually pushed (from the observer's route)
        final builtWidget = pushedQrRoute!.builder(tester.element(find.byType(QrScannerScreen)));
        expect(builtWidget, isA<QrScannerScreen>());
        final qrScreen = builtWidget as QrScannerScreen;
        // CRITICAL: must use eventoUsuarioId (7), NOT eventoId (99)
        expect(qrScreen.eventoId, equals(7));
        expect(qrScreen.eventoId, isNot(equals(99)));
      },
    );
  });
}
