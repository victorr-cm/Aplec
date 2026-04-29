/// Tests de integración de componentes — ApiServiceFiltros ↔ EventProvider
/// (TC-INT-EVENTS-01 a TC-INT-EVENTS-14)
///
/// Estrategia: dos capas de test.
///
///  Parte A — URL format (ApiService ↔ ApiServiceFiltros):
///    Mock solo ApiService. Usa ApiServiceFiltros real para verificar que los
///    parámetros de filtrado se serializan correctamente en la URL.
///
///  Parte B — Splitting y estado (ApiServiceFiltros ↔ EventProvider):
///    Mock solo ApiServiceFiltros. Usa EventProvider real para verificar que
///    el splitting today/weekly y los estados isLoading/error son correctos.
///
/// Propósito: detectar fallos de interfaz — por ejemplo, que el frontend envía
/// "precio_max=10" pero el backend espera "precioMax=10", o que el splitting
/// de eventos hoy/semana no sigue el umbral de 3 elementos.
// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:aplec/models/event_model.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

class MockApiService extends Mock implements ApiService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

// ── Helpers para generar fixtures de eventos ─────────────────────────────────

EventModel _event(int i) => EventModel(
      id: '$i',
      title: 'Evento $i',
      date: '2026-0${(i % 9) + 1}-01',
      imageUrl: '',
      location: 'Barcelona',
      category: 'Festes',
      price: 0.0,
    );

