import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/notification_service.dart';
import 'package:aplec/models/notification_model.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockApiService mockApi;
  late NotificationService service;

  setUp(() {
    mockApi = MockApiService();
    service = NotificationService(apiService: mockApi);
  });

  group('NotificationService.getNotifications', () {
    test(
      'TC-NS-01: devuelve lista de NotificationModel cuando el servidor responde 200',
      () async {
        final body = jsonEncode([
          {
            'id': 1,
            'tipo': 'solicitud_aceptada',
            'mensaje': 'Aceptado en Festa.',
            'leida': false,
            'created_at': '2026-05-18T10:00:00Z',
          },
          {
            'id': 2,
            'tipo': 'solicitud_rechazada',
            'mensaje': 'Rechazado de Concert.',
            'leida': true,
            'created_at': '2026-05-17T09:00:00Z',
          },
        ]);

        when(
          () => mockApi.get(
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(body, 200));

        final result = await service.getNotifications();

        expect(result, isA<List<NotificationModel>>());
        expect(result.length, 2);
        expect(result.first.id, 1);
        expect(result.first.leida, false);
        expect(result.last.id, 2);
        expect(result.last.leida, true);
      },
    );

    test(
      'TC-NS-02: lanza Exception cuando el servidor responde non-200',
      () async {
        when(
          () => mockApi.get(
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response('Forbidden', 403));

        expect(() => service.getNotifications(), throwsA(isA<Exception>()));
      },
    );
  });

  group('NotificationService.markAsRead', () {
    test(
      'TC-NS-03: completa sin error cuando el servidor responde 200/204',
      () async {
        when(
          () => mockApi.patch(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response('', 200));

        await expectLater(service.markAsRead(1), completes);
      },
    );

    test(
      'TC-NS-04: lanza Exception cuando el servidor responde non-200',
      () async {
        when(
          () => mockApi.patch(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response('Not Found', 404));

        expect(() => service.markAsRead(99), throwsA(isA<Exception>()));
      },
    );
  });
}
