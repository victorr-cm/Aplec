import 'dart:convert';

import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/historial_events_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

class MockApiService extends Mock implements ApiService {}

Map<String, dynamic> _envelope({
  int count = 0,
  String? next,
  List<dynamic> results = const [],
}) => {'count': count, 'next': next, 'previous': null, 'results': results};

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockApiService mockApi;
  late HistorialEventsService service;

  setUp(() {
    mockApi = MockApiService();
    service = HistorialEventsService.forTesting(mockApi);
  });

  test('getHistorialPage parses paginated envelope', () async {
    when(() => mockApi.get(any(), requiresAuth: true)).thenAnswer(
      (_) async => http.Response(
        jsonEncode(
          _envelope(
            count: 1,
            results: [
              {
                'id': 1,
                'evento_id': 10,
                'titulo': 'Past Event',
                'descripcion': 'desc',
                'visibilidad': 'publico',
              },
            ],
          ),
        ),
        200,
      ),
    );

    final page = await service.getHistorialPage(page: 1);
    expect(page.totalCount, 1);
    expect(page.events, hasLength(1));
    expect(page.events.first.titulo, 'Past Event');
    expect(page.hasNext, isFalse);
  });

  test('getHistorialPage passes comarca query param', () async {
    when(
      () => mockApi.get(any(), requiresAuth: true),
    ).thenAnswer((_) async => http.Response(jsonEncode(_envelope()), 200));

    await service.getHistorialPage(page: 1, comarca: 'Barcelonès');

    verify(
      () => mockApi.get(
        '/eventos/historial/?page=1&comarca=Barcelon%C3%A8s',
        requiresAuth: true,
      ),
    ).called(1);
  });

  test('getHistorialPage throws on 401', () async {
    when(
      () => mockApi.get(any(), requiresAuth: true),
    ).thenAnswer((_) async => http.Response('', 401));

    expect(() => service.getHistorialPage(page: 1), throwsA(isA<Exception>()));
  });

  test('getCount returns totalCount from first page', () async {
    when(() => mockApi.get(any(), requiresAuth: true)).thenAnswer(
      (_) async => http.Response(jsonEncode(_envelope(count: 42)), 200),
    );

    final count = await service.getCount();
    expect(count, 42);
  });

  test('hasNext is true when next is non-null', () async {
    when(() => mockApi.get(any(), requiresAuth: true)).thenAnswer(
      (_) async => http.Response(
        jsonEncode(
          _envelope(
            count: 100,
            next: 'http://test.com/api/eventos/historial/?page=2',
          ),
        ),
        200,
      ),
    );

    final page = await service.getHistorialPage(page: 1);
    expect(page.hasNext, isTrue);
  });
}
