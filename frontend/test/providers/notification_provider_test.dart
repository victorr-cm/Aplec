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

  group('NotificationProvider lifecycle', () {
    test('start polls notifications and loadSettings', () async {
      when(
        () => mockNotifService.getNotifications(),
      ).thenAnswer((_) async => []);
      when(
        () => mockNotifService.getSettings(),
      ).thenAnswer((_) async => {'chat': false});

      provider.start();
      await Future<void>.delayed(Duration.zero);

      verify(() => mockNotifService.getNotifications()).called(1);
      expect(provider.settings['chat'], false);
      provider.stop();
    });

    test('stop clears notifications', () async {
      when(() => mockNotifService.getNotifications()).thenAnswer(
        (_) async => [
          {
            'id': 1,
            'type': 'chat',
            'message': 'Hi',
            'is_read': false,
            'created_at': null,
          },
        ],
      );
      await provider.fetchNotifications();
      provider.stop();
      expect(provider.notifications, isEmpty);
    });
  });

  group('NotificationProvider.markAllSeen', () {
    test('marks all notifications read on success', () async {
      when(() => mockNotifService.getNotifications()).thenAnswer(
        (_) async => [
          {
            'id': 1,
            'type': 'chat',
            'message': 'A',
            'is_read': false,
            'created_at': null,
          },
        ],
      );
      when(
        () => mockNotifService.markAllAsRead(),
      ).thenAnswer((_) async => true);

      await provider.fetchNotifications();
      await provider.markAllSeen();

      expect(provider.unreadCount, 0);
    });
  });

  group('NotificationProvider.updateSetting', () {
    test('rolls back on failure', () async {
      when(
        () => mockNotifService.updateSettings(any()),
      ).thenAnswer((_) async => false);

      final initial = provider.settings['chat'];
      final result = await provider.updateSetting('chat', false);

      expect(result, false);
      expect(provider.settings['chat'], initial);
    });

    test('persists on success', () async {
      when(
        () => mockNotifService.updateSettings(any()),
      ).thenAnswer((_) async => true);

      final result = await provider.updateSetting('chat', false);

      expect(result, true);
      expect(provider.settings['chat'], false);
    });
  });
}
