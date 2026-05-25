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
}
