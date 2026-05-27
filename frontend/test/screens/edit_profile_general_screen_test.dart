import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/user_model.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/screens/edit_profile_general_screen.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockAuthService mockAuthService;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    mockAuthService = MockAuthService();
    when(() => mockAuthService.getCurrentUser()).thenAnswer(
      (_) async => UserModel(
        id: 1,
        email: 'user@test.com',
        username: 'testuser',
        bio: 'Mi bio',
      ),
    );
  });

  Widget buildScreen() {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(authService: mockAuthService),
      child: MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: EditProfileGeneralScreen(authService: mockAuthService),
      ),
    );
  }

  testWidgets('shows profile form fields', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    expect(find.text('General'), findsOneWidget);
    expect(find.text('Nombre de usuario'), findsOneWidget);
    expect(find.text('Biografía'), findsOneWidget);
    expect(find.text('Fecha de nacimiento'), findsOneWidget);
    expect(find.text('Guardar cambios'), findsOneWidget);
  });

  testWidgets('validates short username on save', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'ab');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect(find.text('Mínimo 3 caracteres.'), findsOneWidget);
  });

  testWidgets('saves profile successfully', (tester) async {
    when(
      () => mockAuthService.checkUsername(any()),
    ).thenAnswer((_) async => true);
    when(
      () => mockAuthService.updateProfile(any()),
    ).thenAnswer((_) async => {'success': true});
    when(() => mockAuthService.getCurrentUser()).thenAnswer(
      (_) async => UserModel(
        id: 1,
        email: 'user@test.com',
        username: 'newname',
        bio: 'Nueva bio',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => ChangeNotifierProvider(
                    create: (_) => AuthProvider(authService: mockAuthService),
                    child: EditProfileGeneralScreen(
                      authService: mockAuthService,
                    ),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'newname');
    await tester.enterText(find.byType(TextFormField).at(1), 'Nueva bio');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    verify(() => mockAuthService.updateProfile(any())).called(1);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('shows error when username is taken', (tester) async {
    when(
      () => mockAuthService.checkUsername('taken'),
    ).thenAnswer((_) async => false);

    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'taken');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Este nombre de usuario ya está en uso.'), findsOneWidget);
  });

  testWidgets('shows error snackbar when save fails', (tester) async {
    when(
      () => mockAuthService.checkUsername(any()),
    ).thenAnswer((_) async => true);
    when(
      () => mockAuthService.updateProfile(any()),
    ).thenAnswer((_) async => {'success': false, 'message': 'Error de red'});

    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'validname');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Error de red'), findsOneWidget);
  });

  testWidgets('opens birth date picker', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fecha de nacimiento'));
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerDialog), findsOneWidget);
  });
}
