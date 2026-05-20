import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:aplec/providers/notification_provider.dart';
import 'package:aplec/services/notification_service.dart';

class MockNotificationService extends Mock implements NotificationService {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockNotificationService mockNotifService;
  late NotificationProvider provider;

  setUp(() {
    mockNotifService = MockNotificationService();
    provider = NotificationProvider(service: mockNotifService);
  });

  tearDown(() {
    provider.dispose();
  });

  group('NotificationProvider.fetchNotifications', () {
    test(
      'TC-NP-01: fetchNotifications popula la lista y llama notifyListeners',
      () async {
        final rawNotifications = [
          {
            'id': 1,
            'type': 'solicitud_aceptada',
            'message': 'Aceptado.',
            'is_read': false,
            'created_at': '2026-05-18T00:00:00Z',
          },
          {
            'id': 2,
            'type': 'solicitud_rechazada',
            'message': 'Rechazado.',
            'is_read': true,
            'created_at': '2026-05-17T00:00:00Z',
          },
        ];

        when(
          () => mockNotifService.getNotifications(),
        ).thenAnswer((_) async => rawNotifications);

        int notifyCount = 0;
        provider.addListener(() => notifyCount++);

        await provider.fetchNotifications();

        expect(provider.notifications.length, 2);
        expect(provider.notifications.first.id, 1);
        expect(notifyCount, greaterThan(0));
      },
    );
  });

  group('NotificationProvider.markAsRead', () {
    test(
      'TC-NP-02: markAsRead actualiza isRead=true localmente para el item correcto',
      () async {
        when(() => mockNotifService.getNotifications()).thenAnswer(
          (_) async => [
            {
              'id': 5,
              'type': 'solicitud_aceptada',
              'message': 'Msg',
              'is_read': false,
              'created_at': '2026-05-18T00:00:00Z',
            },
          ],
        );
        await provider.fetchNotifications();

        when(() => mockNotifService.markAsRead(5)).thenAnswer((_) async {});

        await provider.markAsRead(5);

        final item = provider.notifications.firstWhere((n) => n.id == 5);
        expect(item.isRead, true);
      },
    );
  });

  group('NotificationProvider — unreadCount', () {
    test('TC-NP-03: unreadCount refleja correctamente los no leídos', () async {
      when(() => mockNotifService.getNotifications()).thenAnswer(
        (_) async => [
          {
            'id': 1,
            'type': 'solicitud_aceptada',
            'message': 'A',
            'is_read': false,
            'created_at': null,
          },
          {
            'id': 2,
            'type': 'solicitud_rechazada',
            'message': 'B',
            'is_read': true,
            'created_at': null,
          },
        ],
      );

      await provider.fetchNotifications();

      expect(provider.unreadCount, 1);
      expect(provider.hasNew, true);
    });
  });
}