List<EventModel> _events(int count) =>
    List.generate(count, (i) => _event(i + 1));

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
    registerFallbackValue(Uri.parse('http://localhost'));
  });

  // ══════════════════════════════════════════════════════════════════
  // Parte A: URL format — ApiService ↔ ApiServiceFiltros
  // ══════════════════════════════════════════════════════════════════

  group('URL format — ApiServiceFiltros construye URLs correctas', () {
    late MockApiService mockApi;
    late ApiServiceFiltros filtrosService;

    setUp(() {
      mockApi = MockApiService();
      filtrosService = ApiServiceFiltros(apiService: mockApi);

      // Respuesta por defecto: lista vacía
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer(
        (_) async => http.Response(jsonEncode([]), 200),
      );
    });

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-01: categorias:[1,2] → URL contiene 'categoria=1&categoria=2'
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Interface Contract
    // Verifica el formato del parámetro de categoría en la URL (lista repetida).
    test(
      'TC-INT-EVENTS-01: categorias:[1,2] → URL contiene "categoria=1" y "categoria=2"',
      () async {
        await filtrosService.getFilteredEvents(categorias: [1, 2]);

        final captured = verify(
          () => mockApi.get(
            captureAny(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).captured;

        final url = captured.last as String;
        expect(url, contains('categoria=1'));
        expect(url, contains('categoria=2'));

        print(
          'TC-INT-EVENTS-01 PASSED: URL contiene "categoria=1" y "categoria=2"',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-02: ciudad:"Barcelona" → URL contiene 'ciudad=Barcelona'
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Interface Contract
    test(
      'TC-INT-EVENTS-02: ciudad:"Barcelona" → URL contiene "ciudad=Barcelona"',
      () async {
        await filtrosService.getFilteredEvents(ciudad: 'Barcelona');

        final captured = verify(
          () => mockApi.get(
            captureAny(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).captured;

        expect(captured.last as String, contains('ciudad=Barcelona'));

        print(
          'TC-INT-EVENTS-02 PASSED: URL contiene "ciudad=Barcelona"',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-03: precioMax:10 → URL contiene 'precio_max=10'
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Interface Contract
    // Verifica que el nombre del parámetro en la URL coincide con lo que
    // espera el backend Django ('precio_max', no 'precioMax').
    test(
      'TC-INT-EVENTS-03: precioMax:10 → URL contiene "precio_max=10"',
      () async {
        await filtrosService.getFilteredEvents(precioMax: 10.0);

        final captured = verify(
          () => mockApi.get(
            captureAny(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).captured;

        expect(captured.last as String, contains('precio_max=10'));

        print(
          'TC-INT-EVENTS-03 PASSED: URL contiene "precio_max=10"',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-04: search:"fira" → URL contiene 'search=fira'
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Interface Contract
    test(
      'TC-INT-EVENTS-04: search:"fira" → URL contiene "search=fira"',
      () async {
        await filtrosService.getFilteredEvents(search: 'fira');

        final captured = verify(
          () => mockApi.get(
            captureAny(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).captured;

        expect(captured.last as String, contains('search=fira'));

        print('TC-INT-EVENTS-04 PASSED: URL contiene "search=fira"');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-05: Respuesta paginada {results:[...]} → parseada correctamente
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Data Format
    // Verifica que ApiServiceFiltros procesa la estructura paginada del backend
    // Django (con el campo 'results') y no solo listas directas.
    test(
      'TC-INT-EVENTS-05: respuesta paginada {results:[...]} → lista de EventModel',
      () async {
        final eventJson = {
          'id': '1',
          'titulo': 'Fira de Setmana',
          'fecha_inicio': '2026-06-01',
          'imagen_principal': '',
          'ubicacion_ciudad': 'Barcelona',
          'categoria': 'Festes',
          'precio': 0.0,
          'es_privado': false,
        };

        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode({'count': 1, 'next': null, 'results': [eventJson]}),
            200,
          ),
        );

        final events = await filtrosService.getFilteredEvents();

        expect(events, isNotEmpty);

        print(
          'TC-INT-EVENTS-05 PASSED: respuesta paginada parseada correctamente',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-06: Endpoint correcto para getFilteredEvents (base URL)
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Interface Contract
    // Verifica que el endpoint base es /eventos/ (contrato con el backend).
    test(
      'TC-INT-EVENTS-06: getFilteredEvents llama a ApiService.get con endpoint /eventos/',
      () async {
        await filtrosService.getFilteredEvents();

        final captured = verify(
          () => mockApi.get(
            captureAny(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).captured;

        expect(captured.last as String, startsWith('/eventos/'));

        print(
          'TC-INT-EVENTS-06 PASSED: endpoint base es /eventos/',
        );
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Parte B: Splitting y estado — ApiServiceFiltros ↔ EventProvider
  // ══════════════════════════════════════════════════════════════════

  group('Splitting y estado — EventProvider', () {
    late MockApiServiceFiltros mockFiltros;
    late EventProvider eventProvider;

    setUp(() {
      mockFiltros = MockApiServiceFiltros();
      eventProvider = EventProvider(filtrosService: mockFiltros);
    });

    void stubEvents(List<EventModel> events) {
      when(
        () => mockFiltros.getFilteredEvents(
          categorias: any(named: 'categorias'),
          ciudad: any(named: 'ciudad'),
          comarca: any(named: 'comarca'),
          fechaDesde: any(named: 'fechaDesde'),
          fechaHasta: any(named: 'fechaHasta'),
          precioMax: any(named: 'precioMax'),
          esGratuito: any(named: 'esGratuito'),
          search: any(named: 'search'),
        ),
      ).thenAnswer((_) async => events);
    }

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-07: 4 eventos → 3 en eventsToday, 1 en eventsWeekly
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    // Verifica el umbral de splitting: > 3 → primeros 3 hoy, resto semanal.
    test(
      'TC-INT-EVENTS-07: 4 eventos → 3 en eventsToday y 1 en eventsWeekly',
      () async {
        stubEvents(_events(4));

        await eventProvider.loadEvents();

        expect(eventProvider.eventsToday.length, 3);
        expect(eventProvider.eventsWeekly.length, 1);
        expect(eventProvider.isLoading, false);
        expect(eventProvider.error, isNull);

        print(
          'TC-INT-EVENTS-07 PASSED: 4 eventos → 3 today, 1 weekly',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-08: 3 eventos → 3 en eventsToday, 0 en eventsWeekly
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value (umbral exacto)
    test(
      'TC-INT-EVENTS-08: 3 eventos (umbral exacto) → 3 en eventsToday, 0 en eventsWeekly',
      () async {
        stubEvents(_events(3));

        await eventProvider.loadEvents();

        expect(eventProvider.eventsToday.length, 3);
        expect(eventProvider.eventsWeekly.length, 0);

        print(
          'TC-INT-EVENTS-08 PASSED: 3 eventos → todos en eventsToday (umbral exacto)',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-09: 2 eventos → 2 en eventsToday, 0 en eventsWeekly
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value (por debajo del umbral)
    test(
      'TC-INT-EVENTS-09: 2 eventos → 2 en eventsToday, 0 en eventsWeekly',
      () async {
        stubEvents(_events(2));

        await eventProvider.loadEvents();

        expect(eventProvider.eventsToday.length, 2);
        expect(eventProvider.eventsWeekly.length, 0);

        print(
          'TC-INT-EVENTS-09 PASSED: 2 eventos → todos en eventsToday',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-10: 0 eventos → eventsToday vacío, eventsWeekly con dummies
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value (lista vacía)
    // El Provider añade datos dummy en weekly cuando la BD está vacía.
    test(
      'TC-INT-EVENTS-10: lista vacía → eventsToday=[], eventsWeekly tiene datos dummy',
      () async {
        stubEvents([]);

        await eventProvider.loadEvents();

        expect(eventProvider.eventsToday.isEmpty, true);
        expect(eventProvider.eventsWeekly.isNotEmpty, true);
        expect(eventProvider.isLoading, false);

        print(
          'TC-INT-EVENTS-10 PASSED: lista vacía → dummy data en eventsWeekly',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-11: 6 eventos → 3 en eventsToday, 3 en eventsWeekly
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida (supera umbral)
    test(
      'TC-INT-EVENTS-11: 6 eventos → 3 en eventsToday y 3 en eventsWeekly',
      () async {
        stubEvents(_events(6));

        await eventProvider.loadEvents();

        expect(eventProvider.eventsToday.length, 3);
        expect(eventProvider.eventsWeekly.length, 3);

        print(
          'TC-INT-EVENTS-11 PASSED: 6 eventos → 3 today, 3 weekly',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-12: isLoading=true durante carga, false al terminar
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — State machine
    test(
      'TC-INT-EVENTS-12: isLoading=true durante loadEvents, false al terminar',
      () async {
        // ignore: close_sinks
        final events = _events(2);
        bool wasLoading = false;

        when(
          () => mockFiltros.getFilteredEvents(
            categorias: any(named: 'categorias'),
            ciudad: any(named: 'ciudad'),
            comarca: any(named: 'comarca'),
            fechaDesde: any(named: 'fechaDesde'),
            fechaHasta: any(named: 'fechaHasta'),
            precioMax: any(named: 'precioMax'),
            esGratuito: any(named: 'esGratuito'),
            search: any(named: 'search'),
          ),
        ).thenAnswer((_) async {
          wasLoading = eventProvider.isLoading;
          return events;
        });

        await eventProvider.loadEvents();

        expect(wasLoading, true);
        expect(eventProvider.isLoading, false);

        print(
          'TC-INT-EVENTS-12 PASSED: isLoading correcto durante y después de loadEvents',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-13: EventProvider.error es null tras carga exitosa
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — State machine
    test(
      'TC-INT-EVENTS-13: error=null tras carga exitosa',
      () async {
        stubEvents(_events(2));

        await eventProvider.loadEvents();

        expect(eventProvider.error, isNull);

        print('TC-INT-EVENTS-13 PASSED: error=null tras carga exitosa');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-EVENTS-14: Llamadas sucesivas a loadEvents reemplazan los datos
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — State machine (idempotencia de loadEvents)
    // Verifica que los eventos no se acumulan entre llamadas.
    test(
      'TC-INT-EVENTS-14: segunda llamada a loadEvents reemplaza los eventos, no los acumula',
      () async {
        stubEvents(_events(4));
        await eventProvider.loadEvents();

        expect(eventProvider.eventsToday.length, 3);
        expect(eventProvider.eventsWeekly.length, 1);

        // Segunda carga con menos eventos
        when(
          () => mockFiltros.getFilteredEvents(
            categorias: any(named: 'categorias'),
            ciudad: any(named: 'ciudad'),
            comarca: any(named: 'comarca'),
            fechaDesde: any(named: 'fechaDesde'),
            fechaHasta: any(named: 'fechaHasta'),
            precioMax: any(named: 'precioMax'),
            esGratuito: any(named: 'esGratuito'),
            search: any(named: 'search'),
          ),
        ).thenAnswer((_) async => _events(2));

        await eventProvider.loadEvents();

        expect(eventProvider.eventsToday.length, 2);
        expect(eventProvider.eventsWeekly.length, 0);

        print(
          'TC-INT-EVENTS-14 PASSED: segunda carga reemplaza datos sin acumulación',
        );
      },
    );
  });
}
