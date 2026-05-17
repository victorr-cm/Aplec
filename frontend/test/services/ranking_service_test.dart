import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:aplec/services/ranking_service.dart';
import 'package:aplec/services/api_service.dart';

class MockApiService extends Mock implements ApiService {}

/// Helper: build an [http.Response] with properly UTF-8 encoded body bytes.
http.Response _utf8Response(dynamic body, int statusCode) {
  final encoded = utf8.encode(jsonEncode(body));
  return http.Response.bytes(Uint8List.fromList(encoded), statusCode);
}

// ── Shared fixtures ────────────────────────────────────────────────────────

final _rankingEntry = {
  'posicion': 1,
  'user_id': 10,
  'username': 'topUser',
  'avatar': null,
  'puntuacion': 12,
  'es_usuario_actual': false,
};

final _userRankingEntry = {
  'posicion': 5,
  'user_id': 99,
  'username': 'me',
  'avatar': 'https://example.com/me.jpg',
  'puntuacion': 3,
  'es_usuario_actual': true,
};

Map<String, dynamic> _rankingPageJson({String? next}) => {
  'count': 50,
  'next': next,
  'previous': null,
  'ranking': [_rankingEntry],
  'user_ranking': _userRankingEntry,
};

final _optionsJson = {
  'comarcas': ['Barcelonès', 'Baix Llobregat'],
  'categorias': [
    {'id': 1, 'nombre': 'Música'},
    {'id': 2, 'nombre': 'Cultura'},
  ],
};

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockApiService mockApi;
  late RankingService service;

  setUp(() {
    mockApi = MockApiService();
    service = RankingService(apiService: mockApi);
  });

  // ────────────────────────────────────────────────────────────
  // fetchGlobal
  // ────────────────────────────────────────────────────────────
  group('RankingService.fetchGlobal', () {
    test(
      'TC-RS-01: success returns RankingPage with entries and userRanking',
      () async {
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer(
          (_) async => _utf8Response(
            _rankingPageJson(
              next: 'http://test.com/api/rankings/global/?page=2',
            ),
            200,
          ),
        );

        final result = await service.fetchGlobal(page: 1);

        expect(result, isNotNull);
        expect(result!.entries.length, 1);
        expect(result.entries.first.username, 'topUser');
        expect(result.userRanking, isNotNull);
        expect(result.userRanking!.username, 'me');
        expect(result.hasMore, isTrue);
        expect(result.totalCount, 50);
        expect(result.currentPage, 1);
      },
    );

    test('TC-RS-02: HTTP 500 returns null', () async {
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

      final result = await service.fetchGlobal(page: 1);

      expect(result, isNull);
    });
  });

  // ────────────────────────────────────────────────────────────
  // fetchByComarca
  // ────────────────────────────────────────────────────────────
  group('RankingService.fetchByComarca', () {
    test(
      'TC-RS-03: success returns RankingPage for the given comarca',
      () async {
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => _utf8Response(_rankingPageJson(), 200));

        final result = await service.fetchByComarca(
          comarca: 'Barcelonès',
          page: 1,
        );

        expect(result, isNotNull);
        expect(result!.entries.isNotEmpty, isTrue);
      },
    );
  });

  // ────────────────────────────────────────────────────────────
  // fetchByCategoria
  // ────────────────────────────────────────────────────────────
  group('RankingService.fetchByCategoria', () {
    test(
      'TC-RS-04: success returns RankingPage for the given categoriaId',
      () async {
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => _utf8Response(_rankingPageJson(), 200));

        final result = await service.fetchByCategoria(categoriaId: 1, page: 1);

        expect(result, isNotNull);
        expect(result!.entries.isNotEmpty, isTrue);
      },
    );
  });

  // ────────────────────────────────────────────────────────────
  // fetchOptions
  // ────────────────────────────────────────────────────────────
  group('RankingService.fetchOptions', () {
    test(
      'TC-RS-05: success returns RankingOptions with comarcas and categories',
      () async {
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer((_) async => _utf8Response(_optionsJson, 200));

        final result = await service.fetchOptions();

        expect(result, isNotNull);
        expect(result!.comarcas.length, 2);
        expect(result.comarcas.contains('Barcelonès'), isTrue);
        expect(result.categories.length, 2);
        expect(result.categories.first['nombre'], 'Música');
      },
    );

    test('TC-RS-06: HTTP error returns null', () async {
      when(
        () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response('Not Found', 404));

      final result = await service.fetchOptions();

      expect(result, isNull);
    });
  });
}
