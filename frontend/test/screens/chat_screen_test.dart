import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/chat_model.dart';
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
  });

  Widget buildChatScreen({ChatProvider? chatProvider}) {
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
}
