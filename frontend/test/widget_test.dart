// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/main.dart';
import 'package:aplec/utils/constants.dart';
import 'package:aplec/screens/login_screen.dart';

void main() {
  testWidgets('Login screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const AplecApp());

    // Verify that the login screen elements are present
    // We check for "Ingresar" (the login button text)
    expect(find.text(AppStrings.loginButton), findsOneWidget);

    // Check for email label
    expect(find.text(AppStrings.emailLabel), findsOneWidget);
  });
}
