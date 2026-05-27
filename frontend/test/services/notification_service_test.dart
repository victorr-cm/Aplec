import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/notification_service.dart';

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
      'TC-NS-01: devuelve lista de mapas cuando el servidor responde 200',
      () async {
        final body = jsonEncode([
          {
            'id': 1,
            'type': 'solicitud_aceptada',
            'message': 'Aceptado en Festa.',
            'is_read': false,
            'created_at': '2026-05-18T10:00:00Z',
          },
          {
            'id': 2,
            'type': 'solicitud_rechazada',
            'message': 'Rechazado de Concert.',
            'is_read': true,
            'created_at': '2026-05-17T09:00:00Z',
          },
        ]);

        when(
          () => mockApi.get(any()),
        ).thenAnswer((_) async => http.Response(body, 200));

        final result = await service.getNotifications();

        expect(result, isA<List<Map<String, dynamic>>>());
        expect(result.length, 2);
        expect(result.first['id'], 1);
        expect(result.first['is_read'], false);
        expect(result.last['id'], 2);
        expect(result.last['is_read'], true);
      },
    );

    test(
      'TC-NS-02: devuelve lista vacía cuando el servidor responde non-200',
      () async {
        when(
          () => mockApi.get(any()),
        ).thenAnswer((_) async => http.Response('Forbidden', 403));

        final result = await service.getNotifications();
        expect(result, isEmpty);
      },
    );
  });

  group('NotificationService.markAsRead', () {
    test(
      'TC-NS-03: completa sin error cuando el servidor responde 200',
      () async {
        when(
          () => mockApi.patch(any(), any()),
        ).thenAnswer((_) async => http.Response('', 200));

        await expectLater(service.markAsRead(1), completes);
      },
    );
  });

  group('NotificationService.markAllAsRead', () {
    test('returns true on 200', () async {
      when(
        () => mockApi.post('/notifications/mark-all-as-read/', {}),
      ).thenAnswer((_) async => http.Response('', 200));

      expect(await service.markAllAsRead(), isTrue);
    });

    test('returns false on failure', () async {
      when(
        () => mockApi.post(any(), any()),
      ).thenAnswer((_) async => http.Response('', 500));

      expect(await service.markAllAsRead(), isFalse);
    });
  });

  group('NotificationService settings', () {
    test('getSettings returns map on 200', () async {
      when(() => mockApi.get('/notifications/settings/')).thenAnswer(
        (_) async => http.Response(jsonEncode({'push_enabled': true}), 200),
      );

      final settings = await service.getSettings();
      expect(settings?['push_enabled'], true);
    });

    test('getSettings returns null on failure', () async {
      when(
        () => mockApi.get('/notifications/settings/'),
      ).thenAnswer((_) async => http.Response('', 500));

      expect(await service.getSettings(), isNull);
    });

    test('updateSettings returns true on 200', () async {
      when(
        () =>
            mockApi.patch('/notifications/settings/', {'push_enabled': false}),
      ).thenAnswer((_) async => http.Response('', 200));

      expect(await service.updateSettings({'push_enabled': false}), isTrue);
    });
  });

  group('NotificationService error handling', () {
    test('getNotifications returns empty list on exception', () async {
      when(() => mockApi.get(any())).thenThrow(Exception('network'));
      expect(await service.getNotifications(), isEmpty);
    });
  });
}
