import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/main.dart';
import 'package:aplec/utils/constants.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/services/auth_service.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  testWidgets('Login screen smoke test', (WidgetTester tester) async {
    final mockAuthService = MockAuthService();
    when(() => mockAuthService.getCurrentUser()).thenAnswer((_) async => null);

    // Build our app wrapped with the required provider
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(authService: mockAuthService),
        child: const AplecApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify that the login screen elements are present
    expect(find.text(AppStrings.loginButton), findsOneWidget);

    // Check for email label
    expect(find.text(AppStrings.emailLabel), findsOneWidget);
  });
}
