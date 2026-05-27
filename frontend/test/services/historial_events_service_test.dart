import 'dart:convert';

import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/historial_events_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

class MockApiService extends Mock implements ApiService {}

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

  test('getHistorial parses list response', () async {
    when(() => mockApi.get(any(), requiresAuth: true)).thenAnswer(
      (_) async => http.Response(
        jsonEncode([
          {
            'id': 1,
            'evento_id': 10,
            'titulo': 'Past Event',
            'descripcion': 'desc',
            'visibilidad': 'publico',
          },
        ]),
        200,
      ),
    );

    final events = await service.getHistorial();
    expect(events, hasLength(1));
    expect(events.first.titulo, 'Past Event');
  });

  test('getHistorial passes comarca query param', () async {
    when(
      () => mockApi.get(any(), requiresAuth: true),
    ).thenAnswer((_) async => http.Response(jsonEncode([]), 200));

    await service.getHistorial(comarca: 'Barcelonès');

    verify(
      () => mockApi.get(
        '/eventos/historial/?page_size=1000&comarca=Barcelon%C3%A8s',
        requiresAuth: true,
      ),
    ).called(1);
  });

  test('getHistorial throws on 401', () async {
    when(
      () => mockApi.get(any(), requiresAuth: true),
    ).thenAnswer((_) async => http.Response('', 401));

    expect(() => service.getHistorial(), throwsA(isA<Exception>()));
  });
}
