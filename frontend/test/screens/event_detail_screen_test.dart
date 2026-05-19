import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/screens/event_detail_screen.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';

class MockApiService extends Mock implements ApiService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

const _testEvent = EventModel(
  id: '42',
  title: 'Festival Test',
  date: '2026-06-01',
  imageUrl: '',
  location: 'Barcelona',
  category: 'Música',
);

Widget _buildScreen({required bool isAttending}) {
  final mockApi = MockApiService();
  final mockFiltros = MockApiServiceFiltros();
  // _fetchDetails calls get('/eventos/42/') — return 404 so it's a no-op
  when(
    () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
  ).thenAnswer((_) async => http.Response('{}', 404));

  final provider = EventProvider(
    apiService: mockApi,
    filtrosService: mockFiltros,
  );

  return ChangeNotifierProvider<EventProvider>.value(
    value: provider,
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: EventDetailScreen(event: _testEvent, isAttending: isAttending),
    ),
  );
}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  group('EventDetailScreen — isAttending flag', () {
    testWidgets('TC-EDS-01: shows Assistiré button when isAttending is false', (
      tester,
    ) async {
      await tester.pumpWidget(_buildScreen(isAttending: false));
      await tester.pump(); // allow initState async

      expect(find.text('Asistiré'), findsOneWidget);
      expect(find.text('Cancelar inscripción'), findsNothing);
    });

    testWidgets(
      'TC-EDS-02: shows Cancelar inscripción button when isAttending is true',
      (tester) async {
        await tester.pumpWidget(_buildScreen(isAttending: true));
        await tester.pump();

        expect(find.text('Cancelar inscripción'), findsOneWidget);
        expect(find.text('Asistiré'), findsNothing);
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
}
