import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:aplec/models/notification_model.dart';
import 'package:aplec/providers/notification_provider.dart';
import 'package:aplec/services/notification_service.dart';
import 'package:aplec/services/private_event_service.dart';

class MockNotificationService extends Mock implements NotificationService {}

class MockPrivateEventService extends Mock implements PrivateEventService {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockNotificationService mockNotifService;
  late MockPrivateEventService mockPrivateService;
  late NotificationProvider provider;

  setUp(() {
    mockNotifService = MockNotificationService();
    mockPrivateService = MockPrivateEventService();
    provider = NotificationProvider(
      service: mockPrivateService,
      notificationService: mockNotifService,
    );
  });

  tearDown(() {
    provider.dispose();
  });

  group('NotificationProvider.fetchNotifications', () {
    test(
      'TC-NP-01: fetchNotifications popula la lista y llama notifyListeners',
      () async {
        final notifications = [
          NotificationModel(
            id: 1,
            tipo: 'solicitud_aceptada',
            mensaje: 'Aceptado.',
            leida: false,
            createdAt: DateTime(2026, 5, 18),
          ),
          NotificationModel(
            id: 2,
            tipo: 'solicitud_rechazada',
            mensaje: 'Rechazado.',
            leida: true,
            createdAt: DateTime(2026, 5, 17),
          ),
        ];

        when(
          () => mockNotifService.getNotifications(),
        ).thenAnswer((_) async => notifications);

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
      'TC-NP-02: markAsRead actualiza leida=true localmente para el item correcto',
      () async {
        // Seed the list
        when(
          () => mockNotifService.getNotifications(),
        ).thenAnswer(
          (_) async => [
            NotificationModel(
              id: 5,
              tipo: 'solicitud_aceptada',
              mensaje: 'Msg',
              leida: false,
              createdAt: DateTime(2026, 5, 18),
            ),
          ],
        );
        await provider.fetchNotifications();

        when(
          () => mockNotifService.markAsRead(5),
        ).thenAnswer((_) async {});

        await provider.markAsRead(5);

        final item = provider.notifications.firstWhere((n) => n.id == 5);
        expect(item.leida, true);
      },
    );
  });

  group('NotificationProvider — pendingRequests polling no roto', () {
    test(
      'TC-NP-03: fetchNotifications no afecta pendingRequests',
      () async {
        when(
          () => mockNotifService.getNotifications(),
        ).thenAnswer((_) async => []);

        await provider.fetchNotifications();

        // pendingRequests should still be accessible and start empty
        expect(provider.pendingRequests, isEmpty);
      },
    );
  });
}
