import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/screens/join_by_code_dialog.dart';
import 'package:aplec/screens/event_detail_screen.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/services/private_event_service.dart';
import 'package:aplec/services/saved_event_service.dart';

class MockPrivateEventService extends Mock implements PrivateEventService {}

class MockApiService extends Mock implements ApiService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

class MockSavedEventService extends Mock implements SavedEventService {}

class _TestNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> pushed = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushed.add(route);
  }
}

Widget _buildDialog({
  required PrivateEventService service,
  _TestNavigatorObserver? observer,
}) {
  final eventProvider = EventProvider(
    apiService: MockApiService(),
    filtrosService: MockApiServiceFiltros(),
  );
  final mockSavedService = MockSavedEventService();
  when(() => mockSavedService.getSavedEvents()).thenAnswer((_) async => []);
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
      navigatorObservers: observer != null ? [observer] : [],
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (_) => JoinByCodeDialog(service: service),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
}

Future<void> _openDialog(WidgetTester tester) async {
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
    registerFallbackValue(0);
  });

  late MockPrivateEventService mockService;

  setUp(() {
    mockService = MockPrivateEventService();
  });

  group('JoinByCodeDialog (T29)', () {
    testWidgets(
      'TC-D2-1: dialog renders TextField + Buscar + Cancel·lar buttons',
      (tester) async {
        await tester.pumpWidget(_buildDialog(service: mockService));
        await _openDialog(tester);

        expect(find.byType(TextField), findsOneWidget);
        expect(find.text('Buscar'), findsOneWidget);
        expect(find.text('Cancelar'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-D2-2: invalid (non-numeric) code shows error, no navigation',
      (tester) async {
        await tester.pumpWidget(_buildDialog(service: mockService));
        await _openDialog(tester);

        // Enter non-numeric text
        await tester.enterText(find.byType(TextField), 'abc');
        await tester.tap(find.text('Buscar'));
        await tester.pumpAndSettle();

        // Error text shown
        expect(find.text('Introduce un código válido.'), findsOneWidget);
        // Dialog still open
        expect(find.text('Buscar'), findsOneWidget);
        // No service calls
        verifyNever(() => mockService.getEventDetail(any()));
      },
    );

    testWidgets(
      'TC-D2-3: valid code for private event → dialog dismissed, EventDetailScreen pushed with isPrivate: true',
      (tester) async {
        when(() => mockService.getEventDetail(any())).thenAnswer(
          (_) async => {
            'id': 55,
            'titulo': 'Festa Privada',
            'descripcion': 'desc',
            'fecha_inicio': '2026-06-01',
            'fecha_fin': null,
            'imagen_url': null,
            'imagen_app_url': null,
            'es_privado': true,
            'es_gratuito': true,
            'precio': 0.0,
            'ubicacion': {'ciudad': 'Barcelona', 'direccion': 'Carrer Major'},
            'categorias': [],
          },
        );

        final observer = _TestNavigatorObserver();

        await tester.pumpWidget(
          _buildDialog(service: mockService, observer: observer),
        );
        await _openDialog(tester);

        await tester.enterText(find.byType(TextField), '55');
        await tester.tap(find.text('Buscar'));
        await tester.pumpAndSettle();

        // Dialog dismissed (Buscar button no longer visible)
        expect(find.text('Buscar'), findsNothing);

        // EventDetailScreen is present in the widget tree
        expect(find.byType(EventDetailScreen), findsOneWidget);
      },
    );

    testWidgets(
      'TC-D2-4: valid code, public event (es_privado: false) → shows error, dialog stays open',
      (tester) async {
        when(() => mockService.getEventDetail(any())).thenAnswer(
          (_) async => {
            'id': 66,
            'titulo': 'Festival Públic',
            'descripcion': 'desc',
            'fecha_inicio': '2026-06-01',
            'fecha_fin': null,
            'imagen_url': null,
            'es_privado': false,
            'es_gratuito': true,
            'precio': 0.0,
            'ubicacion': {},
            'categorias': [],
          },
        );

        await tester.pumpWidget(_buildDialog(service: mockService));
        await _openDialog(tester);

        await tester.enterText(find.byType(TextField), '66');
        await tester.tap(find.text('Buscar'));
        await tester.pumpAndSettle();

        expect(find.text('Este evento no es privado.'), findsOneWidget);
        // Dialog still open
        expect(find.text('Buscar'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-D2-5: exception from service → shows "Evento no encontrado"',
      (tester) async {
        when(
          () => mockService.getEventDetail(any()),
        ).thenThrow(Exception('Not found'));

        await tester.pumpWidget(_buildDialog(service: mockService));
        await _openDialog(tester);

        await tester.enterText(find.byType(TextField), '999');
        await tester.tap(find.text('Buscar'));
        await tester.pumpAndSettle();

        expect(find.text('Evento no encontrado.'), findsOneWidget);
        // Dialog still open
        expect(find.text('Buscar'), findsOneWidget);
      },
    );

    testWidgets('TC-D2-6: Buscar button disabled while request in flight', (
      tester,
    ) async {
      // Use a completer to control when the future resolves
      final completer = Completer<Map<String, dynamic>>();

      when(
        () => mockService.getEventDetail(any()),
      ).thenAnswer((_) => completer.future);

      await tester.pumpWidget(_buildDialog(service: mockService));
      await _openDialog(tester);

      await tester.enterText(find.byType(TextField), '1');

      // Tap Buscar to start the request
      await tester.tap(find.text('Buscar'));
      await tester.pump(); // let the setState(_isLoading = true) run

      // While loading, a CircularProgressIndicator should appear (not "Buscar" text)
      // and the ElevatedButton should have onPressed == null
      expect(find.byType(CircularProgressIndicator), findsWidgets);

      // The ElevatedButton should be disabled
      final elevatedBtns = tester.widgetList<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      final hasDisabled = elevatedBtns.any((btn) => btn.onPressed == null);
      expect(hasDisabled, isTrue);

      // Complete future to avoid pending async
      completer.complete({
        'es_privado': false,
        'id': 1,
        'titulo': 'x',
        'descripcion': '',
        'fecha_inicio': null,
        'fecha_fin': null,
        'imagen_url': null,
        'es_gratuito': true,
        'precio': 0.0,
        'ubicacion': {},
        'categorias': [],
      });
      await tester.pumpAndSettle();
    });

    testWidgets(
      'TC-D2-7: tapping Cancelar dismisses dialog without making any network call',
      (tester) async {
        await tester.pumpWidget(_buildDialog(service: mockService));
        await _openDialog(tester);

        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();

        // Dialog closed
        expect(find.text('Buscar'), findsNothing);
        verifyNever(() => mockService.getEventDetail(any()));
      },
    );
  });
}
