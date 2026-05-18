import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/services/saved_event_service.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/screens/saved_events/saved_events_screen.dart';

class MockSavedEventService extends Mock implements SavedEventService {}

Widget _buildScreen(SavedEventsProvider provider) {
  return ChangeNotifierProvider<SavedEventsProvider>.value(
    value: provider,
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SavedEventsScreen(),
    ),
  );
}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockSavedEventService mockService;

  setUp(() {
    mockService = MockSavedEventService();
  });

  group('SavedEventsScreen', () {
    testWidgets('shows loading indicator while fetching', (tester) async {
      final completer = Completer<List<EventModel>>();
      when(
        () => mockService.getSavedEvents(),
      ).thenAnswer((_) => completer.future);

      final provider = SavedEventsProvider(service: mockService);
      await tester.pumpWidget(_buildScreen(provider));

      provider.loadSavedEvents();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete([]);
      await tester.pumpAndSettle();
    });

    testWidgets('shows empty state when no saved events', (tester) async {
      when(() => mockService.getSavedEvents()).thenAnswer((_) async => []);

      final provider = SavedEventsProvider(service: mockService);
      await tester.pumpWidget(_buildScreen(provider));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.bookmark_border), findsWidgets);
      expect(find.text('Aún no tienes eventos guardados'), findsOneWidget);
      expect(
        find.text('Los eventos que guardes aparecerán aquí'),
        findsOneWidget,
      );
    });

    testWidgets('shows event cards when events are loaded', (tester) async {
      final events = [
        const EventModel(
          id: '1',
          title: 'Festival de Jazz',
          date: '2026-05-14',
          imageUrl: '',
          location: 'Barcelona',
          category: 'Música',
        ),
        const EventModel(
          id: '2',
          title: 'Dansa Contemporània',
          date: '2026-06-01',
          imageUrl: '',
          location: 'Girona',
          category: 'Dansa',
        ),
      ];

      when(() => mockService.getSavedEvents()).thenAnswer((_) async => events);

      final provider = SavedEventsProvider(service: mockService);
      await tester.pumpWidget(_buildScreen(provider));
      await tester.pumpAndSettle();

      expect(find.text('Festival de Jazz'), findsOneWidget);
      expect(find.text('Dansa Contemporània'), findsOneWidget);
    });

    testWidgets('shows error state and retry button on failure', (
      tester,
    ) async {
      when(
        () => mockService.getSavedEvents(),
      ).thenThrow(Exception('sin conexión'));

      final provider = SavedEventsProvider(service: mockService);
      await tester.pumpWidget(_buildScreen(provider));
      await tester.pumpAndSettle();

      expect(find.text('Reintentar'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('shows AppBar with title Guardados', (tester) async {
      when(() => mockService.getSavedEvents()).thenAnswer((_) async => []);

      final provider = SavedEventsProvider(service: mockService);
      await tester.pumpWidget(_buildScreen(provider));
      await tester.pumpAndSettle();

      expect(find.text('Guardados'), findsOneWidget);
    });
  });
}
