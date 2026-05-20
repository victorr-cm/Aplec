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

class _QrMockApiService extends Mock implements ApiService {}

class _StubProximosService extends ProximosEventsService {
  final List<ProximoEventoModel> _events;

  _StubProximosService(this._events) : super.forTesting(_QrMockApiService());

  @override
  Future<List<ProximoEventoModel>> getProximos() async => _events;
}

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

Widget _buildQrScreen(List<ProximoEventoModel> events) {
  final mockApi = _QrMockApiService();
  final mockFiltros = MockApiServiceFiltros();
  final eventProvider = EventProvider(
    apiService: mockApi,
    filtrosService: mockFiltros,
  );
  return ChangeNotifierProvider<EventProvider>.value(
    value: eventProvider,
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ProximosEventsScreen(serviceOverride: _StubProximosService(events)),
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

  group('ProximosEventsScreen — QR button / validated badge (T18)', () {
    testWidgets(
      'TC-C3-1: private event with tokenQr and tokenQrUsat=false shows "Mostrar entrada" button',
      (tester) async {
        final event = ProximoEventoModel(
          id: 1,
          eventoId: 10,
          titulo: 'Festa Privada',
          descripcion: 'desc',
          tokenQr: 'abc-token',
          esPrivado: true,
          tokenQrUsat: false,
        );

        await tester.pumpWidget(_buildQrScreen([event]));
        await tester.pumpAndSettle();

        expect(find.text('Mostrar entrada'), findsOneWidget);
        expect(find.text('Entrada validada ✓'), findsNothing);
      },
    );

    testWidgets(
      'TC-C3-2: private event with tokenQrUsat=true shows "Entrada validada ✓" badge, no "Mostrar entrada"',
      (tester) async {
        final event = ProximoEventoModel(
          id: 2,
          eventoId: 11,
          titulo: 'Festa Validada',
          descripcion: 'desc',
          tokenQr: 'used-token',
          esPrivado: true,
          tokenQrUsat: true,
        );

        await tester.pumpWidget(_buildQrScreen([event]));
        await tester.pumpAndSettle();

        expect(find.text('Entrada validada ✓'), findsOneWidget);
        expect(find.text('Mostrar entrada'), findsNothing);
      },
    );

    testWidgets(
      'TC-C3-3: public event shows neither QR button nor validated badge',
      (tester) async {
        final event = ProximoEventoModel(
          id: 3,
          eventoId: 12,
          titulo: 'Festival Públic',
          descripcion: 'desc',
          esPrivado: false,
        );

        await tester.pumpWidget(_buildQrScreen([event]));
        await tester.pumpAndSettle();

        expect(find.text('Mostrar entrada'), findsNothing);
        expect(find.text('Entrada validada ✓'), findsNothing);
      },
    );
  });
}
