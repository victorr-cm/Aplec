import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/models/owned_event_model.dart';

void main() {
  // ─────────────────────────────────────────────────────────────────
  // Constructor
  // ─────────────────────────────────────────────────────────────────
  group('OwnedEventModel constructor', () {
    // Equivalence Class válida: todos los campos obligatorios + fechas
    test('TC-OEM-01: crea modelo con todos los campos correctamente', () {
      final fechaInicio = DateTime(2026, 6, 15, 10, 0);
      final fechaFin = DateTime(2026, 6, 15, 18, 0);

      final model = OwnedEventModel(
        eventoUsuarioId: 1,
        eventoId: 42,
        title: 'Fira de Tardor',
        description: 'Fira medieval al centre de la ciutat',
        fechaInicio: fechaInicio,
        fechaFin: fechaFin,
        maxParticipantes: 100,
        visibilidad: 'privat',
      );

      expect(model.eventoUsuarioId, equals(1));
      expect(model.eventoId, equals(42));
      expect(model.title, equals('Fira de Tardor'));
      expect(model.description, equals('Fira medieval al centre de la ciutat'));
      expect(model.fechaInicio, equals(fechaInicio));
      expect(model.fechaFin, equals(fechaFin));
      expect(model.maxParticipantes, equals(100));
      expect(model.visibilidad, equals('privat'));
    });

    // Equivalence Class inválida (fechas nulas): fechaInicio y fechaFin pueden ser null
    test('TC-OEM-02: admite fechaInicio y fechaFin nulas', () {
      final model = OwnedEventModel(
        eventoUsuarioId: 2,
        eventoId: 10,
        title: 'Sin fecha',
        description: '',
        fechaInicio: null,
        fechaFin: null,
        maxParticipantes: 1,
        visibilidad: 'publico',
      );

      expect(model.fechaInicio, isNull);
      expect(model.fechaFin, isNull);
    });

    // Boundary Value: maxParticipantes = 1 (mínimo)
    test('TC-OEM-03: admite maxParticipantes con valor 1', () {
      final model = OwnedEventModel(
        eventoUsuarioId: 3,
        eventoId: 20,
        title: 'Evento individual',
        description: '',
        fechaInicio: DateTime.now(),
        fechaFin: null,
        maxParticipantes: 1,
        visibilidad: 'privat',
      );

      expect(model.maxParticipantes, equals(1));
    });

    // Boundary Value: description vacía (string vacío)
    test('TC-OEM-04: admite description con string vacío', () {
      final model = OwnedEventModel(
        eventoUsuarioId: 4,
        eventoId: 30,
        title: 'Test',
        description: '',
        fechaInicio: null,
        fechaFin: null,
        maxParticipantes: 10,
        visibilidad: 'publico',
      );

      expect(model.description, equals(''));
    });

    // Equivalence Class: visibilidad puede tener cualquier string
    test('TC-OEM-05: acepta distintos valores de visibilidad', () {
      for (final vis in ['privat', 'publico', 'amics']) {
        final model = OwnedEventModel(
          eventoUsuarioId: 5,
          eventoId: 50,
          title: 'Vis test',
          description: '',
          fechaInicio: null,
          fechaFin: null,
          maxParticipantes: 5,
          visibilidad: vis,
        );
        expect(model.visibilidad, equals(vis));
      }
    });
  });
}
