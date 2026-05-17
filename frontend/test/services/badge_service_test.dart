import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:aplec/services/badge_service.dart';
import 'package:aplec/services/api_service.dart';

/// Helper: build a mock [http.Response] whose bodyBytes are properly UTF-8 encoded.
/// The BadgeService uses `utf8.decode(response.bodyBytes)` so the bytes must be valid.
http.Response _utf8Response(dynamic body, int statusCode) {
  final encoded = utf8.encode(jsonEncode(body));
  return http.Response.bytes(Uint8List.fromList(encoded), statusCode);
}

class MockApiService extends Mock implements ApiService {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockApiService mockApi;
  late BadgeService service;

  setUp(() {
    mockApi = MockApiService();
    service = BadgeService(apiService: mockApi);
  });

  // ────────────────────────────────────────────────────────────
  // fetchBadges — flat list response
  // ────────────────────────────────────────────────────────────
  group('BadgeService.fetchBadges — flat response', () {
    test(
      'TC-BS-01: flat response with is_special:true maps to isSpecial=true',
      () async {
        final flatList = [
          {
            'id': 1,
            'name': 'Special Badge',
            'description': 'desc',
            'category': 'musica',
            'level': 'oro',
            'icon_url': null,
            'icon_locked_url': null,
            'is_special': true,
            'earned': true,
            'earned_at': null,
            'required_events': 5,
            'current_events': 5,
          },
        ];

        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => _utf8Response(flatList, 200));

        final result = await service.fetchBadges();

        expect(result, isNotNull);
        expect(result!.categories.isNotEmpty, isTrue);
        final badge = result.categories.first.badges.first;
        expect(badge.isSpecial, isTrue);
      },
    );
  });

  // ────────────────────────────────────────────────────────────
  // fetchBadges — grouped response
  // ────────────────────────────────────────────────────────────
  group('BadgeService.fetchBadges — grouped response', () {
    test(
      'TC-BS-02: grouped response with is_special:true maps to isSpecial=true',
      () async {
        final grouped = {
          'categories': [
            {
              'category': 'musica',
              'display_name': 'Música',
              'badges': [
                {
                  'id': 1,
                  'name': 'Special Badge',
                  'description': 'desc',
                  'category': 'musica',
                  'level': 'oro',
                  'icon_url': null,
                  'icon_locked_url': null,
                  'is_special': true,
                  'earned': true,
                  'earned_at': null,
                  'progress': {'current': 5, 'required': 5},
                },
              ],
              'summary': {'total': 1, 'earned': 1},
            },
          ],
          'global_summary': {'total_badges': 1, 'earned_badges': 1},
        };

        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => _utf8Response(grouped, 200));

        final result = await service.fetchBadges();

        expect(result, isNotNull);
        final badge = result!.categories.first.badges.first;
        expect(badge.isSpecial, isTrue);
      },
    );
  });

  // ────────────────────────────────────────────────────────────
  // fetchBadges — HTTP error
  // ────────────────────────────────────────────────────────────
  group('BadgeService.fetchBadges — HTTP errors', () {
    test('TC-BS-03: HTTP 500 returns null', () async {
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

      final result = await service.fetchBadges();

      expect(result, isNull);
    });
  });

  // ────────────────────────────────────────────────────────────
  // fetchComarcas
  // ────────────────────────────────────────────────────────────
  group('BadgeService.fetchComarcas', () {
    test('TC-BS-04: success response returns list of comarcas', () async {
      final body = {
        'comarcas': [
          {
            'nombre': 'Barcelonès',
            'desbloqueada': true,
            'fecha_descubrimiento': null,
          },
          {
            'nombre': 'Baix Llobregat',
            'desbloqueada': false,
            'fecha_descubrimiento': null,
          },
        ],
      };

      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => _utf8Response(body, 200));

      final result = await service.fetchComarcas();

      expect(result, isNotEmpty);
      expect(result.length, 2);
    });

    test('TC-BS-05: HTTP 4xx returns empty list', () async {
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response('Unauthorized', 401));

      final result = await service.fetchComarcas();

      expect(result, isEmpty);
    });
  });
}
