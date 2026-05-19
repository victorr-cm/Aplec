import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:aplec/services/private_event_service.dart';
import 'package:aplec/screens/qr_scanner_screen.dart';
import 'package:aplec/gen_l10n/app_localizations.dart';

class MockPrivateEventService extends Mock implements PrivateEventService {}

Widget _buildTestable(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: const [Locale('ca'), Locale('es'), Locale('en')],
    locale: const Locale('ca'),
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

  group('QrScannerScreen', () {
    testWidgets(
      'TC-QSS-01: mostra el text "Esperant codi QR..." inicialment',
      (tester) async {
        await tester.pumpWidget(
          _buildTestable(
            QrScannerScreen(
              eventoId: 1,
              eventTitle: 'Festa',
              service: mockService,
              useMockScanner: true,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Esperant codi QR...'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-QSS-02: after valid scan shows green overlay with "Entrada vàlida" and name',
      (tester) async {
        when(
          () => mockService.validateQr(
            eventoId: any(named: 'eventoId'),
            token: any(named: 'token'),
          ),
        ).thenAnswer(
          (_) async => {'success': true, 'valid': true, 'nombre': 'Joan'},
        );

        await tester.pumpWidget(
          _buildTestable(
            QrScannerScreen(
              eventoId: 1,
              eventTitle: 'Festa',
              service: mockService,
              useMockScanner: true,
            ),
          ),
        );
        await tester.pump();

        // Get the screen state and call onQrDetected directly
        final state = tester.state<QrScannerScreenState>(
          find.byType(QrScannerScreen),
        );
        await state.onQrDetected('valid-token-123');
        await tester.pump();

        expect(find.text('Entrada vàlida'), findsOneWidget);
        expect(find.text('Joan'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-QSS-03: after already_used scan shows red overlay with "Ja escanejada"',
      (tester) async {
        when(
          () => mockService.validateQr(
            eventoId: any(named: 'eventoId'),
            token: any(named: 'token'),
          ),
        ).thenAnswer(
          (_) async => {
            'success': true,
            'valid': false,
            'reason': 'already_used',
          },
        );

        await tester.pumpWidget(
          _buildTestable(
            QrScannerScreen(
              eventoId: 1,
              eventTitle: 'Festa',
              service: mockService,
              useMockScanner: true,
            ),
          ),
        );
        await tester.pump();

        final state = tester.state<QrScannerScreenState>(
          find.byType(QrScannerScreen),
        );
        await state.onQrDetected('used-token');
        await tester.pump();

        expect(find.text('Ja escanejada'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-QSS-04: after invalid scan shows red overlay with "Entrada invàlida"',
      (tester) async {
        when(
          () => mockService.validateQr(
            eventoId: any(named: 'eventoId'),
            token: any(named: 'token'),
          ),
        ).thenAnswer(
          (_) async => {'success': true, 'valid': false, 'reason': 'invalid'},
        );

        await tester.pumpWidget(
          _buildTestable(
            QrScannerScreen(
              eventoId: 1,
              eventTitle: 'Festa',
              service: mockService,
              useMockScanner: true,
            ),
          ),
        );
        await tester.pump();

        final state = tester.state<QrScannerScreenState>(
          find.byType(QrScannerScreen),
        );
        await state.onQrDetected('bad-token');
        await tester.pump();

        expect(find.text('Entrada invàlida'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-QSS-06: onQrDetected shows success when backend returns {valid: true} without success key',
      (tester) async {
        when(
          () => mockService.validateQr(
            eventoId: any(named: 'eventoId'),
            token: any(named: 'token'),
          ),
        ).thenAnswer(
          // Backend returns only {valid: true, nombre: 'Joan'} — NO 'success' key
          (_) async => {'valid': true, 'nombre': 'Joan'},
        );

        await tester.pumpWidget(
          _buildTestable(
            QrScannerScreen(
              eventoId: 1,
              eventTitle: 'Festa',
              service: mockService,
              useMockScanner: true,
            ),
          ),
        );
        await tester.pump();

        final state = tester.state<QrScannerScreenState>(
          find.byType(QrScannerScreen),
        );
        await state.onQrDetected('valid-token-no-success-key');
        await tester.pump();

        expect(find.text('Entrada vàlida'), findsOneWidget);
        expect(find.text('Joan'), findsOneWidget);
        expect(find.text('Entrada invàlida'), findsNothing);
      },
    );

    testWidgets(
      'TC-QSS-07: viewfinder frame (key: qr_viewfinder) is visible when no result showing',
      (tester) async {
        await tester.pumpWidget(
          _buildTestable(
            QrScannerScreen(
              eventoId: 1,
              eventTitle: 'Festa',
              service: mockService,
              useMockScanner: true,
            ),
          ),
        );
        await tester.pump();

        // The viewfinder container must be present when no scan result is shown
        expect(find.byKey(const Key('qr_viewfinder')), findsOneWidget);
        // Instructional text must be visible
        expect(find.text('Apunta al codi QR'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-QSS-05: tapping "Continuar" dismisses overlay and scanner resumes',
      (tester) async {
        when(
          () => mockService.validateQr(
            eventoId: any(named: 'eventoId'),
            token: any(named: 'token'),
          ),
        ).thenAnswer(
          (_) async => {'success': true, 'valid': true, 'nombre': 'Maria'},
        );

        await tester.pumpWidget(
          _buildTestable(
            QrScannerScreen(
              eventoId: 1,
              eventTitle: 'Festa',
              service: mockService,
              useMockScanner: true,
            ),
          ),
        );
        await tester.pump();

        final state = tester.state<QrScannerScreenState>(
          find.byType(QrScannerScreen),
        );
        await state.onQrDetected('token-abc');
        await tester.pump();

        // Overlay should be visible
        expect(find.text('Entrada vàlida'), findsOneWidget);

        // Tap Continuar
        await tester.tap(find.text('Continuar'));
        await tester.pump();

        // Overlay should be gone, scanner text back
        expect(find.text('Entrada vàlida'), findsNothing);
        expect(find.text('Esperant codi QR...'), findsOneWidget);
      },
    );
  });
}
