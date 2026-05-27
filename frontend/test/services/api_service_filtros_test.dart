import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });
  late ApiServiceFiltros filtrosService;
  late MockApiService mockApiService;

  setUp(() {
    mockApiService = MockApiService();
    filtrosService = ApiServiceFiltros(apiService: mockApiService);
  });

  group('ApiServiceFiltros Tests', () {
    test('getFilteredEvents should construct URL with query params', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response('[]', 200));

      await filtrosService.getFilteredEvents(
        categorias: [1, 2],
        ciudad: 'Barcelona',
      );

      // Verify URL construction
      verify(
        () => mockApiService.get(
          any(that: contains('categoria=1&categoria=2&ciudad=Barcelona')),
          requiresAuth: true,
        ),
      ).called(1);
    });

    test('getFilteredEvents should handle paginated response', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer(
        (_) async =>
            http.Response('{"results": [{"id": "1", "titulo": "Test"}]}', 200),
      );

      final result = await filtrosService.getFilteredEvents();

      expect(result.length, 1);
      expect(result.first.title, 'Test');
    });

    test('getCategorias should return list of categories', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer(
        (_) async => http.Response('[{"id": 1, "nombre": "C"}]', 200),
      );

      final result = await filtrosService.getCategorias();

      expect(result.length, 1);
      expect(result.first['nombre'], 'C');
    });

    test('getCategorias handles paginated results wrapper', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer(
        (_) async =>
            http.Response('{"results": [{"id": 2, "nombre": "Teatre"}]}', 200),
      );

      final result = await filtrosService.getCategorias();
      expect(result.length, 1);
      expect(result.first['nombre'], 'Teatre');
    });

    test('getCategorias returns empty list on network error', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenThrow(Exception('offline'));

      final result = await filtrosService.getCategorias();
      expect(result, isEmpty);
    });

    test('getCategorias returns empty list on non-200 status', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response('', 500));

      final result = await filtrosService.getCategorias();
      expect(result, isEmpty);
    });

    test('getFilteredEvents returns empty list on error', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenThrow(Exception('fail'));

      final result = await filtrosService.getFilteredEvents(search: 'festa');
      expect(result, isEmpty);
    });

    test('getFilteredEvents applies all optional filters', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response('[]', 200));

      await filtrosService.getFilteredEvents(
        categorias: [3],
        ciudad: 'Girona',
        comarca: 'Selva',
        fechaDesde: DateTime(2026, 1, 1),
        fechaHasta: DateTime(2026, 12, 31),
        precioMax: 25,
        esGratuito: true,
        search: 'concert',
      );

      verify(
        () => mockApiService.get(
          any(
            that: predicate<String>(
              (qs) =>
                  qs.contains('categoria=3') &&
                  qs.contains('ciudad=Girona') &&
                  qs.contains('comarca=Selva') &&
                  qs.contains('fecha_desde=2026-01-01') &&
                  qs.contains('fecha_hasta=2026-12-31') &&
                  qs.contains('precio_max=25') &&
                  qs.contains('es_gratuito=true') &&
                  qs.contains('search=concert'),
            ),
          ),
          requiresAuth: true,
        ),
      ).called(1);
    });

    test('getMapEvents parses list response', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer(
        (_) async => http.Response(
          '[{"id": 1, "titulo": "Map Event", "fecha_inicio": "2026-06-01"}]',
          200,
        ),
      );

      final result = await filtrosService.getMapEvents(
        latMin: 41.0,
        latMax: 42.0,
        lonMin: 1.0,
        lonMax: 3.0,
      );

      expect(result.length, 1);
      expect(result.first.title, 'Map Event');
    });

    test('getMapEvents returns empty list on error', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenThrow(Exception('fail'));

      final result = await filtrosService.getMapEvents();
      expect(result, isEmpty);
    });
  });
}
