import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/user_model.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/screens/change_password_screen.dart';
import 'package:aplec/screens/edit_profile_general_screen.dart';
import 'package:aplec/screens/edit_profile_interests_screen.dart';
import 'package:aplec/screens/edit_profile_location_screen.dart';
import 'package:aplec/screens/edit_profile_screen.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockAuthService mockAuthService;
  final testUser = UserModel(
    id: 1,
    email: 'user@test.com',
    username: 'testuser',
    avatar: null,
  );

  setUp(() {
    mockAuthService = MockAuthService();
    when(
      () => mockAuthService.getCurrentUser(),
    ).thenAnswer((_) async => testUser);
  });

  Widget buildScreen() {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(authService: mockAuthService),
      child: MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const EditProfileScreen(),
      ),
    );
  }

  testWidgets('shows avatar header and settings sections', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    expect(find.text('Editar perfil'), findsOneWidget);
    expect(find.text('testuser'), findsOneWidget);
    expect(find.text('General'), findsOneWidget);
    expect(find.text('Ubicación'), findsOneWidget);
    expect(find.text('Seguridad'), findsOneWidget);
    expect(find.text('Intereses'), findsOneWidget);
  });

  testWidgets('opens avatar source bottom sheet', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.camera_alt));
    await tester.pumpAndSettle();

    expect(find.text('Foto de perfil'), findsOneWidget);
    expect(find.text('Cámara'), findsOneWidget);
    expect(find.text('Galería'), findsOneWidget);
  });

  testWidgets('navigates to general section', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.tap(find.text('General'));
    await tester.pumpAndSettle();

    expect(find.byType(EditProfileGeneralScreen), findsOneWidget);
  });

  testWidgets('navigates to location section', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ubicación'));
    await tester.pumpAndSettle();

    expect(find.byType(EditProfileLocationScreen), findsOneWidget);
  });

  testWidgets('navigates to security section', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Seguridad'));
    await tester.pumpAndSettle();

    expect(find.byType(ChangePasswordScreen), findsOneWidget);
  });

  testWidgets('navigates to interests section', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Intereses'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(EditProfileInterestsScreen), findsOneWidget);
  });
}
