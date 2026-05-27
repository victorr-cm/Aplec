import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/chat_service.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  group('ChatService WebSocket helpers', () {
    late ChatService chatService;
    late MockApiService mockApiService;

    setUp(() {
      mockApiService = MockApiService();
      chatService = ChatService(apiService: mockApiService);
    });

    test('isConnected returns false when not connected', () {
      expect(chatService.isConnected, isFalse);
    });

    test('sendMessage is a no-op when not connected', () {
      expect(() => chatService.sendMessage('test message'), returnsNormally);
    });

    test('sendTypingIndicator is a no-op when not connected', () {
      expect(() => chatService.sendTypingIndicator(true), returnsNormally);
    });

    test('sendReadUpdate is a no-op when not connected', () {
      expect(() => chatService.sendReadUpdate(), returnsNormally);
    });

    test('onConnectionClosed cleans up connection state', () {
      chatService.onConnectionClosed();
      expect(chatService.isConnected, isFalse);
    });

    test('closeConnection completes without active channel', () async {
      await expectLater(chatService.closeConnection(), completes);
    });
  });

  group('ChatService REST API', () {
    late ChatService chatService;
    late MockApiService mockApiService;

    setUp(() {
      mockApiService = MockApiService();
      chatService = ChatService(apiService: mockApiService);
    });

    test('getChatHistory returns parsed response on 200', () async {
      final body = jsonEncode({
        'messages': [
          {
            'id': 1,
            'user': {'id': 2, 'username': 'ana'},
            'content': 'Hola',
            'created_at': '2026-05-01T10:00:00Z',
            'is_deleted': false,
          },
        ],
        'has_more': false,
        'can_moderate': true,
      });

      when(
        () => mockApiService.get(
          '/chat/5/messages/?limit=50',
          requiresAuth: true,
        ),
      ).thenAnswer((_) async => http.Response(body, 200));

      final history = await chatService.getChatHistory(5);

      expect(history.messages, hasLength(1));
      expect(history.messages.first.content, 'Hola');
      expect(history.canModerate, isTrue);
    });

    test('getChatHistory includes before param when provided', () async {
      final body = jsonEncode({
        'messages': [],
        'has_more': false,
        'can_moderate': false,
      });

      when(
        () => mockApiService.get(
          '/chat/5/messages/?limit=50&before=99',
          requiresAuth: true,
        ),
      ).thenAnswer((_) async => http.Response(body, 200));

      await chatService.getChatHistory(5, before: 99);

      verify(
        () => mockApiService.get(
          '/chat/5/messages/?limit=50&before=99',
          requiresAuth: true,
        ),
      ).called(1);
    });

    test('getChatHistory throws on non-200', () async {
      when(
        () => mockApiService.get(any(), requiresAuth: true),
      ).thenAnswer((_) async => http.Response('Forbidden', 403));

      expect(() => chatService.getChatHistory(1), throwsA(isA<Exception>()));
    });

    test('getUnreadCount returns count on 200', () async {
      when(
        () => mockApiService.get('/chat/3/unread-count/', requiresAuth: true),
      ).thenAnswer((_) async => http.Response(jsonEncode({'count': 4}), 200));

      final count = await chatService.getUnreadCount(3);
      expect(count, 4);
    });

    test('getUnreadCount throws on non-200', () async {
      when(
        () => mockApiService.get(any(), requiresAuth: true),
      ).thenAnswer((_) async => http.Response('', 500));

      expect(() => chatService.getUnreadCount(3), throwsA(isA<Exception>()));
    });

    test('reportMessage completes on 201', () async {
      when(
        () => mockApiService.post('/chat/messages/10/report/', {
          'reason': 'spam',
          'details': 'bad',
        }, requiresAuth: true),
      ).thenAnswer((_) async => http.Response('', 201));

      await expectLater(
        chatService.reportMessage(10, 'spam', 'bad'),
        completes,
      );
    });

    test('reportMessage throws on failure', () async {
      when(
        () => mockApiService.post(any(), any(), requiresAuth: true),
      ).thenAnswer((_) async => http.Response('', 400));

      expect(
        () => chatService.reportMessage(10, 'spam', null),
        throwsA(isA<Exception>()),
      );
    });

    test('deleteMessage completes on 200', () async {
      when(
        () => mockApiService.delete('/chat/messages/10/', requiresAuth: true),
      ).thenAnswer((_) async => http.Response('', 200));

      await expectLater(chatService.deleteMessage(10), completes);
    });

    test('deleteMessage throws on failure', () async {
      when(
        () => mockApiService.delete(any(), requiresAuth: true),
      ).thenAnswer((_) async => http.Response('', 403));

      expect(() => chatService.deleteMessage(10), throwsA(isA<Exception>()));
    });

    test('connectWebSocket throws when no token', () async {
      when(() => mockApiService.getToken()).thenAnswer((_) async => null);

      expect(
        () => chatService.connectWebSocket(
          eventoId: 1,
          onMessage: (_) {},
          onError: (_) {},
          onDone: () {},
        ),
        throwsA(isA<Exception>()),
      );
    });
  });
}
