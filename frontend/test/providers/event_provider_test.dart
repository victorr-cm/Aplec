import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/models/event_model.dart';

class MockApiService extends Mock implements ApiService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });
  late EventProvider eventProvider;
  late MockApiService mockApiService;
  late MockApiServiceFiltros mockFiltrosService;

  setUp(() {
    mockApiService = MockApiService();
    mockFiltrosService = MockApiServiceFiltros();
    eventProvider = EventProvider(
      apiService: mockApiService,
      filtrosService: mockFiltrosService,
    );
  });

  group('EventProvider Tests', () {
    test('Initial state should be correct', () {
      expect(eventProvider.isLoading, false);
      expect(eventProvider.eventsToday, isEmpty);
      expect(eventProvider.eventsWeekly, isEmpty);
      expect(eventProvider.mapEvents, isEmpty);
    });

    test('loadEvents should populate events on success', () async {
      final events = [
        const EventModel(
          id: '1',
          title: 'E1',
          date: 'D1',
          imageUrl: '',
          location: 'L1',
          category: 'C1',
        ),
        const EventModel(
          id: '2',
          title: 'E2',
          date: 'D2',
          imageUrl: '',
          location: 'L2',
          category: 'C2',
        ),
        const EventModel(
          id: '3',
          title: 'E3',
          date: 'D3',
          imageUrl: '',
          location: 'L3',
          category: 'C3',
        ),
        const EventModel(
          id: '4',
          title: 'E4',
          date: 'D4',
          imageUrl: '',
          location: 'L4',
          category: 'C4',
        ),
      ];

      when(
        () => mockFiltrosService.getFilteredEvents(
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

      await eventProvider.loadEvents();

      expect(eventProvider.isLoading, false);
      expect(eventProvider.eventsToday.length, 3);
      expect(eventProvider.eventsWeekly.length, 1);
      expect(eventProvider.error, isNull);
    });

    test('loadMapEvents should populate mapEvents on success', () async {
      final events = [
        const EventModel(
          id: '1',
          title: 'Map Event',
          date: '',
          imageUrl: '',
          location: '',
          category: '',
          latitude: 40.0,
          longitude: 2.0,
        ),
      ];

      when(
        () => mockFiltrosService.getMapEvents(
          latMin: 39.0,
          latMax: 41.0,
          lonMin: 1.0,
          lonMax: 3.0,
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

      await eventProvider.loadMapEvents(
        latMin: 39.0,
        latMax: 41.0,
        lonMin: 1.0,
        lonMax: 3.0,
      );

      expect(eventProvider.mapEvents.length, 1);
      expect(eventProvider.mapEvents.first.title, 'Map Event');
    });

    test(
      'loadEvents should leave events empty when API returns empty',
      () async {
        when(
          () => mockFiltrosService.getFilteredEvents(
            categorias: any(named: 'categorias'),
            ciudad: any(named: 'ciudad'),
            comarca: any(named: 'comarca'),
            fechaDesde: any(named: 'fechaDesde'),
            fechaHasta: any(named: 'fechaHasta'),
            precioMax: any(named: 'precioMax'),
            esGratuito: any(named: 'esGratuito'),
            search: any(named: 'search'),
          ),
        ).thenAnswer((_) async => []);

        await eventProvider.loadEvents();

        expect(eventProvider.eventsWeekly.length, 0);
        expect(eventProvider.eventsToday.length, 0);
      },
    );
    group('EventProvider Error Handling', () {
      test('loadEvents should set error on failure', () async {
        when(
          () => mockFiltrosService.getFilteredEvents(
            categorias: any(named: 'categorias'),
            ciudad: any(named: 'ciudad'),
            comarca: any(named: 'comarca'),
            fechaDesde: any(named: 'fechaDesde'),
            fechaHasta: any(named: 'fechaHasta'),
            precioMax: any(named: 'precioMax'),
            esGratuito: any(named: 'esGratuito'),
            search: any(named: 'search'),
          ),
        ).thenThrow(Exception('API error'));

        await eventProvider.loadEvents();

        expect(eventProvider.error, contains('API error'));
        expect(eventProvider.isLoading, false);
      });
    });

    test('getEventById should return EventModel on success', () async {
      final responseBody = jsonEncode({
        'id': 1,
        'titulo': 'Test Event Details',
        'lat': 40.0,
        'lon': 2.0,
      });

      when(
        () => mockApiService.get(
          '/eventos/1/',
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenAnswer((_) async => http.Response(responseBody, 200));

      final event = await eventProvider.getEventById('1');

      expect(event, isNotNull);
      expect(event!.id, '1');
      expect(event.title, 'Test Event Details');
      expect(event.latitude, 40.0);
    });

    test('getEventById should return null on failure', () async {
      when(
        () => mockApiService.get(
          '/eventos/999/',
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenAnswer((_) async => http.Response('Not Found', 404));

      final event = await eventProvider.getEventById('999');

      expect(event, isNull);
    });

    test(
      'loadRecommendedEvents populates recommendedEvents from list',
      () async {
        final body = jsonEncode([
          {
            'id': 10,
            'titulo': 'Recommended',
            'data_inici': '2026-06-01',
            'es_privat': false,
          },
        ]);
        when(
          () => mockApiService.get('/eventos/feed/', requiresAuth: true),
        ).thenAnswer((_) async => http.Response(body, 200));

        await eventProvider.loadRecommendedEvents();

        expect(eventProvider.recommendedEvents, hasLength(1));
        expect(eventProvider.recommendedEvents.first.title, 'Recommended');
        expect(eventProvider.isLoadingRecommended, false);
      },
    );

    test('loadRecommendedEvents handles paginated response', () async {
      final body = jsonEncode({
        'results': [
          {
            'id': 11,
            'titulo': 'Paged',
            'data_inici': '2026-06-02',
            'es_privat': false,
          },
        ],
      });
      when(
        () => mockApiService.get('/eventos/feed/', requiresAuth: true),
      ).thenAnswer((_) async => http.Response(body, 200));

      await eventProvider.loadRecommendedEvents();
      expect(eventProvider.recommendedEvents.first.title, 'Paged');
    });

    test('fetchCategories loads and sorts categories', () async {
      when(() => mockFiltrosService.getCategorias()).thenAnswer(
        (_) async => [
          {'id': 1, 'nombre': 'Música'},
          {'id': 2, 'nombre': 'Altres'},
        ],
      );

      await eventProvider.fetchCategories();

      expect(eventProvider.categories, hasLength(2));
      expect(eventProvider.categories.last['nombre'], 'Altres');
    });

    test('searchEvents returns empty for blank query', () async {
      final results = await eventProvider.searchEvents('');
      expect(results, isEmpty);
    });

    test('searchEvents returns filtered events', () async {
      when(
        () => mockFiltrosService.getFilteredEvents(search: 'festa'),
      ).thenAnswer(
        (_) async => [
          const EventModel(
            id: '9',
            title: 'Festa',
            date: 'D',
            imageUrl: '',
            location: 'L',
            category: 'C',
          ),
        ],
      );

      final results = await eventProvider.searchEvents('festa');
      expect(results, hasLength(1));
    });

    test('clearCache clears internal caches', () async {
      when(
        () => mockFiltrosService.getFilteredEvents(
          categorias: any(named: 'categorias'),
          ciudad: any(named: 'ciudad'),
          comarca: any(named: 'comarca'),
          fechaDesde: any(named: 'fechaDesde'),
          fechaHasta: any(named: 'fechaHasta'),
          precioMax: any(named: 'precioMax'),
          esGratuito: any(named: 'esGratuito'),
          search: any(named: 'search'),
        ),
      ).thenAnswer(
        (_) async => [
          const EventModel(
            id: '1',
            title: 'E',
            date: 'D',
            imageUrl: '',
            location: 'L',
            category: 'C',
            description: 'desc',
          ),
        ],
      );

      await eventProvider.loadEvents();
      await eventProvider.getEventById('1');
      eventProvider.clearCache();
      expect(eventProvider.mapEvents, isEmpty);
    });

    test('loadMoreEvents appends paginated results', () async {
      eventProvider.setNextUrlForTest('http://test.com/api/eventos/?page=2');
      eventProvider.addEventsWeeklyForTest([]);

      final body = jsonEncode({
        'results': [
          {
            'id': 20,
            'titulo': 'More',
            'data_inici': '2026-06-03',
            'es_privat': false,
          },
        ],
        'next': null,
      });

      when(
        () => mockApiService.get('/api/eventos/?page=2'),
      ).thenAnswer((_) async => http.Response(body, 200));

      await eventProvider.loadMoreEvents();

      expect(eventProvider.eventsWeekly, hasLength(1));
      expect(eventProvider.eventsWeekly.first.title, 'More');
      expect(eventProvider.hasMore, false);
    });

    test('loadCategoriesAndEvents groups events by category', () async {
      when(() => mockFiltrosService.getCategorias()).thenAnswer(
        (_) async => [
          {'id': 1, 'nombre': 'Música'},
          {'id': 2, 'nombre': 'Teatre'},
        ],
      );
      when(
        () => mockFiltrosService.getFilteredEvents(
          categorias: [1],
          ciudad: any(named: 'ciudad'),
          comarca: any(named: 'comarca'),
          fechaDesde: any(named: 'fechaDesde'),
          fechaHasta: any(named: 'fechaHasta'),
          precioMax: any(named: 'precioMax'),
          esGratuito: any(named: 'esGratuito'),
          search: any(named: 'search'),
        ),
      ).thenAnswer(
        (_) async => [
          const EventModel(
            id: '1',
            title: 'Concert',
            date: 'D',
            imageUrl: '',
            location: 'L',
            category: 'Música',
          ),
        ],
      );
      when(
        () => mockFiltrosService.getFilteredEvents(
          categorias: [2],
          ciudad: any(named: 'ciudad'),
          comarca: any(named: 'comarca'),
          fechaDesde: any(named: 'fechaDesde'),
          fechaHasta: any(named: 'fechaHasta'),
          precioMax: any(named: 'precioMax'),
          esGratuito: any(named: 'esGratuito'),
          search: any(named: 'search'),
        ),
      ).thenAnswer((_) async => []);

      await eventProvider.loadCategoriesAndEvents();

      expect(eventProvider.categories, hasLength(2));
      expect(eventProvider.eventsByCategory[1], hasLength(1));
      expect(eventProvider.eventsByCategory[2], isEmpty);
    });
  });
}
