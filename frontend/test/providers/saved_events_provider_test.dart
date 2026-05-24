import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/services/saved_event_service.dart';
import 'package:aplec/models/event_model.dart';

class MockSavedEventService extends Mock implements SavedEventService {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late SavedEventsProvider provider;
  late MockSavedEventService mockService;

  setUp(() {
    mockService = MockSavedEventService();
    provider = SavedEventsProvider(service: mockService);
  });

  group('SavedEventsProvider', () {
    test('initial state is correct', () {
      expect(provider.isLoading, false);
      expect(provider.savedEvents, isEmpty);
      expect(provider.error, isNull);
    });

    test('loadSavedEvents populates list on success', () async {
      final events = [
        const EventModel(
          id: '1',
          title: 'Evento A',
          date: '2026-05-01',
          imageUrl: '',
          location: 'Barcelona',
          category: 'Música',
        ),
        const EventModel(
          id: '2',
          title: 'Evento B',
          date: '2026-06-01',
          imageUrl: '',
          location: 'Lleida',
          category: 'Dansa',
        ),
      ];

      when(() => mockService.getSavedEvents()).thenAnswer((_) async => events);

      await provider.loadSavedEvents();

      expect(provider.savedEvents.length, 2);
      expect(provider.savedEvents.first.title, 'Evento A');
      expect(provider.isLoading, false);
      expect(provider.error, isNull);
    });

    test('loadSavedEvents sets error on failure', () async {
      when(
        () => mockService.getSavedEvents(),
      ).thenThrow(Exception('connection error'));

      await provider.loadSavedEvents();

      expect(provider.savedEvents, isEmpty);
      expect(provider.error, contains('connection error'));
      expect(provider.isLoading, false);
    });

    test('loadSavedEvents transitions isLoading correctly', () async {
      final notifications = <bool>[];
      provider.addListener(() => notifications.add(provider.isLoading));

      when(() => mockService.getSavedEvents()).thenAnswer((_) async => []);

      await provider.loadSavedEvents();

      expect(notifications.first, true);
      expect(notifications.last, false);
    });

    test('savedEvents list is unmodifiable', () async {
      when(() => mockService.getSavedEvents()).thenAnswer((_) async => []);

      await provider.loadSavedEvents();

      expect(
        () => (provider.savedEvents as List).add(
          const EventModel(
            id: '999',
            title: 'X',
            date: '',
            imageUrl: '',
            location: '',
            category: '',
          ),
        ),
        throwsUnsupportedError,
      );
    });

    group('saveEvent', () {
      test('calls service.saveEvent and marks isSaved', () async {
        when(() => mockService.getSavedEvents()).thenAnswer((_) async => []);
        when(() => mockService.saveEvent('7')).thenAnswer((_) async {});

        await provider.saveEvent('7');

        verify(() => mockService.saveEvent('7')).called(1);
        expect(provider.isSaved('7'), isTrue);
      });

      test('rolls back optimistic state if saveEvent throws', () async {
        when(
          () => mockService.saveEvent('7'),
        ).thenThrow(Exception('network error'));

        await provider.saveEvent('7');

        expect(provider.isSaved('7'), isFalse);
        expect(provider.error, contains('network error'));
      });

      test('isSaved returns true for event in _savedEvents list', () async {
        final event = const EventModel(
          id: '5',
          title: 'Cached',
          date: '2026-06-01',
          imageUrl: '',
          location: 'Girona',
          category: 'Teatre',
        );
        when(
          () => mockService.getSavedEvents(),
        ).thenAnswer((_) async => [event]);
        await provider.loadSavedEvents();

        expect(provider.isSaved('5'), isTrue);
        expect(provider.isSaved('99'), isFalse);
      });

      test('ensureLoaded calls loadSavedEvents when list is empty', () async {
        when(() => mockService.getSavedEvents()).thenAnswer((_) async => []);
        await provider.ensureLoaded();
        verify(() => mockService.getSavedEvents()).called(1);
      });

      test('ensureLoaded does not reload when list already has data', () async {
        final event = const EventModel(
          id: '1',
          title: 'A',
          date: '',
          imageUrl: '',
          location: '',
          category: '',
        );
        when(
          () => mockService.getSavedEvents(),
        ).thenAnswer((_) async => [event]);
        await provider.loadSavedEvents();
        reset(mockService); // reset call counts

        await provider.ensureLoaded();
        verifyNever(() => mockService.getSavedEvents());
      });

      test(
        'removeSavedEvent after saveEvent still calls service.removeSavedEvent',
        () async {
          when(() => mockService.saveEvent('7')).thenAnswer((_) async {});
          when(
            () => mockService.removeSavedEvent('7'),
          ).thenAnswer((_) async {});

          await provider.saveEvent('7');
          await provider.removeSavedEvent('7');

          verify(() => mockService.removeSavedEvent('7')).called(1);
          expect(provider.isSaved('7'), isFalse);
        },
      );

      test('saveEvent clears stale error before running', () async {
        // Set a stale error via a failed load
        when(
          () => mockService.getSavedEvents(),
        ).thenThrow(Exception('old error'));
        await provider.loadSavedEvents();
        expect(provider.error, isNotNull);

        // Now saveEvent should clear it
        when(() => mockService.saveEvent('7')).thenAnswer((_) async {});
        await provider.saveEvent('7');

        expect(provider.error, isNull);
      });
    });
  });
}
