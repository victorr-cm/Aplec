import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/providers/chat_provider.dart';
import 'package:aplec/services/chat_service.dart';
import 'package:aplec/models/chat_model.dart';

class MockChatService extends Mock implements ChatService {}

Function()? _capturedOnDone;

void main() {
  late ChatProvider provider;
  late MockChatService mockService;

  final fakeHistory = ChatHistoryResponse(
    messages: [],
    hasMore: false,
    canModerate: false,
  );

  final fakeHistoryModerator = ChatHistoryResponse(
    messages: [],
    hasMore: false,
    canModerate: true,
  );

  setUp(() {
    mockService = MockChatService();
    _capturedOnDone = null;

    when(
      () => mockService.getChatHistory(any()),
    ).thenAnswer((_) async => fakeHistory);
    when(
      () => mockService.connectWebSocket(
        eventoId: any(named: 'eventoId'),
        onMessage: any(named: 'onMessage'),
        onError: any(named: 'onError'),
        onDone: any(named: 'onDone'),
      ),
    ).thenAnswer((invocation) async {
      _capturedOnDone = invocation.namedArguments[#onDone] as Function();
    });
    when(() => mockService.sendReadUpdate()).thenReturn(null);
    when(() => mockService.closeConnection()).thenAnswer((_) async {});
    when(() => mockService.isConnected).thenReturn(false);
    when(() => mockService.onConnectionClosed()).thenReturn(null);

    provider = ChatProvider(chatService: mockService);
  });

  tearDown(() => provider.dispose());

  test('initial state is idle', () {
    expect(provider.state, ChatState.idle);
    expect(provider.isLoading, false);
    expect(provider.canModerate, false);
  });

  test('enterChat sets loading then connected', () async {
    await provider.enterChat(1);
    expect(provider.state, ChatState.connected);
    expect(provider.isLoading, false);
  });

  test('canModerate is set from history response', () async {
    when(
      () => mockService.getChatHistory(any()),
    ).thenAnswer((_) async => fakeHistoryModerator);
    await provider.enterChat(1);
    expect(provider.canModerate, true);
  });

  test('enterChat guard allows re-entry when reconnecting', () async {
    await provider.enterChat(1);
    expect(provider.state, ChatState.connected);

    _capturedOnDone!();
    expect(provider.state, ChatState.reconnecting);
    expect(provider.currentEventoId, 1);
  });

  test('send message is noop when not connected', () async {
    when(() => mockService.sendMessage(any())).thenReturn(null);
    provider.sendMessage('hello');
    verifyNever(() => mockService.sendMessage(any()));
  });

  test('delete message marks it as deleted in list via WS event', () async {
    final msg = ChatMessage(
      id: 42,
      user: ChatUser(id: 1, username: 'u'),
      content: 'hi',
      createdAt: DateTime.now(),
      isDeleted: false,
    );
    when(() => mockService.getChatHistory(any())).thenAnswer(
      (_) async => ChatHistoryResponse(
        messages: [msg],
        hasMore: false,
        canModerate: false,
      ),
    );
    when(() => mockService.deleteMessage(any())).thenAnswer((_) async {});
    await provider.enterChat(1);
    expect(provider.messages.first.isDeleted, false);

    await provider.deleteMessage(42);
    provider.simulateWsMessage({'type': 'message_deleted', 'message_id': 42});
    expect(provider.messages.first.isDeleted, true);
  });

  test('loadUnreadCount updates unreadCounts map', () async {
    when(() => mockService.getUnreadCount(7)).thenAnswer((_) async => 3);
    await provider.loadUnreadCount(7);
    expect(provider.unreadCounts[7], 3);
  });

  test('updateUnreadCount and incrementUnreadCount mutate map', () {
    provider.updateUnreadCount(1, 5);
    expect(provider.unreadCounts[1], 5);
    provider.incrementUnreadCount(1);
    expect(provider.unreadCounts[1], 6);
  });

  test('leaveChat resets provider state', () async {
    await provider.enterChat(1);
    await provider.leaveChat();
    expect(provider.state, ChatState.idle);
    expect(provider.messages, isEmpty);
  });

  test('sendMessage delegates to service when connected', () async {
    when(() => mockService.sendMessage('hola')).thenReturn(null);
    await provider.enterChat(1);
    provider.sendMessage('hola');
    verify(() => mockService.sendMessage('hola')).called(1);
  });

  test('sendMessage ignores blank content', () async {
    await provider.enterChat(1);
    provider.sendMessage('   ');
    verifyNever(() => mockService.sendMessage(any()));
  });

  test('simulateWsMessage handles message and typing events', () async {
    await provider.enterChat(1);
    provider.simulateWsMessage({
      'type': 'message',
      'data': {
        'id': 99,
        'user': {'id': 2, 'username': 'pep'},
        'content': 'hey',
        'created_at': DateTime.now().toIso8601String(),
        'is_deleted': false,
      },
    });
    expect(provider.messages.any((m) => m.id == 99), isTrue);

    provider.simulateWsMessage({
      'type': 'typing',
      'user_id': 2,
      'username': 'pep',
      'is_typing': true,
    });
    expect(provider.typingUsers[2], 'pep');

    provider.simulateWsMessage({
      'type': 'typing',
      'user_id': 2,
      'username': 'pep',
      'is_typing': false,
    });
    expect(provider.typingUsers.containsKey(2), isFalse);
  });

  test('simulateWsMessage handles history and error events', () async {
    await provider.enterChat(1);
    provider.simulateWsMessage({
      'type': 'history',
      'messages': [
        {
          'id': 1,
          'user': {'id': 2, 'username': 'u'},
          'content': 'old',
          'created_at': DateTime.now().toIso8601String(),
          'is_deleted': false,
        },
      ],
    });
    expect(provider.messages.first.content, 'old');

    provider.simulateWsMessage({'type': 'error', 'message': 'fail'});
    expect(provider.error, 'fail');
  });

  test('enterChat sets 403 error message', () async {
    when(() => mockService.getChatHistory(any())).thenThrow(Exception('403'));
    await provider.enterChat(9);
    expect(provider.state, ChatState.error);
    expect(provider.error, contains('asistencia'));
  });

  test('reportMessage delegates to service', () async {
    when(
      () => mockService.reportMessage(1, 'spam', 'details'),
    ).thenAnswer((_) async {});
    await provider.reportMessage(1, 'spam', details: 'details');
    verify(() => mockService.reportMessage(1, 'spam', 'details')).called(1);
  });

  test('retryConnection re-enters chat', () async {
    await provider.enterChat(1);
    provider.retryConnection(1);
    await Future<void>.delayed(Duration.zero);
    verify(() => mockService.getChatHistory(1)).called(2);
  });
}
