import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/providers/ranking_provider.dart';
import 'package:aplec/services/ranking_service.dart';
import 'package:aplec/album/ranking_model.dart';

class MockRankingService extends Mock implements RankingService {}

// ── Shared fixtures ────────────────────────────────────────────────────────

RankingEntry _makeEntry({
  int rank = 1,
  int userId = 10,
  bool isCurrent = false,
}) => RankingEntry(
  userId: userId,
  username: 'user$userId',
  score: 10 - rank,
  rank: rank,
  isCurrentUser: isCurrent,
);

RankingPage _makePage({
  int page = 1,
  bool hasMore = false,
  int totalCount = 3,
  bool withUserRanking = true,
}) => RankingPage(
  entries: [_makeEntry(rank: 1), _makeEntry(rank: 2), _makeEntry(rank: 3)],
  userRanking: withUserRanking
      ? _makeEntry(rank: 5, userId: 99, isCurrent: true)
      : null,
  totalCount: totalCount,
  hasMore: hasMore,
  currentPage: page,
);

RankingOptions _makeOptions() => const RankingOptions(
  comarcas: ['Barcelonès', 'Baix Llobregat'],
  categories: [
    {'id': 1, 'nombre': 'Música'},
    {'id': 2, 'nombre': 'Cultura'},
  ],
);

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockRankingService mockService;
  late RankingProvider provider;

  setUp(() {
    mockService = MockRankingService();
    provider = RankingProvider(rankingService: mockService);
  });

  // ── loadGlobal — success ──────────────────────────────────────────────

  group('RankingProvider.loadGlobal — success', () {
    test(
      'RP-01: loadGlobal success → globalState.entries populated, userRanking not null',
      () async {
        when(
          () => mockService.fetchGlobal(page: any(named: 'page')),
        ).thenAnswer((_) async => _makePage());

        await provider.loadGlobal();

        expect(provider.globalState.entries, isNotEmpty);
        expect(provider.globalState.userRanking, isNotNull);
        expect(provider.globalState.isLoading, isFalse);
        expect(provider.globalState.error, isNull);
      },
    );

    test('RP-02: hasGlobalData is false when empty, true after load', () async {
      expect(provider.hasGlobalData, isFalse);

      when(
        () => mockService.fetchGlobal(page: any(named: 'page')),
      ).thenAnswer((_) async => _makePage());

      await provider.loadGlobal();

      expect(provider.hasGlobalData, isTrue);
    });
  });

  // ── loadGlobal — service returns null ─────────────────────────────────

  group('RankingProvider.loadGlobal — service returns null', () {
    test(
      'RP-03: loadGlobal service returns null → globalState.error set',
      () async {
        when(
          () => mockService.fetchGlobal(page: any(named: 'page')),
        ).thenAnswer((_) async => null);

        await provider.loadGlobal();

        expect(provider.globalState.error, isNotNull);
        expect(provider.globalState.entries, isEmpty);
        expect(provider.globalState.isLoading, isFalse);
      },
    );
  });

  // ── loadMoreGlobal ─────────────────────────────────────────────────────

  group('RankingProvider.loadMoreGlobal', () {
    test('RP-04: loadMoreGlobal appends entries and increments page', () async {
      // First load (page 1)
      when(() => mockService.fetchGlobal(page: 1)).thenAnswer(
        (_) async => _makePage(page: 1, hasMore: true, totalCount: 6),
      );

      await provider.loadGlobal();

      final initialCount = provider.globalState.entries.length;
      expect(initialCount, 3);
      expect(provider.globalState.currentPage, 1);

      // Load more (page 2)
      when(() => mockService.fetchGlobal(page: 2)).thenAnswer(
        (_) async => _makePage(page: 2, hasMore: false, totalCount: 6),
      );

      await provider.loadMoreGlobal();

      expect(provider.globalState.entries.length, 6);
      expect(provider.globalState.currentPage, 2);
      expect(provider.globalState.hasMore, isFalse);
    });

    test('RP-05: loadMoreGlobal when hasMore=false → does nothing', () async {
      // Load page 1 with hasMore=false
      when(
        () => mockService.fetchGlobal(page: 1),
      ).thenAnswer((_) async => _makePage(page: 1, hasMore: false));

      await provider.loadGlobal();
      final countBefore = provider.globalState.entries.length;

      // Attempt loadMore — should be a no-op
      await provider.loadMoreGlobal();

      expect(provider.globalState.entries.length, countBefore);
      // fetchGlobal should only have been called once (during loadGlobal)
      verify(() => mockService.fetchGlobal(page: 1)).called(1);
    });
  });

  // ── setSelectedComarca ────────────────────────────────────────────────

  group('RankingProvider.setSelectedComarca', () {
    test('RP-06: setSelectedComarca triggers comarca refresh', () async {
      when(
        () => mockService.fetchByComarca(
          comarca: any(named: 'comarca'),
          page: any(named: 'page'),
        ),
      ).thenAnswer((_) async => _makePage());

      await provider.setSelectedComarca('Barcelonès');

      expect(provider.selectedComarca, 'Barcelonès');
      verify(
        () => mockService.fetchByComarca(comarca: 'Barcelonès', page: 1),
      ).called(1);
    });
  });

  // ── setSelectedCategoria ──────────────────────────────────────────────

  group('RankingProvider.setSelectedCategoria', () {
    test('RP-07: setSelectedCategoria triggers categoria refresh', () async {
      when(
        () => mockService.fetchByCategoria(
          categoriaId: any(named: 'categoriaId'),
          page: any(named: 'page'),
        ),
      ).thenAnswer((_) async => _makePage());

      await provider.setSelectedCategoria(1);

      expect(provider.selectedCategoriaId, 1);
      verify(
        () => mockService.fetchByCategoria(categoriaId: 1, page: 1),
      ).called(1);
    });
  });

  // ── loadOptions ───────────────────────────────────────────────────────

  group('RankingProvider.loadOptions', () {
    test('RP-08: loadOptions → options populated', () async {
      when(
        () => mockService.fetchOptions(),
      ).thenAnswer((_) async => _makeOptions());

      await provider.loadOptions();

      expect(provider.options, isNotNull);
      expect(provider.options!.comarcas.length, 2);
      expect(provider.options!.categories.length, 2);
    });
  });

  // ── SocketException propagation ───────────────────────────────────────

  group('RankingProvider error propagation', () {
    test(
      'RP-09: SocketException on loadGlobal → globalState.error set',
      () async {
        when(
          () => mockService.fetchGlobal(page: any(named: 'page')),
        ).thenThrow(const SocketException('No internet'));

        await provider.loadGlobal();

        expect(provider.globalState.error, isNotNull);
        expect(provider.globalState.isLoading, isFalse);
      },
    );
  });

  group('RankingProvider comarca and categoria', () {
    test('setSelectedComarca loads comarca ranking', () async {
      when(
        () => mockService.fetchByComarca(
          comarca: any(named: 'comarca'),
          page: any(named: 'page'),
        ),
      ).thenAnswer((_) async => _makePage());

      await provider.setSelectedComarca('Barcelonès');

      expect(provider.comarcaState.entries, isNotEmpty);
      expect(provider.comarcaState.isLoading, isFalse);
    });

    test('loadMoreComarca appends entries', () async {
      when(
        () =>
            mockService.fetchByComarca(comarca: any(named: 'comarca'), page: 1),
      ).thenAnswer((_) async => _makePage(page: 1, hasMore: true));
      when(
        () =>
            mockService.fetchByComarca(comarca: any(named: 'comarca'), page: 2),
      ).thenAnswer((_) async => _makePage(page: 2, hasMore: false));

      await provider.setSelectedComarca('Barcelonès');
      final firstCount = provider.comarcaState.entries.length;

      await provider.loadMoreComarca();

      expect(provider.comarcaState.entries.length, greaterThan(firstCount));
    });

    test('setSelectedCategoria loads categoria ranking', () async {
      when(
        () => mockService.fetchByCategoria(
          categoriaId: any(named: 'categoriaId'),
          page: any(named: 'page'),
        ),
      ).thenAnswer((_) async => _makePage());

      await provider.setSelectedCategoria(1);

      expect(provider.categoriaState.entries, isNotEmpty);
    });

    test('refreshGlobal reloads first page', () async {
      when(
        () => mockService.fetchGlobal(page: 1),
      ).thenAnswer((_) async => _makePage());

      await provider.loadGlobal();
      await provider.refreshGlobal();

      verify(() => mockService.fetchGlobal(page: 1)).called(2);
    });
  });

  group('RankingProvider error and edge cases', () {
    test('loadOptions keeps options null when service fails', () async {
      when(() => mockService.fetchOptions()).thenThrow(Exception('fail'));

      await provider.loadOptions();

      expect(provider.options, isNull);
    });

    test('loadComarca sets error when service returns null', () async {
      when(
        () => mockService.fetchByComarca(
          comarca: any(named: 'comarca'),
          page: any(named: 'page'),
        ),
      ).thenAnswer((_) async => null);

      await provider.setSelectedComarca('Barcelonès');

      expect(provider.comarcaState.error, isNotNull);
    });

    test('loadCategoria sets error when service returns null', () async {
      when(
        () => mockService.fetchByCategoria(
          categoriaId: any(named: 'categoriaId'),
          page: any(named: 'page'),
        ),
      ).thenAnswer((_) async => null);

      await provider.setSelectedCategoria(3);

      expect(provider.categoriaState.error, isNotNull);
    });

    test('loadMoreCategoria appends entries', () async {
      when(
        () => mockService.fetchByCategoria(
          categoriaId: any(named: 'categoriaId'),
          page: 1,
        ),
      ).thenAnswer((_) async => _makePage(page: 1, hasMore: true));
      when(
        () => mockService.fetchByCategoria(
          categoriaId: any(named: 'categoriaId'),
          page: 2,
        ),
      ).thenAnswer((_) async => _makePage(page: 2, hasMore: false));

      await provider.setSelectedCategoria(1);
      final firstCount = provider.categoriaState.entries.length;

      await provider.loadMoreCategoria();

      expect(provider.categoriaState.entries.length, greaterThan(firstCount));
    });

    test('refreshComarca reloads first page', () async {
      when(
        () =>
            mockService.fetchByComarca(comarca: any(named: 'comarca'), page: 1),
      ).thenAnswer((_) async => _makePage());

      await provider.setSelectedComarca('Barcelonès');
      await provider.refreshComarca();

      verify(
        () => mockService.fetchByComarca(comarca: 'Barcelonès', page: 1),
      ).called(2);
    });

    test('refreshCategoria reloads first page', () async {
      when(
        () => mockService.fetchByCategoria(
          categoriaId: any(named: 'categoriaId'),
          page: 1,
        ),
      ).thenAnswer((_) async => _makePage());

      await provider.setSelectedCategoria(2);
      await provider.refreshCategoria();

      verify(
        () => mockService.fetchByCategoria(categoriaId: 2, page: 1),
      ).called(2);
    });
  });
}
