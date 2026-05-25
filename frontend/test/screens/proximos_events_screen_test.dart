import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/gen_l10n/app_localizations_es.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/screens/event_detail_screen.dart';
import 'package:aplec/screens/proximos_events_screen.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/services/proximos_events_service.dart';
import 'package:aplec/services/saved_event_service.dart';

class MockApiService extends Mock implements ApiService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

class MockSavedEventService extends Mock implements SavedEventService {}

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
      home: ProximosEventsScreen(serviceOverride: proximosService),
    ),
  );
}

Widget _buildQrScreen(
  List<ProximoEventoModel> events, {
  required ApiService eventApi,
}) {
  final mockFiltros = MockApiServiceFiltros();
  final eventProvider = EventProvider(
    apiService: eventApi,
    filtrosService: mockFiltros,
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
      home: ProximosEventsScreen(serviceOverride: _StubProximosService(events)),
    ),
  );
}

Map<String, dynamic> _eventDetailJson(int eventoId, String titulo) => {
  'id': eventoId,
  'titulo': titulo,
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
  'es_privado': true,
  'ocultar_fechas': false,
  'es_permanente': false,
  'horario': null,
  'modalidad': null,
  'url_web': null,
  'url_entrades': null,
  'ticket_button_label': null,
  'latitud': null,
  'longitud': null,
};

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
    final l10nEs = AppLocalizationsEs();
    late _QrMockApiService mockEventApi;

    setUp(() {
      mockEventApi = _QrMockApiService();
    });

    testWidgets(
      'TC-C3-1: private event navigates to detail with "Ver entrada" (es)',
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

        when(
          () => mockEventApi.get(
            '/eventos/10/',
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode(_eventDetailJson(10, 'Festa Privada')),
            200,
          ),
        );

        await tester.pumpWidget(
          _buildQrScreen([event], eventApi: mockEventApi),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Festa Privada'));
        await tester.pumpAndSettle();

        expect(find.byType(EventDetailScreen), findsOneWidget);
        expect(find.text(l10nEs.veureLaEntrada), findsOneWidget);
        expect(find.text(l10nEs.entradaValidada), findsNothing);
      },
    );

    testWidgets(
      'TC-C3-2: validated private event shows entrada validada in bottom sheet (es)',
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

        when(
          () => mockEventApi.get(
            '/eventos/11/',
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode(_eventDetailJson(11, 'Festa Validada')),
            200,
          ),
        );

        tester.view.physicalSize = const Size(1200, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _buildQrScreen([event], eventApi: mockEventApi),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Festa Validada'));
        await tester.pumpAndSettle();

        final veureEntrada = find.text(l10nEs.veureLaEntrada);
        await tester.ensureVisible(veureEntrada);
        await tester.tap(veureEntrada);
        await tester.pumpAndSettle();

        expect(find.text(l10nEs.entradaValidada), findsOneWidget);
        expect(find.text(l10nEs.mostrarEntrada), findsNothing);
      },
    );

    testWidgets(
      'TC-C3-3: public event detail shows neither QR button nor validated badge',
      (tester) async {
        final event = ProximoEventoModel(
          id: 3,
          eventoId: 12,
          titulo: 'Festival Publico',
          descripcion: 'desc',
          esPrivado: false,
        );

        when(
          () => mockEventApi.get(
            '/eventos/12/',
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode({
              ..._eventDetailJson(12, 'Festival Publico'),
              'es_privado': false,
            }),
            200,
          ),
        );

        await tester.pumpWidget(
          _buildQrScreen([event], eventApi: mockEventApi),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Festival Publico'));
        await tester.pumpAndSettle();

        expect(find.text(l10nEs.veureLaEntrada), findsNothing);
        expect(find.text(l10nEs.entradaValidada), findsNothing);
      },
    );
  });
}
