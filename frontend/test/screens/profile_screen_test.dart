import 'dart:convert';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/user_model.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/providers/chat_provider.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/providers/historial_events_provider.dart';
import 'package:aplec/providers/locale_provider.dart';
import 'package:aplec/providers/notification_provider.dart';
import 'package:aplec/providers/proximos_events_provider.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/screens/profile_screen.dart';
import 'package:aplec/screens/edit_profile_screen.dart';
import 'package:aplec/screens/event_history_screen.dart';
import 'package:aplec/screens/my_entrades_screen.dart';
import 'package:aplec/screens/my_events_screen.dart';
import 'package:aplec/screens/proximos_events_screen.dart';
import 'package:aplec/screens/saved_events/saved_events_screen.dart';
import 'package:aplec/screens/join_by_code_dialog.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:aplec/services/chat_service.dart';
import 'package:aplec/services/historial_events_service.dart';
import 'package:aplec/services/notification_service.dart';
import 'package:aplec/services/proximos_events_service.dart';
import 'package:aplec/services/saved_event_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

class MockAuthService extends Mock implements AuthService {}

class MockApiService extends Mock implements ApiService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

class MockSavedEventService extends Mock implements SavedEventService {}

class MockNotificationService extends Mock implements NotificationService {}

class MockChatService extends Mock implements ChatService {}

class _HomeScreen extends StatelessWidget {
  const _HomeScreen();
  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Home'));
}

void main() {
  late MockAuthService mockAuthService;
  late MockApiService mockApiService;
  late MockSavedEventService mockSavedEventService;
  late MockNotificationService mockNotificationService;
  late MockChatService mockChatService;

  final testUser = UserModel(
    id: 1,
    email: 'user@test.com',
    username: 'testuser',
    bio: 'Mi bio de prueba',
  );

  setUp(() {
    mockAuthService = MockAuthService();
    mockApiService = MockApiService();
    mockSavedEventService = MockSavedEventService();
    mockNotificationService = MockNotificationService();
    mockChatService = MockChatService();

    when(
      () => mockAuthService.getCurrentUser(),
    ).thenAnswer((_) async => testUser);
    when(() => mockAuthService.logout()).thenAnswer((_) async => true);
    when(
      () => mockSavedEventService.getSavedEvents(),
    ).thenAnswer((_) async => []);
    when(
      () => mockNotificationService.getNotifications(),
    ).thenAnswer((_) async => []);
    when(
      () => mockNotificationService.getSettings(),
    ).thenAnswer((_) async => {'solicitud': true});
    when(
      () => mockApiService.get('/eventos/proximos/', requiresAuth: true),
    ).thenAnswer((_) async => http.Response(jsonEncode([]), 200));
    when(
      () =>
          mockApiService.get('/eventos/historial/?page=1', requiresAuth: true),
    ).thenAnswer(
      (_) async => http.Response(
        jsonEncode({'count': 0, 'next': null, 'results': []}),
        200,
      ),
    );
    when(() => mockChatService.closeConnection()).thenAnswer((_) async {});
  });

  Widget buildProfileScreen() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService: mockAuthService),
        ),
        ChangeNotifierProvider(
          create: (_) => SavedEventsProvider(service: mockSavedEventService),
        ),
        ChangeNotifierProvider(
          create: (_) => NotificationProvider(service: mockNotificationService),
        ),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(
          create: (_) => EventProvider(
            apiService: mockApiService,
            filtrosService: MockApiServiceFiltros(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ProximosEventsProvider(
            service: ProximosEventsService.forTesting(mockApiService),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => HistorialEventsProvider(
            service: HistorialEventsService.forTesting(mockApiService),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ChatProvider(chatService: mockChatService),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        initialRoute: '/profile',
        routes: {
          '/profile': (_) => const ProfileScreen(),
          '/': (_) => const _HomeScreen(),
        },
      ),
    );
  }

  group('ProfileScreen UI', () {
    Future<void> tapMenuItem(WidgetTester tester, String label) async {
      final finder = find.text(label);
      await tester.scrollUntilVisible(
        finder.last,
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(finder.last);
    }

    testWidgets('shows user header and sections', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildProfileScreen());
      await tester.pumpAndSettle();

      expect(find.text('testuser'), findsOneWidget);
      expect(find.text('user@test.com'), findsOneWidget);
      expect(find.text('Mi bio de prueba'), findsOneWidget);
      expect(find.text('MIS LISTAS'), findsOneWidget);
      expect(find.text('Guardados'), findsWidgets);
      expect(find.text('Próximos'), findsWidgets);
      expect(find.text('Editar perfil'), findsOneWidget);
      expect(find.text('Cerrar Sesión'), findsOneWidget);
    });

    testWidgets('opens language picker sheet', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildProfileScreen());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Idioma'));
      await tester.tap(find.text('Idioma'));
      await tester.pumpAndSettle();

      expect(find.text('Selecciona el idioma'), findsOneWidget);
      expect(find.text('Catalán'), findsOneWidget);
      expect(find.text('Castellano'), findsOneWidget);
    });

    testWidgets('logout navigates to home route', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildProfileScreen());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Cerrar Sesión'));
      await tester.tap(find.text('Cerrar Sesión'));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      verify(() => mockChatService.closeConnection()).called(1);
      verify(() => mockAuthService.logout()).called(1);
    });

    testWidgets('navigates to saved events screen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildProfileScreen());
      await tester.pumpAndSettle();

      await tapMenuItem(tester, 'Guardados');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(SavedEventsScreen), findsOneWidget);
    });

    testWidgets('navigates to proximos events screen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildProfileScreen());
      await tester.pumpAndSettle();

      await tapMenuItem(tester, 'Próximos');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(ProximosEventsScreen), findsOneWidget);
    });

    testWidgets('navigates to event history screen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildProfileScreen());
      await tester.pumpAndSettle();

      await tapMenuItem(tester, 'Historial');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(EventHistoryScreen), findsOneWidget);
    });

    testWidgets('navigates to edit profile screen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildProfileScreen());
      await tester.pumpAndSettle();

      await tapMenuItem(tester, 'Editar perfil');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(EditProfileScreen), findsOneWidget);
    });

    testWidgets('navigates to my events screen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildProfileScreen());
      await tester.pumpAndSettle();

      await tapMenuItem(tester, 'Mis eventos');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(MyEventsScreen), findsOneWidget);
    });

    testWidgets('navigates to my entrades screen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildProfileScreen());
      await tester.pumpAndSettle();

      await tapMenuItem(tester, 'Mis entradas');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(MyEntradesScreen), findsOneWidget);
    });

    testWidgets('opens join by code dialog', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildProfileScreen());
      await tester.pumpAndSettle();

      await tapMenuItem(tester, 'Unirse por código');
      await tester.pumpAndSettle();

      expect(find.byType(JoinByCodeDialog), findsOneWidget);
    });

    testWidgets('opens notification settings sheet', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildProfileScreen());
      await tester.pumpAndSettle();

      await tapMenuItem(tester, 'Notificaciones');
      await tester.pumpAndSettle();

      expect(find.text('Notificaciones'), findsWidgets);
    });
  });
}
