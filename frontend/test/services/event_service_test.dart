import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:aplec/services/event_service.dart';
import 'package:aplec/services/api_service.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockApiService mockApi;
  late EventService service;

  setUp(() {
    mockApi = MockApiService();
    service = EventService.forTesting(mockApi);
  });

  // ─────────────────────────────────────────────────────────────────
  // Singleton pattern
  // ─────────────────────────────────────────────────────────────────
  group('EventService singleton', () {
    // El patrón singleton garantiza que la factoría devuelve siempre la misma instancia
    test('TC-ES-01: EventService() devuelve siempre la misma instancia', () {
      final a = EventService();
      final b = EventService();
      expect(identical(a, b), isTrue);
    });
  });

  // ─────────────────────────────────────────────────────────────────
  // requestAccess
  // ─────────────────────────────────────────────────────────────────
  group('EventService.requestAccess', () {
    // Equivalence Class válida: HTTP 201 → success true
    test(
      'TC-ES-02: devuelve success:true cuando el servidor responde 201',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response('{}', 201));

        final result = await service.requestAccess(42);

        expect(result['success'], isTrue);
      },
    );

    // Equivalence Class inválida (4xx): ya existe la solicitud → success false
    test(
      'TC-ES-03: devuelve success:false con mensaje cuando ya existe solicitud (400)',
      () async {
        final body = jsonEncode({
          'detail': 'Ya has enviado una solicitud para este evento.',
        });
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(body, 400));

        final result = await service.requestAccess(42);

        expect(result['success'], isFalse);
        expect(result['message'], isA<String>());
      },
    );

    // Equivalence Class inválida (4xx): sin autenticación → success false
    test(
      'TC-ES-04: devuelve success:false cuando el usuario no está autenticado (401)',
      () async {
        final body = jsonEncode({
          'detail': 'Las credenciales de autenticación no se proveyeron.',
        });
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(body, 401));

        final result = await service.requestAccess(1);

        expect(result['success'], isFalse);
      },
    );

    // Boundary Value: SocketException → mensaje de red
    test(
      'TC-ES-05: devuelve mensaje de sin conexión cuando hay SocketException',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenThrow(const SocketException('Network unreachable'));

        final result = await service.requestAccess(1);

        expect(result['success'], isFalse);
        expect(result['message'], equals('Sin conexión a internet.'));
      },
    );

    // Boundary Value: TimeoutException → mensaje de timeout
    test(
      'TC-ES-06: devuelve mensaje de timeout cuando la petición tarda demasiado',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenThrow(TimeoutException('Request timeout'));

        final result = await service.requestAccess(1);

        expect(result['success'], isFalse);
        expect(result['message'], contains('tardó demasiado'));
      },
    );

    // Boundary Value: error genérico inesperado → capturado
    test(
      'TC-ES-07: captura errores inesperados y devuelve success:false',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenThrow(Exception('Unexpected error'));

        final result = await service.requestAccess(1);

        expect(result['success'], isFalse);
        expect(result['message'], isA<String>());
      },
    );

    // Equivalence Class: campo 'error' en respuesta de fallo
    test(
      'TC-ES-08: extrae mensaje del campo "error" en respuesta JSON',
      () async {
        final body = jsonEncode({'error': 'Evento no encontrado.'});
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(body, 404));

        final result = await service.requestAccess(999);

        expect(result['message'], equals('Evento no encontrado.'));
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // addToGoogleCalendar
  // ─────────────────────────────────────────────────────────────────
  group('EventService.addToGoogleCalendar', () {
    // Equivalence Class válida: HTTP 201 → success true
    test(
      'TC-ES-09: devuelve success:true cuando el servidor responde 201',
      () async {
        final body = jsonEncode({
          'message': 'Evento añadido al calendario.',
          'calendar_link': 'https://calendar.google.com/event?eid=123',
        });
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(body, 201));

        final result = await service.addToGoogleCalendar(42);

        expect(result['success'], isTrue);
        expect(result['message'], equals('Evento añadido al calendario.'));
        expect(
          result['calendar_link'],
          equals('https://calendar.google.com/event?eid=123'),
        );
      },
    );

    // Equivalence Class especial (401 con auth_url): requiere autenticación en Google
    test(
      'TC-ES-10: devuelve needs_auth:true y construye auth_url completa cuando el servidor responde 401 con auth_url',
      () async {
        final body = jsonEncode({
          'error': 'No tienes Google Calendar conectado.',
          'auth_url': '/api/google/auth/',
        });
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(body, 401));

        when(
          () => mockApi.getToken(),
        ).thenAnswer((_) async => 'fake_jwt_token');

        final result = await service.addToGoogleCalendar(42);

        expect(result['success'], isFalse);
        expect(result['needs_auth'], isTrue);
        expect(
          result['auth_url'],
          equals('http://test.com/api/google/auth/?token=fake_jwt_token'),
        );
      },
    );

    // Equivalence Class inválida: HTTP 400 → success false
    test(
      'TC-ES-11: devuelve success:false con mensaje cuando hay un error del servidor (ej. 400)',
      () async {
        final body = jsonEncode({
          'error': 'El evento no tiene fecha válida o ya ha pasado.',
        });
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(body, 400));

        final result = await service.addToGoogleCalendar(42);

        expect(result['success'], isFalse);
        expect(
          result['message'],
          equals('El evento no tiene fecha válida o ya ha pasado.'),
        );
      },
    );

    // Boundary Value: SocketException → mensaje de red
    test(
      'TC-ES-12: devuelve mensaje de sin conexión cuando hay SocketException',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenThrow(const SocketException('Network unreachable'));

        final result = await service.addToGoogleCalendar(1);

        expect(result['success'], isFalse);
        expect(result['message'], equals('Sin conexión a internet.'));
      },
    );

    // Boundary Value: TimeoutException → mensaje de timeout
    test(
      'TC-ES-13: devuelve mensaje de timeout cuando la petición tarda demasiado',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenThrow(TimeoutException('Request timeout'));

        final result = await service.addToGoogleCalendar(1);

        expect(result['success'], isFalse);
        expect(result['message'], contains('tardó demasiado'));
      },
    );

    // Boundary Value: error genérico inesperado → capturado
    test(
      'TC-ES-14: captura errores inesperados y devuelve success:false',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenThrow(Exception('Unexpected error'));

        final result = await service.addToGoogleCalendar(1);

        expect(result['success'], isFalse);
        expect(result['message'], contains('Unexpected error'));
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // unregisterAttendance
  // ─────────────────────────────────────────────────────────────────
  group('EventService.unregisterAttendance', () {
    // Equivalence Class válida: HTTP 204 → success true
    test(
      'TC-ES-15: devuelve success:true cuando el servidor responde 204',
      () async {
        when(
          () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => http.Response('', 204));

        final result = await service.unregisterAttendance(42);

        expect(result['success'], isTrue);
      },
    );

    // Equivalence Class inválida: 404 → asistencia no existe
    test(
      'TC-ES-16: devuelve success:false cuando la asistencia no existe (404)',
      () async {
        final body = jsonEncode({'detail': 'No encontrado.'});
        when(
          () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => http.Response(body, 404));

        final result = await service.unregisterAttendance(99);

        expect(result['success'], isFalse);
        expect(result['message'], isA<String>());
      },
    );

    // Boundary Value: SocketException → mensaje de red
    test(
      'TC-ES-17: devuelve mensaje de sin conexión cuando hay SocketException',
      () async {
        when(
          () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenThrow(const SocketException('Network unreachable'));

        final result = await service.unregisterAttendance(42);

        expect(result['success'], isFalse);
        expect(result['message'], equals('Sin conexión a internet.'));
      },
    );

    // Boundary Value: TimeoutException → mensaje de timeout
    test(
      'TC-ES-18: devuelve success:false cuando hay TimeoutException',
      () async {
        when(
          () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenThrow(TimeoutException('timeout'));

        final result = await service.unregisterAttendance(42);

        expect(result['success'], isFalse);
        expect(result['message'], contains('tardó demasiado'));
      },
    );

    // Boundary Value: error genérico inesperado → capturado
    test(
      'TC-ES-19: captura errores inesperados y devuelve success:false',
      () async {
        when(
          () => mockApi.delete(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenThrow(Exception('Unexpected error'));

        final result = await service.unregisterAttendance(1);

        expect(result['success'], isFalse);
        expect(result['message'], isA<String>());
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // registerAttendance
  // ─────────────────────────────────────────────────────────────────
  group('EventService.registerAttendance', () {
    test('returns success: true when server returns 201', () async {
      when(
        () => mockApi.post(
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenAnswer((_) async => http.Response('{}', 201));

      final result = await service.registerAttendance(42);
      expect(result['success'], isTrue);
    });

    test(
      'returns success: false and already_registered: true on 409',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response('{}', 409));

        final result = await service.registerAttendance(42);
        expect(result['success'], isFalse);
        expect(result['already_registered'], isTrue);
        expect(result['message'], equals('Ya asistirás a este evento'));
      },
    );

    test(
      'returns success: false and already_registered: true on 400 with unique error',
      () async {
        final body = jsonEncode({
          'non_field_errors': [
            'Los campos user, evento deben formar un conjunto único.',
          ],
        });
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(body, 400));

        final result = await service.registerAttendance(42);
        expect(result['success'], isFalse);
        expect(result['already_registered'], isTrue);
        expect(result['message'], equals('Ya asistirás a este evento'));
      },
    );
  });

  // ─────────────────────────────────────────────────────────────────
  // isAttending
  // ─────────────────────────────────────────────────────────────────
  group('EventService.isAttending', () {
    test('returns true when server returns 200', () async {
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response('{}', 200));

      final result = await service.isAttending(42);
      expect(result, isTrue);
    });

    test('returns false when server returns 404', () async {
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response('{}', 404));

      final result = await service.isAttending(42);
      expect(result, isFalse);
    });
  });
}
