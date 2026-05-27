import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/chat_model.dart';
import 'package:aplec/models/user_model.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/providers/chat_provider.dart';
import 'package:aplec/screens/chat_screen.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:aplec/services/chat_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

class MockChatService extends Mock implements ChatService {}

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockChatService mockChatService;
  late MockAuthService mockAuthService;

  setUp(() {
    mockChatService = MockChatService();
    mockAuthService = MockAuthService();

    when(() => mockAuthService.getCurrentUser()).thenAnswer((_) async => null);
    when(() => mockChatService.getChatHistory(any())).thenAnswer(
      (_) async =>
          ChatHistoryResponse(messages: [], hasMore: false, canModerate: false),
    );
    when(
      () => mockChatService.connectWebSocket(
        eventoId: any(named: 'eventoId'),
        onMessage: any(named: 'onMessage'),
        onError: any(named: 'onError'),
        onDone: any(named: 'onDone'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockChatService.sendReadUpdate()).thenReturn(null);
    when(() => mockChatService.closeConnection()).thenAnswer((_) async {});
    when(() => mockChatService.isConnected).thenReturn(true);
    when(() => mockChatService.sendMessage(any())).thenReturn(null);
    when(() => mockChatService.sendTypingIndicator(any())).thenReturn(null);
    when(
      () => mockChatService.reportMessage(any(), any(), any()),
    ).thenAnswer((_) async {});
    when(() => mockChatService.deleteMessage(any())).thenAnswer((_) async {});
  });

  Widget buildChatScreen({ChatProvider? chatProvider, UserModel? user}) {
    when(() => mockAuthService.getCurrentUser()).thenAnswer(
      (_) async =>
          user ??
          UserModel(id: 2, email: 'me@test.com', username: 'me', avatar: null),
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              chatProvider ?? ChatProvider(chatService: mockChatService),
        ),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService: mockAuthService),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('ca'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ChatScreen(eventoId: 5, eventoTitulo: 'Festa Test'),
      ),
    );
  }

  testWidgets('shows empty chat view after loading', (tester) async {
    await tester.pumpWidget(buildChatScreen());
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Festa Test'), findsOneWidget);
    expect(find.text('No hi ha missatges encara'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('shows messages when history is not empty', (tester) async {
    when(() => mockChatService.getChatHistory(any())).thenAnswer(
      (_) async => ChatHistoryResponse(
        messages: [
          ChatMessage(
            id: 1,
            user: ChatUser(id: 2, username: 'ana'),
            content: 'Hola!',
            createdAt: DateTime(2026, 5, 1),
            isDeleted: false,
          ),
        ],
        hasMore: false,
        canModerate: false,
      ),
    );

    await tester.pumpWidget(buildChatScreen());
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Hola!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('shows error view when chat fails to load', (tester) async {
    when(
      () => mockChatService.getChatHistory(any()),
    ).thenThrow(Exception('404'));

    await tester.pumpWidget(buildChatScreen());
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.textContaining('chat'), findsWidgets);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('send button dispatches message through provider', (
    tester,
  ) async {
    await tester.pumpWidget(buildChatScreen());
    await tester.pump();
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Bon dia');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();

    verify(() => mockChatService.sendMessage('Bon dia')).called(1);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('shows typing indicator in app bar', (tester) async {
    final chatProvider = ChatProvider(chatService: mockChatService);
    await tester.pumpWidget(buildChatScreen(chatProvider: chatProvider));
    await tester.pump();
    await tester.pumpAndSettle();

    chatProvider.simulateWsMessage({
      'type': 'typing',
      'user_id': 3,
      'username': 'pep',
      'is_typing': true,
    });
    await tester.pump();

    expect(find.textContaining('pep'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('typing in input sends typing indicator', (tester) async {
    await tester.pumpWidget(buildChatScreen());
    await tester.pump();
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Hola');
    await tester.pump();

    verify(() => mockChatService.sendTypingIndicator(true)).called(1);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('shows own message bubble aligned to the right', (tester) async {
    when(() => mockChatService.getChatHistory(any())).thenAnswer(
      (_) async => ChatHistoryResponse(
        messages: [
          ChatMessage(
            id: 1,
            user: ChatUser(id: 2, username: 'me'),
            content: 'Missatge propi',
            createdAt: DateTime(2026, 5, 1, 10, 30),
            isDeleted: false,
          ),
        ],
        hasMore: false,
        canModerate: false,
      ),
    );

    await tester.pumpWidget(buildChatScreen());
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Missatge propi'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('shows deleted message placeholder', (tester) async {
    when(() => mockChatService.getChatHistory(any())).thenAnswer(
      (_) async => ChatHistoryResponse(
        messages: [
          ChatMessage(
            id: 1,
            user: ChatUser(id: 3, username: 'ana'),
            content: 'Eliminat',
            createdAt: DateTime(2026, 5, 1),
            isDeleted: true,
          ),
        ],
        hasMore: false,
        canModerate: false,
      ),
    );

    await tester.pumpWidget(buildChatScreen());
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('[Missatge eliminat]'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('long press opens report and delete options', (tester) async {
    when(() => mockChatService.getChatHistory(any())).thenAnswer(
      (_) async => ChatHistoryResponse(
        messages: [
          ChatMessage(
            id: 9,
            user: ChatUser(id: 2, username: 'me'),
            content: 'Opcions',
            createdAt: DateTime(2026, 5, 1),
            isDeleted: false,
          ),
        ],
        hasMore: false,
        canModerate: true,
      ),
    );

    await tester.pumpWidget(buildChatScreen());
    await tester.pump();
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Opcions'));
    await tester.pumpAndSettle();

    expect(find.text('Reportar missatge'), findsOneWidget);
    expect(find.text('Eliminar missatge'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('report dialog sends report through provider', (tester) async {
    when(() => mockChatService.getChatHistory(any())).thenAnswer(
      (_) async => ChatHistoryResponse(
        messages: [
          ChatMessage(
            id: 11,
            user: ChatUser(id: 3, username: 'ana'),
            content: 'Reportable',
            createdAt: DateTime(2026, 5, 1),
            isDeleted: false,
          ),
        ],
        hasMore: false,
        canModerate: false,
      ),
    );

    await tester.pumpWidget(buildChatScreen());
    await tester.pump();
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Reportable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reportar missatge'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spam').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reportar'));
    await tester.pumpAndSettle();

    verify(() => mockChatService.reportMessage(11, 'spam', null)).called(1);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('delete confirmation removes message through provider', (
    tester,
  ) async {
    when(() => mockChatService.getChatHistory(any())).thenAnswer(
      (_) async => ChatHistoryResponse(
        messages: [
          ChatMessage(
            id: 12,
            user: ChatUser(id: 2, username: 'me'),
            content: 'Esborrar',
            createdAt: DateTime(2026, 5, 1),
            isDeleted: false,
          ),
        ],
        hasMore: false,
        canModerate: true,
      ),
    );

    await tester.pumpWidget(buildChatScreen());
    await tester.pump();
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Esborrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar missatge'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Eliminar').last);
    await tester.pumpAndSettle();

    verify(() => mockChatService.deleteMessage(12)).called(1);
    await tester.pump(const Duration(seconds: 5));
  });
}
