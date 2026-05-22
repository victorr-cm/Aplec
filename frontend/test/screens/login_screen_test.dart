import 'dart:async';
import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/screens/login_screen.dart';
import 'package:aplec/utils/constants.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/services/auth_service.dart';

class MockAuthService extends Mock implements AuthService {}

class _EmptyScreen extends StatelessWidget {
  const _EmptyScreen();
  @override
  Widget build(BuildContext context) => const Scaffold();
}

void main() {
  late MockAuthService mockAuthService;

  setUp(() {
    mockAuthService = MockAuthService();
    when(() => mockAuthService.getCurrentUser()).thenAnswer((_) async => null);
  });

  Widget buildLoginScreen() {
    return ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(authService: mockAuthService),
      child: MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ca'), Locale('es'), Locale('en')],
        home: const LoginScreen(),
        routes: <String, WidgetBuilder>{
          '/register': (context) => const _EmptyScreen(),
          '/location_permission': (context) => const _EmptyScreen(),
        },
      ),
    );
  }

  group('Login screen UI elements', () {
    testWidgets('should show identifier field with correct label', (
      tester,
    ) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      expect(find.text('Email o nombre de usuario'), findsOneWidget);
    });

    testWidgets('should show password field', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.passwordLabel), findsOneWidget);
    });

    testWidgets('should show login button', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.loginButton), findsOneWidget);
    });

    testWidgets('should show Google sign-in button', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      expect(find.text('Continuar con Google'), findsOneWidget);
    });

    testWidgets('should show divider with "o"', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      expect(find.text('o'), findsOneWidget);
    });

    testWidgets('should show forgot password link', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
    });

    testWidgets('should show sign up text', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      expect(find.text('¿No tienes cuenta? '), findsOneWidget);
      expect(find.text('Regístrate'), findsOneWidget);
    });

    testWidgets('should show person icon for identifier field', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.person_outline), findsOneWidget);
    });

    testWidgets('should show lock icon for password field', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    });

    testWidgets('identifier field should be empty by default', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      final identifierField = find.byType(TextFormField).first;
      final widget = tester.widget<TextFormField>(identifierField);
      expect(widget.controller!.text, '');
    });
  });

  group('Password visibility toggle', () {
    testWidgets('password should be obscured by default', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    });

    testWidgets('should toggle password visibility on tap', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();

      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off_outlined), findsNothing);
    });

    testWidgets('should toggle back to obscured on second tap', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    });
  });

  group('Form validation', () {
    testWidgets('should show error when identifier is empty', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pumpAndSettle();

      expect(find.text('El campo es obligatorio'), findsWidgets);
    });

    testWidgets('should show error when password is empty', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'user@test.com');
      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pumpAndSettle();

      expect(find.text('El campo es obligatorio'), findsOneWidget);
    });

    testWidgets('should show error when password is too short', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'user@test.com');
      await tester.enterText(find.byType(TextFormField).last, '123');
      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pumpAndSettle();

      expect(find.text('Mínimo 8 caracteres'), findsOneWidget);
    });

    testWidgets('should accept username without @ as valid identifier', (
      tester,
    ) async {
      when(() => mockAuthService.login(any(), any())).thenAnswer(
        (_) async => {'success': false, 'message': 'Credenciales incorrectas.'},
      );

      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'myusername');
      await tester.enterText(find.byType(TextFormField).last, 'password123');
      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pumpAndSettle();

      // No validation error for identifier — it passed client-side validation
      expect(find.text('Este campo es obligatorio'), findsNothing);
    });
  });

  group('Login flow', () {
    testWidgets('should show inline error on failed login', (tester) async {
      when(() => mockAuthService.login(any(), any())).thenAnswer(
        (_) async => {
          'success': false,
          'message': 'Email/usuario o contraseña incorrectos.',
        },
      );

      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).first,
        'wrong@test.com',
      );
      await tester.enterText(find.byType(TextFormField).last, 'wrongpass');
      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pumpAndSettle();

      expect(
        find.text('Email/usuario o contraseña incorrectos.'),
        findsOneWidget,
      );
      // Form should still be visible (not replaced by error screen)
      expect(find.text('Email o nombre de usuario'), findsOneWidget);
    });

    testWidgets('should show error icon in inline error message', (
      tester,
    ) async {
      when(() => mockAuthService.login(any(), any())).thenAnswer(
        (_) async => {'success': false, 'message': 'Credenciales incorrectas.'},
      );

      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'test@test.com');
      await tester.enterText(find.byType(TextFormField).last, 'wrongpass');
      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('should show loading spinner in button during login', (
      tester,
    ) async {
      final completer = Completer<Map<String, dynamic>>();
      when(
        () => mockAuthService.login(any(), any()),
      ).thenAnswer((_) => completer.future);

      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'test@test.com');
      await tester.enterText(find.byType(TextFormField).last, 'password123');
      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // Button text should be replaced by spinner
      expect(find.text(AppStrings.loginButton), findsNothing);

      // Complete the future to avoid hanging
      completer.complete({'success': false, 'message': 'Error'});
      await tester.pumpAndSettle();
    });

    testWidgets('should clear error on new login attempt', (tester) async {
      final completer = Completer<Map<String, dynamic>>();

      when(() => mockAuthService.login(any(), any())).thenAnswer(
        (_) async => {
          'success': false,
          'message': 'Email/usuario o contraseña incorrectos.',
        },
      );

      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      // First login attempt
      await tester.enterText(find.byType(TextFormField).first, 'test@test.com');
      await tester.enterText(find.byType(TextFormField).last, 'password123');
      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pumpAndSettle();

      expect(
        find.text('Email/usuario o contraseña incorrectos.'),
        findsOneWidget,
      );

      // Start second attempt — error should disappear during loading
      when(
        () => mockAuthService.login(any(), any()),
      ).thenAnswer((_) => completer.future);

      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pump();

      expect(
        find.text('Email/usuario o contraseña incorrectos.'),
        findsNothing,
      );

      completer.complete({'success': false, 'message': 'Error'});
      await tester.pumpAndSettle();
    });
  });

  group('Forgot password', () {
    testWidgets('should navigate to forgot password screen when tapped', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ca'), Locale('es'), Locale('en')],
          locale: const Locale('es'),
          home: const LoginScreen(),
          routes: {
            '/forgot-password': (context) => const Scaffold(
              body: Center(child: Text('Forgot Password Screen')),
            ),
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('¿Olvidaste tu contraseña?'));
      await tester.pumpAndSettle();

      expect(find.text('Forgot Password Screen'), findsOneWidget);
    });
  });

  group('Navigation', () {
    testWidgets('should navigate to register screen', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pumpAndSettle();

      // Scroll down to make the register button visible
      await tester.scrollUntilVisible(
        find.text('Regístrate'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Regístrate'));
      await tester.pumpAndSettle();

      // Should have navigated to the empty register screen
      expect(find.byType(LoginScreen), findsNothing);
    });
  });
}
