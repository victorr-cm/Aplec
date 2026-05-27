import 'dart:async';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/user_model.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/screens/register_screen.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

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
    when(
      () => mockAuthService.checkUsername(any()),
    ).thenAnswer((_) async => true);
  });

  void largeViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> tapRegisterButton(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Crear cuenta'));
    await tester.tap(find.text('Crear cuenta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Widget buildRegisterScreen() {
    return ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(authService: mockAuthService),
      child: MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RegisterScreen(authService: mockAuthService),
        routes: {'/location_permission': (_) => const _EmptyScreen()},
      ),
    );
  }

  Future<void> fillValidForm(WidgetTester tester) async {
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'user@test.com');
    await tester.enterText(fields.at(1), 'validuser');
    await tester.enterText(fields.at(2), 'Password1!');
    await tester.enterText(fields.at(3), 'Password1!');
  }

  group('RegisterScreen UI', () {
    testWidgets('shows registration form fields', (tester) async {
      await tester.pumpWidget(buildRegisterScreen());
      await tester.pumpAndSettle();

      expect(find.text('Registrarse'), findsOneWidget);
      expect(find.text('Crea una cuenta para empezar.'), findsOneWidget);
      expect(find.text('Crear cuenta'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(4));
    });

    testWidgets('shows password strength indicator when typing', (
      tester,
    ) async {
      await tester.pumpWidget(buildRegisterScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(2), 'Password1!');
      await tester.pump();

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });
  });

  group('RegisterScreen validation', () {
    testWidgets('shows error when username is too short', (tester) async {
      largeViewport(tester);
      await tester.pumpWidget(buildRegisterScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'a@b.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'ab');
      await tester.enterText(find.byType(TextFormField).at(2), 'Password1!');
      await tester.enterText(find.byType(TextFormField).at(3), 'Password1!');
      await tapRegisterButton(tester);

      expect(
        find.text('El nombre de usuario debe tener al menos 3 caracteres.'),
        findsOneWidget,
      );
    });

    testWidgets('shows error when passwords do not match', (tester) async {
      largeViewport(tester);
      await tester.pumpWidget(buildRegisterScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'a@b.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'validuser');
      await tester.enterText(find.byType(TextFormField).at(2), 'Password1!');
      await tester.enterText(find.byType(TextFormField).at(3), 'OtherPass1!');
      await tapRegisterButton(tester);

      expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
    });

    testWidgets('shows error when password is too short', (tester) async {
      largeViewport(tester);
      await tester.pumpWidget(buildRegisterScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'a@b.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'validuser');
      await tester.enterText(find.byType(TextFormField).at(2), 'short');
      await tester.enterText(find.byType(TextFormField).at(3), 'short');
      await tapRegisterButton(tester);

      expect(
        find.text('La contraseña debe tener al menos 8 caracteres.'),
        findsOneWidget,
      );
    });
  });

  group('RegisterScreen username check', () {
    testWidgets('shows available icon after debounced check', (tester) async {
      when(
        () => mockAuthService.checkUsername('freeuser'),
      ).thenAnswer((_) async => true);

      await tester.pumpWidget(buildRegisterScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(1), 'freeuser');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });

    testWidgets('shows taken icon when username is unavailable', (
      tester,
    ) async {
      when(
        () => mockAuthService.checkUsername('takenuser'),
      ).thenAnswer((_) async => false);

      await tester.pumpWidget(buildRegisterScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(1), 'takenuser');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.cancel), findsOneWidget);
    });
  });

  group('RegisterScreen flow', () {
    testWidgets('navigates to location permission on successful register', (
      tester,
    ) async {
      largeViewport(tester);
      when(
        () => mockAuthService.register(any(), any(), any(), any()),
      ).thenAnswer(
        (_) async => {
          'success': true,
          'user': UserModel(id: 1, email: 'user@test.com', username: 'valid'),
        },
      );
      when(() => mockAuthService.getCurrentUser()).thenAnswer(
        (_) async =>
            UserModel(id: 1, email: 'user@test.com', username: 'valid'),
      );

      await tester.pumpWidget(buildRegisterScreen());
      await tester.pumpAndSettle();

      await fillValidForm(tester);
      await tapRegisterButton(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(RegisterScreen), findsNothing);
    });

    testWidgets('shows snackbar when register fails', (tester) async {
      largeViewport(tester);
      when(
        () => mockAuthService.register(any(), any(), any(), any()),
      ).thenAnswer(
        (_) async => {
          'success': false,
          'message': 'Este email ya está registrado.',
        },
      );

      await tester.pumpWidget(buildRegisterScreen());
      await tester.pumpAndSettle();

      await fillValidForm(tester);
      await tapRegisterButton(tester);

      expect(find.text('Este email ya está registrado.'), findsOneWidget);
    });

    testWidgets('shows loading spinner while registering', (tester) async {
      largeViewport(tester);
      final completer = Completer<Map<String, dynamic>>();
      when(
        () => mockAuthService.register(any(), any(), any(), any()),
      ).thenAnswer((_) => completer.future);

      await tester.pumpWidget(buildRegisterScreen());
      await tester.pumpAndSettle();

      await fillValidForm(tester);
      await tapRegisterButton(tester);

      expect(find.text('Crear cuenta'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsWidgets);

      completer.complete({'success': false, 'message': 'Error'});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    });
  });
}
