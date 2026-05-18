import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/models/notification_model.dart';

void main() {
  group('NotificationModel.fromJson', () {
    test(
      'TC-NM-01: mapea todos los campos correctamente',
      () {
        final json = {
          'id': 42,
          'tipo': 'solicitud_aceptada',
          'mensaje': 'Has sido aceptado en Festa Major.',
          'leida': true,
          'created_at': '2026-05-18T10:30:00Z',
        };

        final model = NotificationModel.fromJson(json);

        expect(model.id, 42);
        expect(model.tipo, 'solicitud_aceptada');
        expect(model.mensaje, 'Has sido aceptado en Festa Major.');
        expect(model.leida, true);
        expect(model.createdAt, DateTime.parse('2026-05-18T10:30:00Z'));
      },
    );

    test(
      'TC-NM-02: leida defaults to false cuando el campo no está presente',
      () {
        final json = {
          'id': 7,
          'tipo': 'solicitud_rechazada',
          'mensaje': 'Tu solicitud no fue aceptada.',
          'created_at': '2026-05-01T08:00:00Z',
        };

        final model = NotificationModel.fromJson(json);

        expect(model.leida, false);
      },
    );

    test(
      'TC-NM-03: leida es false cuando el valor es false en el JSON',
      () {
        final json = {
          'id': 3,
          'tipo': 'solicitud_aceptada',
          'mensaje': 'Hola',
          'leida': false,
          'created_at': '2026-05-01T00:00:00Z',
        };

        final model = NotificationModel.fromJson(json);

        expect(model.leida, false);
      },
    );
  });
}
