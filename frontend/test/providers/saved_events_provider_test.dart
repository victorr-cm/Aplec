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
  });
}
