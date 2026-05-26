import 'dart:io';
import 'dart:async';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/providers/badge_provider.dart';
import 'package:aplec/services/badge_service.dart';
import 'package:aplec/album/badge_model.dart';

class MockBadgeService extends Mock implements BadgeService {}

// ── Shared fixtures ────────────────────────────────────────────────────────

BadgeResponse _makeResponse({bool includeSpecial = false}) {
  final specialBadge = BadgeItem(
    id: 99,
    name: 'Special One',
    description: 'Special description',
    category: 'especial',
    level: 'oro',
    earned: true,
    currentProgress: 10,
    requiredProgress: 10,
    isSpecial: true,
  );
  final normalBadge = BadgeItem(
    id: 1,
    name: 'Normal Badge',
    description: 'Normal description',
    category: 'musica',
    level: 'bronce',
    earned: false,
    currentProgress: 0,
    requiredProgress: 5,
    isSpecial: false,
  );
  final categories = [
    BadgeCategory(
      category: 'musica',
      displayName: 'Música',
      badges: includeSpecial ? [normalBadge, specialBadge] : [normalBadge],
      totalBadges: includeSpecial ? 2 : 1,
      earnedBadges: includeSpecial ? 1 : 0,
    ),
  ];
  return BadgeResponse(
    categories: categories,
    totalBadges: includeSpecial ? 2 : 1,
    earnedBadges: includeSpecial ? 1 : 0,
  );
}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockBadgeService mockService;
  late BadgeProvider provider;

  setUp(() {
    mockService = MockBadgeService();
    provider = BadgeProvider(badgeService: mockService);
  });

  // ── loadBadges success ─────────────────────────────────────────────────

  group('BadgeProvider.loadBadges — success', () {
    test('BP-01: success → categories populated, isLoading false', () async {
      when(
        () => mockService.fetchBadges(),
      ).thenAnswer((_) async => _makeResponse());

      await provider.loadBadges();

      expect(provider.isLoading, isFalse);
      expect(provider.categories.isNotEmpty, isTrue);
      expect(provider.error, isNull);
      expect(provider.hasData, isTrue);
    });

    test(
      'BP-02: success with special badge → badgeResponse categories not null',
      () async {
        when(
          () => mockService.fetchBadges(),
        ).thenAnswer((_) async => _makeResponse(includeSpecial: true));

        await provider.loadBadges();

        expect(provider.badgeResponse?.categories, isNotEmpty);
      },
    );
  });

  // ── loadBadges — service returns null ─────────────────────────────────

  group('BadgeProvider.loadBadges — service returns null', () {
    test('BP-03: service returns null → error set, isLoading false', () async {
      when(() => mockService.fetchBadges()).thenAnswer((_) async => null);

      await provider.loadBadges();

      expect(provider.isLoading, isFalse);
      expect(provider.error, isNotNull);
      expect(provider.categories, isEmpty);
    });
  });

  // ── loadBadges — SocketException ──────────────────────────────────────

  group('BadgeProvider.loadBadges — SocketException', () {
    test('BP-04: SocketException → error set, isLoading false', () async {
      when(
        () => mockService.fetchBadges(),
      ).thenThrow(const SocketException('No internet'));

      await provider.loadBadges();

      expect(provider.isLoading, isFalse);
      expect(provider.error, isNotNull);
    });
  });

  // ── refreshBadges ─────────────────────────────────────────────────────

  group('BadgeProvider.refreshBadges', () {
    test('BP-05: refreshBadges reloads data', () async {
      when(
        () => mockService.fetchBadges(),
      ).thenAnswer((_) async => _makeResponse());

      await provider.refreshBadges();

      verify(() => mockService.fetchBadges()).called(1);
      expect(provider.hasData, isTrue);
    });
  });

  // ── specialBadges getter ──────────────────────────────────────────────

  group('BadgeProvider.specialBadges getter', () {
    test(
      'BP-06: badgeResponse categories contains specials filtered by isSpecial==true',
      () async {
        when(
          () => mockService.fetchBadges(),
        ).thenAnswer((_) async => _makeResponse(includeSpecial: true));

        await provider.loadBadges();

        final specials = provider.specialBadges;
        expect(specials.isNotEmpty, isTrue);
        expect(specials.every((b) => b.isSpecial), isTrue);
      },
    );

    test('BP-07: specialBadges returns empty list when no specials', () async {
      when(
        () => mockService.fetchBadges(),
      ).thenAnswer((_) async => _makeResponse());

      await provider.loadBadges();

      expect(provider.specialBadges, isEmpty);
    });
  });

  group('BadgeProvider.loadComarcas', () {
    test('BP-08: populates comarcasStatus from API', () async {
      when(() => mockService.fetchComarcas()).thenAnswer(
        (_) async => [
          {'nombre': 'Barcelonès', 'desbloqueada': true},
          {'nombre': 'Girona', 'desbloqueada': false},
        ],
      );

      await provider.loadComarcas();

      expect(provider.comarcasStatus['Barcelonès'], true);
      expect(provider.comarcasStatus['Girona'], false);
    });
  });

  group('BadgeProvider.refreshAll', () {
    test('BP-09: refreshAll calls badges and comarcas', () async {
      when(
        () => mockService.fetchBadges(),
      ).thenAnswer((_) async => _makeResponse());
      when(() => mockService.fetchComarcas()).thenAnswer((_) async => []);

      await provider.refreshAll();

      verify(() => mockService.fetchBadges()).called(1);
      verify(() => mockService.fetchComarcas()).called(1);
    });
  });

  group('BadgeProvider.loadBadges — TimeoutException', () {
    test('BP-10: TimeoutException sets error message', () async {
      when(
        () => mockService.fetchBadges(),
      ).thenThrow(TimeoutException('timeout'));

      await provider.loadBadges();

      expect(provider.error, contains('servidor'));
    });
  });
}
