import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/gen_l10n/app_localizations.dart';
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

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockPrivateEventService mockService;

  setUp(() {
    mockService = MockPrivateEventService();
  });

  group('ParticipantsScreen', () {
    testWidgets('shows CircularProgressIndicator while loading', (tester) async {
      final completer = Completer<List<Map<String, dynamic>>>();
      when(
        () => mockService.getParticipants(any()),
      ).thenAnswer((_) => completer.future);

      await tester.pumpWidget(_buildScreen(mockService));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete([]);
      await tester.pumpAndSettle();
    });

    testWidgets('shows list of participants after mock resolves', (tester) async {
      final participants = [
        {'id': 1, 'username': 'alice', 'estado': 'aceptado'},
        {'id': 2, 'username': 'bob', 'estado': 'pendiente'},
        {'id': 3, 'username': 'carol', 'estado': 'rechazado'},
      ];
      when(
        () => mockService.getParticipants(any()),
      ).thenAnswer((_) async => participants);

      await tester.pumpWidget(_buildScreen(mockService));
      await tester.pumpAndSettle();

      expect(find.text('alice'), findsOneWidget);
      expect(find.text('bob'), findsOneWidget);
      expect(find.text('carol'), findsOneWidget);
    });

    testWidgets('FilterChip Aceptados tap shows only accepted participants',
        (tester) async {
      final participants = [
        {'id': 1, 'username': 'alice', 'estado': 'aceptado'},
        {'id': 2, 'username': 'bob', 'estado': 'pendiente'},
      ];
      when(
        () => mockService.getParticipants(any()),
      ).thenAnswer((_) async => participants);

      await tester.pumpWidget(_buildScreen(mockService));
      await tester.pumpAndSettle();

      // Tap the "Aceptados" filter chip
      await tester.tap(find.text('Aceptados'));
      await tester.pumpAndSettle();

      expect(find.text('alice'), findsOneWidget);
      expect(find.text('bob'), findsNothing);
    });

    testWidgets('empty state text shown when filtered list is empty',
        (tester) async {
      final participants = [
        {'id': 1, 'username': 'alice', 'estado': 'aceptado'},
      ];
      when(
        () => mockService.getParticipants(any()),
      ).thenAnswer((_) async => participants);

      await tester.pumpWidget(_buildScreen(mockService));
      await tester.pumpAndSettle();

      // Tap the "Pendientes" filter chip — no pending participants
      await tester.tap(find.text('Pendientes'));
      await tester.pumpAndSettle();

      expect(find.text('No hay participantes en este filtro'), findsOneWidget);
    });

    testWidgets('pull-to-refresh calls service again', (tester) async {
      when(
        () => mockService.getParticipants(any()),
      ).thenAnswer((_) async => []);

      await tester.pumpWidget(_buildScreen(mockService));
      await tester.pumpAndSettle();

      // Perform pull-to-refresh
      await tester.drag(find.byType(RefreshIndicator), const Offset(0, 300));
      await tester.pumpAndSettle();

      // Service should have been called twice (initial load + refresh)
      verify(() => mockService.getParticipants(any())).called(2);
    });
  });
}
