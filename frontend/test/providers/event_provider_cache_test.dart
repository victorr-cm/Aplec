import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:aplec/models/event_model.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';

class MockApiService extends Mock implements ApiService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

class MockHttpClient extends Mock implements http.Client {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://testserver/api');
  });

  late MockApiService mockApiService;
  late MockApiServiceFiltros mockFiltros;
  late EventProvider provider;

  setUp(() {
    mockApiService = MockApiService();
    mockFiltros = MockApiServiceFiltros();
    provider = EventProvider(
      apiService: mockApiService,
      filtrosService: mockFiltros,
    );
  });

  group('EventProvider in-memory cache', () {
    test('getEventById returns cached event without HTTP call', () async {
      final eventJson = {
        'id': '42',
        'titulo': 'Festa Major',
        'descripcion': 'Desc',
        'fecha_inicio': '2026-05-10',
        'imagen_url': 'https://example.com/img.jpg',
        'ubicacion': {'ciudad': 'Barcelona'},
        'categorias': [],
        'es_gratuito': true,
        'precio_entrada': null,
        'activo': true,
        'tipo': 'api',
      };

      // Primera llamada — simula respuesta HTTP
      when(
        () => mockApiService.get('/eventos/42/'),
      ).thenAnswer((_) async => http.Response(jsonEncode(eventJson), 200));

      final first = await provider.getEventById('42');
      expect(first, isNotNull);
      expect(first!.id, '42');

      // Segunda llamada — NO debe llamar al service
      final second = await provider.getEventById('42');
      expect(second, isNotNull);
      expect(second!.id, '42');

      // Verificar que mockApiService.get solo se llamó UNA vez
      verify(() => mockApiService.get('/eventos/42/')).called(1);
    });

    test('loadMapEvents with same bbox uses cache on second call', () async {
      final events = [
        const EventModel(
          id: '1',
          title: 'Evento',
          date: '2026-05-10',
          imageUrl: 'https://example.com/img.jpg',
          location: 'Barcelona',
          category: '',
          latitude: 41.39,
          longitude: 2.15,
        ),
      ];

      when(
        () => mockFiltros.getMapEvents(
          latMin: any(named: 'latMin'),
          latMax: any(named: 'latMax'),
          lonMin: any(named: 'lonMin'),
          lonMax: any(named: 'lonMax'),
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

      await provider.loadMapEvents(
        latMin: 41.0,
        latMax: 42.0,
        lonMin: 2.0,
        lonMax: 3.0,
      );

      await provider.loadMapEvents(
        latMin: 41.0,
        latMax: 42.0,
        lonMin: 2.0,
        lonMax: 3.0,
      );

      // Solo una llamada al servicio pese a dos invocaciones
      verify(
        () => mockFiltros.getMapEvents(
          latMin: any(named: 'latMin'),
          latMax: any(named: 'latMax'),
          lonMin: any(named: 'lonMin'),
          lonMax: any(named: 'lonMax'),
          categorias: any(named: 'categorias'),
          ciudad: any(named: 'ciudad'),
          comarca: any(named: 'comarca'),
          fechaDesde: any(named: 'fechaDesde'),
          fechaHasta: any(named: 'fechaHasta'),
          precioMax: any(named: 'precioMax'),
          esGratuito: any(named: 'esGratuito'),
          search: any(named: 'search'),
        ),
      ).called(1);
    });

    test(
      'loadMoreEvents appends to existing list without clearing it',
      () async {
        // Segunda página
        final page2 = {
          'count': 40,
          'next': null,
          'previous': 'http://testserver/api/eventos/?page=1',
          'results': [
            {
              'id': '2',
              'titulo': 'E2',
              'fecha_inicio': '2026-05-11',
              'imagen_url': '',
              'ubicacion': null,
              'categorias': [],
              'es_gratuito': false,
              'precio_entrada': '10.00',
              'activo': true,
              'tipo': 'api',
            },
          ],
        };

        when(
          () => mockApiService.get(any()),
        ).thenAnswer((_) async => http.Response(jsonEncode(page2), 200));

        // Inyectar estado de primera página manualmente via método público
        provider.setNextUrlForTest('http://testserver/api/eventos/?page=2');
        provider.addEventsWeeklyForTest([]);

        await provider.loadMoreEvents();

        expect(provider.eventsWeekly.length, 1);
        expect(provider.hasMore, false);
      },
    );
  });
}
