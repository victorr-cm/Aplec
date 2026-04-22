import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/models/user_model.dart';

void main() {
  // ─────────────────────────────────────────────────────────────────
  // fromJson
  // ─────────────────────────────────────────────────────────────────
  group('UserModel.fromJson', () {
    // Equivalence Class válida: JSON completo con todos los campos
    test('TC-UM-01: crea UserModel correctamente con todos los campos', () {
      final json = {
        'id': 1,
        'email': 'test@aplec.cat',
        'username': 'usuario1',
        'avatar': 'https://cdn.aplec.cat/avatars/1.png',
      };

      final user = UserModel.fromJson(json);

      expect(user.id, equals(1));
      expect(user.email, equals('test@aplec.cat'));
      expect(user.username, equals('usuario1'));
      expect(user.avatar, equals('https://cdn.aplec.cat/avatars/1.png'));
    });

    // Equivalence Class inválida: campos opcionales nulos
    test('TC-UM-02: admite username y avatar nulos', () {
      final json = {
        'id': 2,
        'email': 'sin-avatar@aplec.cat',
        'username': null,
        'avatar': null,
      };

      final user = UserModel.fromJson(json);

      expect(user.id, equals(2));
      expect(user.username, isNull);
      expect(user.avatar, isNull);
    });

    // Boundary Value: id con valor mínimo (0)
    test('TC-UM-03: admite id con valor 0', () {
      final json = {
        'id': 0,
        'email': 'edge@aplec.cat',
        'username': null,
        'avatar': null,
      };

      final user = UserModel.fromJson(json);

      expect(user.id, equals(0));
    });

    // Boundary Value: email con string vacío
    test('TC-UM-04: admite email con string vacío', () {
      final json = {'id': 3, 'email': '', 'username': null, 'avatar': null};

      final user = UserModel.fromJson(json);

      expect(user.email, equals(''));
    });
  });

  // ─────────────────────────────────────────────────────────────────
  // toJson
  // ─────────────────────────────────────────────────────────────────
  group('UserModel.toJson', () {
    // Equivalence Class válida: roundtrip fromJson → toJson mantiene los datos
    test('TC-UM-05: toJson devuelve mapa con todos los campos correctos', () {
      final user = UserModel(
        id: 5,
        email: 'roundtrip@aplec.cat',
        username: 'roundtrip_user',
        avatar: 'https://cdn.aplec.cat/avatars/5.png',
      );

      final json = user.toJson();

      expect(json['id'], equals(5));
      expect(json['email'], equals('roundtrip@aplec.cat'));
      expect(json['username'], equals('roundtrip_user'));
      expect(json['avatar'], equals('https://cdn.aplec.cat/avatars/5.png'));
    });

    // Equivalence Class: campos opcionales nulos se incluyen como null en el mapa
    test(
      'TC-UM-06: toJson incluye username y avatar como null cuando son nulos',
      () {
        final user = UserModel(id: 6, email: 'nulo@aplec.cat');

        final json = user.toJson();

        expect(json.containsKey('username'), isTrue);
        expect(json['username'], isNull);
        expect(json.containsKey('avatar'), isTrue);
        expect(json['avatar'], isNull);
      },
    );

    // Boundary Value: roundtrip completo fromJson → toJson → fromJson
    test(
      'TC-UM-07: roundtrip fromJson → toJson preserva todos los valores',
      () {
        final original = {
          'id': 99,
          'email': 'rt@aplec.cat',
          'username': 'rtuser',
          'avatar': 'avatar.png',
        };

        final user = UserModel.fromJson(original);
        final rebuilt = UserModel.fromJson(user.toJson());

        expect(rebuilt.id, equals(user.id));
        expect(rebuilt.email, equals(user.email));
        expect(rebuilt.username, equals(user.username));
        expect(rebuilt.avatar, equals(user.avatar));
      },
    );
  });
}
