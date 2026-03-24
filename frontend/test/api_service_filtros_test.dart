import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/models/event_model.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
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
      final responseBody = {
        'results': [
          {'id': '1', 'titulo': 'Test'},
        ],
      };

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
      when(() => mockApiService.get(any())).thenAnswer(
        (_) async => http.Response('[{"id": 1, "nombre": "C"}]', 200),
      );

      final result = await filtrosService.getCategorias();

      expect(result.length, 1);
      expect(result.first['nombre'], 'C');
    });
  });
}
