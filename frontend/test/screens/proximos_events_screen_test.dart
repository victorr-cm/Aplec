import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/screens/event_detail_screen.dart';
import 'package:aplec/screens/proximos_events_screen.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/services/proximos_events_service.dart';

class MockApiService extends Mock implements ApiService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

final _proximoJson = {
  'id': 1,
  'evento_id': 42,
  'titulo': 'Festival Futur',
  'descripcion': 'Un festival',
  'fecha_inicio': '2026-06-01',
  'fecha_fin': '2026-06-02',
  'imagen_url': null,
  'ubicacion': {'ciudad': 'Barcelona'},
  'categorias': [
    {'nombre': 'Tradicional'},
  ],
  'status': 'registrada',
  'created_at': '2026-05-01T10:00:00Z',
};

Widget _buildScreen(
  ProximosEventsService proximosService,
  EventProvider eventProvider,
) {
  return ChangeNotifierProvider<EventProvider>.value(
    value: eventProvider,
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ProximosEventsScreen(serviceOverride: proximosService),
    ),
  );
}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockApiService mockProximosApi;
  late MockApiService mockEventApi;
  late MockApiServiceFiltros mockFiltros;
  late ProximosEventsService proximosService;
  late EventProvider eventProvider;

  setUp(() {
    mockProximosApi = MockApiService();
    mockEventApi = MockApiService();
    mockFiltros = MockApiServiceFiltros();
    proximosService = ProximosEventsService.forTesting(mockProximosApi);
    eventProvider = EventProvider(
      apiService: mockEventApi,
      filtrosService: mockFiltros,
    );
  });

  group('ProximosEventsScreen — card navigation', () {
    testWidgets(
      'TC-PES-CARD-01: shows no PopupMenuButton when events are loaded',
      (tester) async {
        when(
          () => mockProximosApi.get(
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer(
          (_) async => http.Response(jsonEncode([_proximoJson]), 200),
        );

        await tester.pumpWidget(_buildScreen(proximosService, eventProvider));
        await tester.pumpAndSettle();

        expect(find.text('Festival Futur'), findsOneWidget);
        expect(find.byType(PopupMenuButton<String>), findsNothing);
      },
    );

    testWidgets('TC-PES-CARD-02: card is wrapped in InkWell (tappable)', (
      tester,
    ) async {
      when(
        () => mockProximosApi.get(
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenAnswer((_) async => http.Response(jsonEncode([_proximoJson]), 200));

      await tester.pumpWidget(_buildScreen(proximosService, eventProvider));
      await tester.pumpAndSettle();

      final cardInkWell = find.ancestor(
        of: find.text('Festival Futur'),
        matching: find.byType(InkWell),
      );
      expect(cardInkWell, findsOneWidget);
    });

    testWidgets('TC-PES-CARD-03: tapping card navigates to EventDetailScreen', (
      tester,
    ) async {
      when(
        () => mockProximosApi.get(
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenAnswer((_) async => http.Response(jsonEncode([_proximoJson]), 200));
      // EventProvider.getEventById calls GET /eventos/42/
      when(
        () => mockEventApi.get(
          '/eventos/42/',
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'id': 42,
            'titulo': 'Festival Futur',
            'descripcion': 'desc',
            'fecha_inicio': '2026-06-01',
            'fecha_fin': null,
            'imagen_url': null,
            'ubicacion': {'ciudad': 'Barcelona', 'direccion': null},
            'categorias': [
              {'nombre': 'Tradicional'},
            ],
            'precio': 0.0,
            'es_gratuito': true,
            'es_privado': false,
            'ocultar_fechas': false,
            'es_permanente': false,
            'horario': null,
            'modalidad': null,
            'url_web': null,
            'url_entrades': null,
            'ticket_button_label': null,
            'latitud': null,
            'longitud': null,
          }),
          200,
        ),
      );

      await tester.pumpWidget(_buildScreen(proximosService, eventProvider));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Festival Futur'));
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailScreen), findsOneWidget);
    });
  });
}
