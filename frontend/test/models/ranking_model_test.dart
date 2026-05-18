import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/album/ranking_model.dart';
import 'package:aplec/album/badge_model.dart';

void main() {
  // ────────────────────────────────────────────────────────────
  // RankingEntry
  // ────────────────────────────────────────────────────────────
  group('RankingEntry.fromJson', () {
    test('TC-RM-01: parses all fields correctly', () {
      final json = {
        'posicion': 3,
        'user_id': 42,
        'username': 'alice',
        'avatar': 'https://example.com/avatar.jpg',
        'puntuacion': 7,
        'es_usuario_actual': false,
      };

      final entry = RankingEntry.fromJson(json);

      expect(entry.rank, 3);
      expect(entry.userId, 42);
      expect(entry.username, 'alice');
      expect(entry.avatarUrl, 'https://example.com/avatar.jpg');
      expect(entry.score, 7);
      expect(entry.isCurrentUser, isFalse);
    });

    test('TC-RM-02: handles null avatarUrl gracefully', () {
      final json = {
        'posicion': 1,
        'user_id': 1,
        'username': 'bob',
        'avatar': null,
        'puntuacion': 15,
        'es_usuario_actual': true,
      };

      final entry = RankingEntry.fromJson(json);

      expect(entry.avatarUrl, isNull);
      expect(entry.isCurrentUser, isTrue);
    });
  });

  // ────────────────────────────────────────────────────────────
  // RankingPage
  // ────────────────────────────────────────────────────────────
  group('RankingPage.fromJson', () {
    test('TC-RM-03: hasMore is true when next is non-null', () {
      final json = {
        'count': 50,
        'next': 'http://api.test/rankings/global/?page=2',
        'previous': null,
        'ranking': [
          {
            'posicion': 1,
            'user_id': 10,
            'username': 'topUser',
            'avatar': null,
            'puntuacion': 20,
            'es_usuario_actual': false,
          },
        ],
        'user_ranking': {
          'posicion': 5,
          'user_id': 99,
          'username': 'me',
          'avatar': null,
          'puntuacion': 3,
          'es_usuario_actual': true,
        },
      };

      final page = RankingPage.fromJson(json, page: 1);

      expect(page.hasMore, isTrue);
      expect(page.totalCount, 50);
      expect(page.entries.length, 1);
      expect(page.entries.first.username, 'topUser');
      expect(page.userRanking, isNotNull);
      expect(page.userRanking!.username, 'me');
      expect(page.currentPage, 1);
    });

    test('TC-RM-04: hasMore is false when next is null', () {
      final json = {
        'count': 5,
        'next': null,
        'previous': 'http://api.test/rankings/global/?page=1',
        'ranking': [],
        'user_ranking': {
          'posicion': 1,
          'user_id': 1,
          'username': 'only',
          'avatar': null,
          'puntuacion': 10,
          'es_usuario_actual': true,
        },
      };

      final page = RankingPage.fromJson(json, page: 2);

      expect(page.hasMore, isFalse);
      expect(page.currentPage, 2);
    });
  });

  // ────────────────────────────────────────────────────────────
  // RankingOptions
  // ────────────────────────────────────────────────────────────
  group('RankingOptions.fromJson', () {
    test('TC-RM-05: parses comarcas and categories correctly', () {
      final json = {
        'comarcas': ['Barcelonès', 'Baix Llobregat', 'Vallès Occidental'],
        'categorias': [
          {'id': 1, 'nombre': 'Música'},
          {'id': 2, 'nombre': 'Cultura'},
        ],
      };

      final options = RankingOptions.fromJson(json);

      expect(options.comarcas.length, 3);
      expect(options.comarcas.first, 'Barcelonès');
      expect(options.categories.length, 2);
      expect(options.categories.first['id'], 1);
      expect(options.categories.first['nombre'], 'Música');
    });
  });

  // ────────────────────────────────────────────────────────────
  // BadgeItem.isSpecial (SCEN-3.G)
  // ────────────────────────────────────────────────────────────
  group('BadgeItem.fromJson — isSpecial', () {
    test('TC-RM-06: isSpecial is true when is_special: true in JSON', () {
      final json = {
        'id': 1,
        'name': 'Special Badge',
        'description': 'A special one',
        'category': 'musica',
        'level': 'oro',
        'icon_url': null,
        'icon_locked_url': null,
        'earned': true,
        'earned_at': null,
        'is_special': true,
        'progress': {'current': 10, 'required': 10},
      };

      final badge = BadgeItem.fromJson(json);

      expect(badge.isSpecial, isTrue);
    });

    test('TC-RM-07: isSpecial defaults to false when is_special is absent', () {
      final json = {
        'id': 2,
        'name': 'Normal Badge',
        'description': 'A regular badge',
        'category': 'cultura',
        'level': 'bronce',
        'icon_url': null,
        'icon_locked_url': null,
        'earned': false,
        'earned_at': null,
        'progress': {'current': 0, 'required': 1},
      };

      final badge = BadgeItem.fromJson(json);

      expect(badge.isSpecial, isFalse);
    });
  });
}
