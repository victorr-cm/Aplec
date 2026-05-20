import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/models/notification_model.dart';

void main() {
  group('NotificationModel.fromJson', () {
    test('TC-NM-01: mapea todos los campos correctamente', () {
      final json = {
        'id': 42,
        'type': 'solicitud_aceptada',
        'message': 'Has sido aceptado en Festa Major.',
        'is_read': true,
        'created_at': '2026-05-18T10:30:00Z',
      };

      final model = NotificationModel.fromJson(json);

      expect(model.id, 42);
      expect(model.type, 'solicitud_aceptada');
      expect(model.message, 'Has sido aceptado en Festa Major.');
      expect(model.isRead, true);
      expect(model.createdAt, DateTime.parse('2026-05-18T10:30:00Z'));
    });

    test(
      'TC-NM-02: isRead defaults to false cuando el campo no está presente',
      () {
        final json = {
          'id': 7,
          'type': 'solicitud_rechazada',
          'message': 'Tu solicitud no fue aceptada.',
          'created_at': '2026-05-01T08:00:00Z',
        };

        final model = NotificationModel.fromJson(json);

        expect(model.isRead, false);
      },
    );

    test('TC-NM-03: isRead es false cuando el valor es false en el JSON', () {
      final json = {
        'id': 3,
        'type': 'solicitud_aceptada',
        'message': 'Hola',
        'is_read': false,
        'created_at': '2026-05-01T00:00:00Z',
      };

      final model = NotificationModel.fromJson(json);

      expect(model.isRead, false);
    });

    test('TC-NM-04: createdAt es null cuando el campo no está presente', () {
      final json = {
        'id': 10,
        'type': 'unknown',
        'message': 'Test',
        'is_read': false,
      };

      final model = NotificationModel.fromJson(json);

      expect(model.createdAt, isNull);
    });
  });
}
