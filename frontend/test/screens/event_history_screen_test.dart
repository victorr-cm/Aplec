import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/screens/event_history_screen.dart';
import 'package:aplec/services/historial_events_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockHistorialEventsService extends Mock
    implements HistorialEventsService {}

const _event = HistorialEventoModel(
  id: 1,
  eventoId: 10,
  titulo: 'Concert Passat',
  descripcion: 'Descripció',
  visibilidad: 'publico',
  ciudad: 'Barcelona',
  categoria: 'Música',
);

void main() {
  late MockHistorialEventsService mockService;

  setUp(() {
    mockService = MockHistorialEventsService();
  });

  Widget buildScreen({String? comarcaFilter}) {
    return MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: EventHistoryScreen(
        comarcaFilter: comarcaFilter,
        serviceOverride: mockService,
      ),
    );
  }

  testWidgets('shows loading then empty state', (tester) async {
    when(
      () => mockService.getHistorialPage(
        page: any(named: 'page'),
        comarca: any(named: 'comarca'),
      ),
    ).thenAnswer(
      (_) async =>
          const HistorialPage(totalCount: 0, events: [], hasNext: false),
    );

    await tester.pumpWidget(buildScreen());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.text('Aún no tienes eventos en tu historial'), findsOneWidget);
  });

  testWidgets('shows events when history is not empty', (tester) async {
    when(
      () => mockService.getHistorialPage(
        page: any(named: 'page'),
        comarca: any(named: 'comarca'),
      ),
    ).thenAnswer(
      (_) async =>
          const HistorialPage(totalCount: 1, events: [_event], hasNext: false),
    );

    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    expect(find.text('Concert Passat'), findsOneWidget);
    expect(find.text('Barcelona'), findsWidgets);
  });

  testWidgets('shows error and retry button on failure', (tester) async {
    when(
      () => mockService.getHistorialPage(
        page: any(named: 'page'),
        comarca: any(named: 'comarca'),
      ),
    ).thenThrow(Exception('Sin conexión'));

    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('loads with comarca filter from constructor', (tester) async {
    when(
      () => mockService.getHistorialPage(
        page: any(named: 'page'),
        comarca: 'Barcelonès',
      ),
    ).thenAnswer(
      (_) async =>
          const HistorialPage(totalCount: 0, events: [], hasNext: false),
    );

    await tester.pumpWidget(buildScreen(comarcaFilter: 'Barcelonès'));
    await tester.pumpAndSettle();

    verify(
      () => mockService.getHistorialPage(
        page: any(named: 'page'),
        comarca: 'Barcelonès',
      ),
    ).called(1);
  });

  testWidgets('retry reloads history after error', (tester) async {
    var calls = 0;
    when(
      () => mockService.getHistorialPage(
        page: any(named: 'page'),
        comarca: any(named: 'comarca'),
      ),
    ).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw Exception('fail');
      return const HistorialPage(
        totalCount: 1,
        events: [_event],
        hasNext: false,
      );
    });

    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Concert Passat'), findsOneWidget);
  });
}
