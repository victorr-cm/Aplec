import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/gen_l10n/app_localizations_es.dart';
import 'package:aplec/screens/participants_screen.dart';
import 'package:aplec/services/private_event_service.dart';

class MockPrivateEventService extends Mock implements PrivateEventService {}

Widget _buildScreen(PrivateEventService service) {
  return MaterialApp(
    locale: const Locale('es'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: ParticipantsScreen(
      eventoUsuarioId: 1,
      eventTitle: 'Fira de Tardor',
      service: service,
    ),
  );
}

Future<void> _pumpParticipants(
  WidgetTester tester,
  PrivateEventService service,
) async {
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(_buildScreen(service));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
    registerFallbackValue(0);
    registerFallbackValue('');
  });

  late MockPrivateEventService mockService;

  setUp(() {
    mockService = MockPrivateEventService();
  });

  // Helper stubs
  void stubRequests(List<Map<String, dynamic>> requests) {
    when(
      () => mockService.getReceivedRequests(any()),
    ).thenAnswer((_) async => requests);
  }

  void stubParticipants(List<Map<String, dynamic>> participants) {
    when(
      () => mockService.getParticipants(any()),
    ).thenAnswer((_) async => participants);
  }

  group('ParticipantsScreen — two-tab layout (T20)', () {
    final l10nEs = AppLocalizationsEs();

    testWidgets(
      'TC-C1-1: two tabs visible — solicitudes y participantes (es)',
      (tester) async {
        stubRequests([]);
        stubParticipants([]);

        await _pumpParticipants(tester, mockService);

        expect(find.text(l10nEs.solicituds), findsOneWidget);
        expect(find.text(l10nEs.participants), findsOneWidget);
      },
    );

    testWidgets(
      'TC-C1-2: Solicituds tab shows only pendiente items with Acceptar + Rebutjar buttons',
      (tester) async {
        stubRequests([
          {
            'id': 1,
            'solicitante_id': 10,
            'solicitante_username': 'alice',
            'estado': 'pendiente',
            'created_at': '2026-05-01',
          },
        ]);
        stubParticipants([]);

        await tester.pumpWidget(_buildScreen(mockService));
        await tester.pumpAndSettle();

        // Should be on Solicituds tab by default
        expect(find.text('alice'), findsOneWidget);
        expect(find.text('Acceptar'), findsOneWidget);
        expect(find.text('Rebutjar'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-C1-3: tapping Acceptar calls respondToRequest with estado: aceptada and removes item',
      (tester) async {
        stubRequests([
          {
            'id': 1,
            'solicitante_id': 10,
            'solicitante_username': 'bob',
            'estado': 'pendiente',
            'created_at': '2026-05-01',
          },
        ]);
        stubParticipants([]);

        when(
          () => mockService.respondToRequest(
            eventoUsuarioId: any(named: 'eventoUsuarioId'),
            solicitudId: any(named: 'solicitudId'),
            estado: any(named: 'estado'),
          ),
        ).thenAnswer((_) async => {'success': true});

        await tester.pumpWidget(_buildScreen(mockService));
        await tester.pumpAndSettle();

        expect(find.text('bob'), findsOneWidget);

        await tester.tap(find.text('Acceptar'));
        await tester.pumpAndSettle();

        // Verify respondToRequest called with aceptada
        verify(
          () => mockService.respondToRequest(
            eventoUsuarioId: 1,
            solicitudId: 1,
            estado: 'aceptada',
          ),
        ).called(1);

        // Item removed from list
        expect(find.text('bob'), findsNothing);
      },
    );

    testWidgets(
      'TC-C1-4: Participants tab shows only aceptada items with Cancel·lar button',
      (tester) async {
        stubRequests([]);
        stubParticipants([
          {
            'id': 2,
            'solicitante_id': 11,
            'solicitante_username': 'carol',
            'estado': 'aceptada',
            'created_at': '2026-05-01',
          },
        ]);

        await _pumpParticipants(tester, mockService);

        await tester.tap(find.text(l10nEs.participants));
        await tester.pumpAndSettle();

        expect(find.text('carol'), findsOneWidget);
        expect(find.byType(PopupMenuButton<String>), findsOneWidget);
      },
    );

    testWidgets(
      'TC-C1-5: tapping Cancel·lar calls cancelParticipant and removes item',
      (tester) async {
        stubRequests([]);
        stubParticipants([
          {
            'id': 3,
            'solicitante_id': 12,
            'solicitante_username': 'dave',
            'estado': 'aceptada',
            'created_at': '2026-05-01',
          },
        ]);

        when(
          () => mockService.cancelParticipant(
            eventoUsuarioId: any(named: 'eventoUsuarioId'),
            solicitudId: any(named: 'solicitudId'),
          ),
        ).thenAnswer((_) async => {'success': true});

        await _pumpParticipants(tester, mockService);

        await tester.tap(find.text(l10nEs.participants));
        await tester.pumpAndSettle();

        expect(find.text('dave'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel·lar participant'));
        await tester.pumpAndSettle();

        verify(
          () =>
              mockService.cancelParticipant(eventoUsuarioId: 1, solicitudId: 3),
        ).called(1);

        expect(find.text('dave'), findsNothing);
      },
    );

    testWidgets(
      'TC-C1-6: error in Participants tab does not hide Solicituds content (independent state)',
      (tester) async {
        stubRequests([
          {
            'id': 1,
            'solicitante_id': 10,
            'solicitante_username': 'alice',
            'estado': 'pendiente',
            'created_at': '2026-05-01',
          },
        ]);

        // Participants tab fails
        when(
          () => mockService.getParticipants(any()),
        ).thenThrow(Exception('Network error'));

        await tester.pumpWidget(_buildScreen(mockService));
        await tester.pumpAndSettle();

        // Solicituds tab should show alice
        expect(find.text('alice'), findsOneWidget);

        await tester.tap(find.text(l10nEs.participants));
        await tester.pumpAndSettle();

        // Error is shown in Participants tab
        expect(find.text('alice'), findsNothing);
      },
    );

    testWidgets('Solicituds tab shows loading indicator while loading', (
      tester,
    ) async {
      final completer = Completer<List<Map<String, dynamic>>>();
      when(
        () => mockService.getReceivedRequests(any()),
      ).thenAnswer((_) => completer.future);
      stubParticipants([]);

      await tester.pumpWidget(_buildScreen(mockService));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsWidgets);

      completer.complete([]);
      await tester.pumpAndSettle();
    });

    testWidgets(
      'TC-PS-NEW-1: username displayed uses solicitante_username key',
      (tester) async {
        stubRequests([
          {
            'id': 1,
            'solicitante_id': 10,
            'solicitante_username': 'alice',
            'username': 'WRONG',
            'estado': 'pendiente',
            'created_at': '2026-05-01',
          },
        ]);
        stubParticipants([]);

        await tester.pumpWidget(_buildScreen(mockService));
        await tester.pumpAndSettle();

        expect(find.text('alice'), findsOneWidget);
        expect(find.text('WRONG'), findsNothing);
      },
    );
  });
}
