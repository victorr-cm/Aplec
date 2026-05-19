import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:aplec/services/private_event_service.dart';
import 'package:aplec/services/api_service.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late PrivateEventService service;
  late MockApiService mockApi;

  setUp(() {
    mockApi = MockApiService();
    service = PrivateEventService(apiService: mockApi);
  });

  // ─────────────────────────────────────────────────────────────────
  // createPrivateEvent
  // ─────────────────────────────────────────────────────────────────
  group('PrivateEventService.createPrivateEvent', () {
    final fechaInicio = DateTime(2026, 6, 15);

    // Equivalence Class válida: HTTP 201 → success true + data del evento
    test(
      'TC-PE-01: devuelve success:true cuando el servidor responde 201',
      () async {
        final body = jsonEncode({'id': 42, 'titulo': 'Fira de Tardor'});
        when(
          () => mockApi.postMultipart(
            any(),
            any(),
            filePath: any(named: 'filePath'),
            fileFieldName: any(named: 'fileFieldName'),
          ),
        ).thenAnswer((_) async => http.Response(body, 201));

        final result = await service.createPrivateEvent(
          titulo: 'Fira de Tardor',
          fechaInicio: fechaInicio,
          direccion: 'Carrer Major 1',
          municipio: 'Barcelona',
          codigoPostal: '08001',
          provincia: 'Barcelona',
        );

        expect(result['success'], isTrue);
        expect((result['data'] as Map)['titulo'], equals('Fira de Tardor'));
      },
    );

    // Equivalence Class inválida (4xx): HTTP 400 → success false + mensaje de error
    test(
      'TC-PE-02: devuelve success:false con mensaje cuando el servidor responde 400',
      () async {
        final body = jsonEncode({
          'titulo': ['Este campo no puede estar en blanco.'],
        });
        when(
          () => mockApi.postMultipart(
            any(),
            any(),
            filePath: any(named: 'filePath'),
            fileFieldName: any(named: 'fileFieldName'),
          ),
        ).thenAnswer((_) async => http.Response(body, 400));

        final result = await service.createPrivateEvent(
          titulo: '',
          fechaInicio: fechaInicio,
          direccion: 'Carrer Major 1',
          municipio: 'Barcelona',
          codigoPostal: '08001',
          provincia: 'Barcelona',
        );

        expect(result['success'], isFalse);
        expect(result['message'], isA<String>());
      },
    );

    // Boundary Value: HTTP 500 (error servidor) → success false
    test(
      'TC-PE-03: devuelve success:false cuando el servidor responde 500',
      () async {
        when(
          () => mockApi.postMultipart(
            any(),
            any(),
            filePath: any(named: 'filePath'),
            fileFieldName: any(named: 'fileFieldName'),
          ),
        ).thenAnswer(
          (_) async => http.Response('{"detail":"Internal Server Error"}', 500),
        );

        final result = await service.createPrivateEvent(
          titulo: 'Test',
          fechaInicio: fechaInicio,
          direccion: 'Carrer Major 1',
          municipio: 'Barcelona',
          codigoPostal: '08001',
          provincia: 'Barcelona',
        );

        expect(result['success'], isFalse);
        expect(result['statusCode'], equals(500));
      },
    );

    // Boundary Value: respuesta con body vacío no lanza excepción
    test(
      'TC-PE-05: maneja respuesta 201 con body vacío sin excepción',
      () async {
        when(
          () => mockApi.postMultipart(
            any(),
            any(),
            filePath: any(named: 'filePath'),
            fileFieldName: any(named: 'fileFieldName'),
          ),
        ).thenAnswer((_) async => http.Response('', 201));

        final result = await service.createPrivateEvent(
          titulo: 'Evento',
          fechaInicio: fechaInicio,
          direccion: 'Carrer Major 1',
          municipio: 'Barcelona',
          codigoPostal: '08001',
          provincia: 'Barcelona',
        );

        expect(result['success'], isTrue);
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // updatePrivateEvent
  // ─────────────────────────────────────────────────────────────────
  group('PrivateEventService.updatePrivateEvent', () {
    // Equivalence Class válida: HTTP 200 → success true
    test(
      'TC-PE-06: devuelve success:true cuando el servidor responde 200',
      () async {
        when(
          () => mockApi.putMultipart(
            any(),
            any(),
            filePath: any(named: 'filePath'),
            fileFieldName: any(named: 'fileFieldName'),
          ),
        ).thenAnswer((_) async => http.Response('{}', 200));

        final result = await service.updatePrivateEvent(
          eventId: 1,
          titulo: 'Nuevo título',
          fechaInicio: DateTime(2026, 7, 1),
          direccion: 'Carrer Major 1',
          municipio: 'Barcelona',
          codigoPostal: '08001',
          provincia: 'Barcelona',
        );

        expect(result['success'], isTrue);
      },
    );

    // Equivalence Class inválida: HTTP 404 → success false
    test(
      'TC-PE-07: devuelve success:false cuando el evento no existe (404)',
      () async {
        when(
          () => mockApi.putMultipart(
            any(),
            any(),
            filePath: any(named: 'filePath'),
            fileFieldName: any(named: 'fileFieldName'),
          ),
        ).thenAnswer(
          (_) async => http.Response('{"detail":"No encontrado."}', 404),
        );

        final result = await service.updatePrivateEvent(
          eventId: 99999,
          titulo: 'Inexistente',
          fechaInicio: DateTime(2026, 7, 1),
          direccion: 'Carrer Major 1',
          municipio: 'Barcelona',
          codigoPostal: '08001',
          provincia: 'Barcelona',
        );

        expect(result['success'], isFalse);
        expect(result['message'], equals('No encontrado.'));
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // deletePrivateEvent
  // ─────────────────────────────────────────────────────────────────
  group('PrivateEventService.deletePrivateEvent', () {
    // Equivalence Class válida: HTTP 204 → success true
    test(
      'TC-PE-DEL-01: devuelve success:true cuando el servidor responde 204',
      () async {
        when(
          () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => http.Response('', 204));

        final result = await service.deletePrivateEvent(42);

        expect(result['success'], isTrue);
      },
    );

    // Equivalence Class inválida: HTTP 403 → success false
    test(
      'TC-PE-DEL-02: devuelve success:false cuando el servidor responde 403',
      () async {
        when(
          () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer(
          (_) async => http.Response('{"detail": "Forbidden"}', 403),
        );

        final result = await service.deletePrivateEvent(42);

        expect(result['success'], isFalse);
        expect(result['statusCode'], 403);
      },
    );

    // Equivalence Class inválida: HTTP 404 → success false con mensaje
    test(
      'TC-PE-DEL-03: devuelve success:false cuando el evento no existe (404)',
      () async {
        when(
          () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer(
          (_) async => http.Response('{"detail":"No encontrado."}', 404),
        );

        final result = await service.deletePrivateEvent(99999);

        expect(result['success'], isFalse);
        expect(result['message'], equals('No encontrado.'));
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // getMyEvents
  // ─────────────────────────────────────────────────────────────────
  group('PrivateEventService.getMyEvents', () {
    // Equivalence Class válida: respuesta paginada (objeto con 'results')
    test(
      'TC-PE-08: extrae lista de resultados paginados correctamente',
      () async {
        final body = jsonEncode({
          'count': 2,
          'results': [
            {'id': 1, 'titulo': 'Evento A'},
            {'id': 2, 'titulo': 'Evento B'},
          ],
        });
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => http.Response(body, 200));

        final result = await service.getMyEvents();

        expect(result, hasLength(2));
        expect(result.first['titulo'], equals('Evento A'));
      },
    );

    // Equivalence Class válida: respuesta como lista directa
    test(
      'TC-PE-09: extrae lista cuando la respuesta es un array directo',
      () async {
        final body = jsonEncode([
          {'id': 3, 'titulo': 'Evento C'},
        ]);
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => http.Response(body, 200));

        final result = await service.getMyEvents();

        expect(result, hasLength(1));
      },
    );

    // Equivalence Class inválida: HTTP 401 → lanza excepción
    test('TC-PE-10: lanza excepción cuando el servidor responde 401', () async {
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer(
        (_) async => http.Response('{"detail":"No autenticado."}', 401),
      );

      expect(service.getMyEvents(), throwsException);
    });
  });

  // ─────────────────────────────────────────────────────────────────
  // getReceivedRequests
  // ─────────────────────────────────────────────────────────────────
  group('PrivateEventService.getReceivedRequests', () {
    // Equivalence Class válida
    test('TC-PE-11: devuelve lista de solicitudes recibidas', () async {
      final body = jsonEncode([
        {'id': 10, 'estado': 'pendiente'},
        {'id': 11, 'estado': 'aceptado'},
      ]);
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response(body, 200));

      final result = await service.getReceivedRequests(1);

      expect(result, hasLength(2));
      expect(result.first['estado'], equals('pendiente'));
    });

    // Equivalence Class inválida: error de servidor
    test('TC-PE-12: lanza excepción cuando falla la petición', () async {
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response('{"error":"Forbidden"}', 403));

      expect(service.getReceivedRequests(1), throwsException);
    });
  });

  // ─────────────────────────────────────────────────────────────────
  // respondToRequest
  // ─────────────────────────────────────────────────────────────────
  group('PrivateEventService.respondToRequest', () {
    // Equivalence Class válida: HTTP 200 → success true
    test(
      'TC-PE-13: devuelve success:true al aceptar solicitud (200)',
      () async {
        when(
          () => mockApi.put(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response('{}', 200));

        final result = await service.respondToRequest(
          eventoUsuarioId: 1,
          solicitudId: 10,
          estado: 'aceptado',
        );

        expect(result['success'], isTrue);
      },
    );

    // Equivalence Class inválida: HTTP 404 → success false con mensaje
    test(
      'TC-PE-14: devuelve success:false cuando la solicitud no existe (404)',
      () async {
        when(
          () => mockApi.put(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer(
          (_) async =>
              http.Response('{"detail":"Solicitud no encontrada."}', 404),
        );

        final result = await service.respondToRequest(
          eventoUsuarioId: 1,
          solicitudId: 99999,
          estado: 'rechazado',
        );

        expect(result['success'], isFalse);
        expect(result['message'], contains('Solicitud'));
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // getParticipants
  // ─────────────────────────────────────────────────────────────────
  group('PrivateEventService.getParticipants', () {
    // Equivalence Class válida: HTTP 200 → lista de participantes
    test(
      'TC-PE-GP-01: devuelve lista de participantes cuando el servidor responde 200',
      () async {
        final body = jsonEncode([
          {'id': 1, 'username': 'alice', 'estado': 'aceptado'},
          {'id': 2, 'username': 'bob', 'estado': 'pendiente'},
        ]);
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => http.Response(body, 200));

        final result = await service.getParticipants(42);

        expect(result, hasLength(2));
        expect(result.first['username'], equals('alice'));
        expect(result.first['estado'], equals('aceptado'));
      },
    );

    // Equivalence Class inválida: HTTP 403 → lanza excepción
    test(
      'TC-PE-GP-02: lanza excepción cuando el servidor responde 403',
      () async {
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer(
          (_) async => http.Response('{"detail":"Forbidden"}', 403),
        );

        expect(service.getParticipants(42), throwsException);
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // getParticipants URL (T07)
  // ─────────────────────────────────────────────────────────────────
  group('PrivateEventService.getParticipants URL', () {
    test(
      'TC-PE-GP-URL: llama a /eventos-privados/7/solicitudes/participantes/',
      () async {
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await service.getParticipants(7);

        verify(
          () => mockApi.get(
            '/eventos-privados/7/solicitudes/participantes/',
            requiresAuth: true,
          ),
        ).called(1);
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // cancelParticipant (T31)
  // ─────────────────────────────────────────────────────────────────
  group('PrivateEventService.cancelParticipant', () {
    // TC-PE-CP-1: 204 → success true
    test(
      'TC-PE-CP-1: devuelve success:true cuando el servidor responde 204',
      () async {
        when(
          () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => http.Response('', 204));

        final result = await service.cancelParticipant(
          eventoUsuarioId: 5,
          solicitudId: 3,
        );

        expect(result['success'], isTrue);
      },
    );

    // TC-PE-CP-2: non-204 → success false
    test(
      'TC-PE-CP-2: devuelve success:false cuando el servidor responde 403',
      () async {
        when(
          () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer(
          (_) async => http.Response('{"detail":"Forbidden"}', 403),
        );

        final result = await service.cancelParticipant(
          eventoUsuarioId: 5,
          solicitudId: 3,
        );

        expect(result['success'], isFalse);
        expect(result['message'], isA<String>());
      },
    );

    // TC-PE-CP-3: verifica URL DELETE /eventos-privados/5/participantes/3/
    test(
      'TC-PE-CP-3: llama a DELETE /eventos-privados/5/participantes/3/',
      () async {
        when(
          () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => http.Response('', 204));

        await service.cancelParticipant(
          eventoUsuarioId: 5,
          solicitudId: 3,
        );

        verify(
          () => mockApi.delete(
            '/eventos-privados/5/participantes/3/',
            requiresAuth: true,
          ),
        ).called(1);
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // validateQr
  // ─────────────────────────────────────────────────────────────────
  group('PrivateEventService.validateQr', () {
    // Equivalence Class válida: token válido primera vez
    test(
      'TC-PE-VQ-01: devuelve success:true, valid:true con nombre cuando el token es válido',
      () async {
        final body = jsonEncode({
          'success': true,
          'valid': true,
          'nombre': 'Alice',
        });
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(body, 200));

        final result = await service.validateQr(eventoId: 10, token: 'uuid-123');

        expect(result['success'], isTrue);
        expect(result['valid'], isTrue);
        expect(result['nombre'], equals('Alice'));
      },
    );

    // Equivalence Class: token ya usado
    test(
      'TC-PE-VQ-02: devuelve success:true, valid:false con reason:already_used cuando el token ya fue usado',
      () async {
        final body = jsonEncode({
          'success': true,
          'valid': false,
          'reason': 'already_used',
        });
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(body, 200));

        final result = await service.validateQr(eventoId: 10, token: 'uuid-used');

        expect(result['success'], isTrue);
        expect(result['valid'], isFalse);
        expect(result['reason'], equals('already_used'));
      },
    );

    // Equivalence Class inválida: HTTP 401 → lanza excepción
    test(
      'TC-PE-VQ-03: lanza excepción cuando el servidor responde 401',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer(
          (_) async => http.Response('{"detail":"No autenticado."}', 401),
        );

        expect(
          service.validateQr(eventoId: 10, token: 'uuid-invalid'),
          throwsException,
        );
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // _extractError (indirectamente a través de llamadas con error)
  // ─────────────────────────────────────────────────────────────────
  group('PrivateEventService._extractError (via responses de error)', () {
    // Boundary Value: campo 'detail' en JSON
    test('TC-PE-15: extrae mensaje del campo "detail"', () async {
      when(
        () => mockApi.postMultipart(
          any(),
          any(),
          filePath: any(named: 'filePath'),
          fileFieldName: any(named: 'fileFieldName'),
        ),
      ).thenAnswer(
        (_) async => http.Response('{"detail":"Token inválido."}', 401),
      );

      final result = await service.createPrivateEvent(
        titulo: 'X',
        fechaInicio: DateTime.now(),
        direccion: 'Carrer Major 1',
        municipio: 'Barcelona',
        codigoPostal: '08001',
        provincia: 'Barcelona',
      );

      expect(result['message'], equals('Token inválido.'));
    });

    // Boundary Value: campo 'error' en JSON
    test('TC-PE-16: extrae mensaje del campo "error"', () async {
      when(
        () => mockApi.postMultipart(
          any(),
          any(),
          filePath: any(named: 'filePath'),
          fileFieldName: any(named: 'fileFieldName'),
        ),
      ).thenAnswer(
        (_) async => http.Response('{"error":"Acceso denegado."}', 403),
      );

      final result = await service.createPrivateEvent(
        titulo: 'X',
        fechaInicio: DateTime.now(),
        direccion: 'Carrer Major 1',
        municipio: 'Barcelona',
        codigoPostal: '08001',
        provincia: 'Barcelona',
      );

      expect(result['message'], equals('Acceso denegado.'));
    });

    // Boundary Value: JSON malformado → mensaje genérico de fallback
    test(
      'TC-PE-17: usa mensaje genérico cuando el body no es JSON válido',
      () async {
        when(
          () => mockApi.postMultipart(
            any(),
            any(),
            filePath: any(named: 'filePath'),
            fileFieldName: any(named: 'fileFieldName'),
          ),
        ).thenAnswer(
          (_) async => http.Response('error interno del servidor', 500),
        );

        final result = await service.createPrivateEvent(
          titulo: 'X',
          fechaInicio: DateTime.now(),
          direccion: 'Carrer Major 1',
          municipio: 'Barcelona',
          codigoPostal: '08001',
          provincia: 'Barcelona',
        );

        expect(
          result['message'],
          equals('No se pudo crear el evento privado.'),
        );
      },
    );
  });
}
