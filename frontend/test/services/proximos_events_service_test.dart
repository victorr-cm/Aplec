import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/proximos_events_service.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockApiService mockApi;
  late ProximosEventsService service;

  setUp(() {
    mockApi = MockApiService();
    service = ProximosEventsService.forTesting(mockApi);
  });

  group('ProximosEventsService.getProximos', () {
    test(
      'TC-PES-01: devuelve lista vacía cuando el servidor responde []',
      () async {
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        final result = await service.getProximos();

        expect(result, isEmpty);
      },
    );

    test('TC-PES-02: parsea correctamente un evento próximo', () async {
      final body = jsonEncode([
        {
          'id': 1,
          'evento_id': 42,
          'titulo': 'Festival Futur',
          'descripcion': 'Un festival',
          'fecha_inicio': '2026-06-01',
          'fecha_fin': '2026-06-02',
          'imagen_url': 'https://example.com/img.jpg',
          'ubicacion': {'ciudad': 'Barcelona'},
          'categorias': [
            {'nombre': 'Tradicional'},
          ],
          'status': 'registrada',
          'created_at': '2026-05-01T10:00:00Z',
        },
      ]);
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response(body, 200));

      final result = await service.getProximos();

      expect(result.length, 1);
      expect(result.first.titulo, 'Festival Futur');
      expect(result.first.eventoId, 42);
      expect(result.first.ciudad, 'Barcelona');
      expect(result.first.categoria, 'Tradicional');
    });

    test('TC-PES-03: parsea respuesta paginada con campo results', () async {
      final body = jsonEncode({
        'count': 1,
        'next': null,
        'previous': null,
        'results': [
          {
            'id': 2,
            'evento_id': 99,
            'titulo': 'Concert',
            'descripcion': 'desc',
            'fecha_inicio': '2026-07-10',
            'fecha_fin': null,
            'imagen_url': null,
            'ubicacion': null,
            'categorias': [],
            'status': 'registrada',
            'created_at': '2026-05-01T10:00:00Z',
          },
        ],
      });
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response(body, 200));

      final result = await service.getProximos();

      expect(result.length, 1);
      expect(result.first.titulo, 'Concert');
    });

    test(
      'TC-PES-04: lanza excepción cuando el servidor responde 401',
      () async {
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => http.Response('Unauthorized', 401));

        expect(() => service.getProximos(), throwsA(isA<Exception>()));
      },
    );

    test(
      'TC-PES-05: lanza excepción ante un error de red (SocketException)',
      () async {
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenThrow(const SocketException('no network'));

        expect(() => service.getProximos(), throwsA(isA<Exception>()));
      },
    );

    test('TC-PES-06: lanza excepción ante timeout', () async {
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenThrow(TimeoutException('timeout'));

      expect(() => service.getProximos(), throwsA(isA<Exception>()));
    });
  });

  group('ProximoEventoModel.fromJson — tokenQr + esPrivado', () {
    test(
      'TC-PES-07: parsea token_qr y es_privado:true correctamente',
      () {
        final json = {
          'id': 10,
          'evento_id': 55,
          'titulo': 'Festa Privada',
          'descripcion': 'Una festa',
          'fecha_inicio': '2026-09-01',
          'fecha_fin': null,
          'imagen_url': null,
          'ubicacion': null,
          'categorias': [],
          'token_qr': 'abc-123-uuid',
          'es_privado': true,
        };

        final model = ProximoEventoModel.fromJson(json);

        expect(model.tokenQr, 'abc-123-uuid');
        expect(model.esPrivado, true);
      },
    );

    test(
      'TC-PES-08: tokenQr es null cuando no hay campo token_qr',
      () {
        final json = {
          'id': 11,
          'evento_id': 56,
          'titulo': 'Event Públic',
          'descripcion': 'Un event',
          'fecha_inicio': null,
          'fecha_fin': null,
          'imagen_url': null,
          'ubicacion': null,
          'categorias': [],
        };

        final model = ProximoEventoModel.fromJson(json);

        expect(model.tokenQr, isNull);
        expect(model.esPrivado, false);
      },
    );

    test(
      'TC-PES-09: esPrivado es false cuando es_privado no está presente',
      () {
        final json = {
          'id': 12,
          'evento_id': 57,
          'titulo': 'Event sense camp',
          'descripcion': '',
          'fecha_inicio': null,
          'fecha_fin': null,
          'imagen_url': null,
          'ubicacion': null,
          'categorias': [],
        };

        final model = ProximoEventoModel.fromJson(json);

        expect(model.esPrivado, false);
      },
    );
  });

  // T16 — RED tests for tokenQrUsat field
  group('ProximoEventoModel.fromJson — tokenQrUsat', () {
    test('TC-PES-XX-1: token_qr_usado: true → tokenQrUsat == true', () {
      final json = {
        'id': 20,
        'evento_id': 60,
        'titulo': 'Event QR usat',
        'descripcion': '',
        'fecha_inicio': null,
        'fecha_fin': null,
        'imagen_url': null,
        'ubicacion': null,
        'categorias': [],
        'token_qr_usado': true,
      };

      final model = ProximoEventoModel.fromJson(json);

      expect(model.tokenQrUsat, true);
    });

    test('TC-PES-XX-2: token_qr_usado: false → tokenQrUsat == false', () {
      final json = {
        'id': 21,
        'evento_id': 61,
        'titulo': 'Event QR no usat',
        'descripcion': '',
        'fecha_inicio': null,
        'fecha_fin': null,
        'imagen_url': null,
        'ubicacion': null,
        'categorias': [],
        'token_qr_usado': false,
      };

      final model = ProximoEventoModel.fromJson(json);

      expect(model.tokenQrUsat, false);
    });

    test(
      'TC-PES-XX-3: no token_qr_usado key → tokenQrUsat defaults to false',
      () {
        final json = {
          'id': 22,
          'evento_id': 62,
          'titulo': 'Event sense camp qr',
          'descripcion': '',
          'fecha_inicio': null,
          'fecha_fin': null,
          'imagen_url': null,
          'ubicacion': null,
          'categorias': [],
        };

        final model = ProximoEventoModel.fromJson(json);

        expect(model.tokenQrUsat, false);
      },
    );
  });
}
