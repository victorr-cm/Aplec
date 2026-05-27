import 'dart:convert';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/user_model.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/screens/edit_profile_location_screen.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:aplec/services/geocoding_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

class MockAuthService extends Mock implements AuthService {}

class MockHttpClient extends Mock implements http.Client {}

void main() {
  late MockAuthService mockAuthService;
  late MockHttpClient mockHttpClient;
  late GeocodingService geocodingService;

  setUpAll(() {
    registerFallbackValue(Uri.parse('http://localhost'));
    registerFallbackValue(<String, String>{});
  });

  setUp(() {
    mockAuthService = MockAuthService();
    mockHttpClient = MockHttpClient();
    geocodingService = GeocodingService(client: mockHttpClient);

    when(() => mockAuthService.getCurrentUser()).thenAnswer(
      (_) async => UserModel(
        id: 1,
        email: 'user@test.com',
        username: 'testuser',
        locationText: 'Barcelona',
        locationLat: 41.3851,
        locationLon: 2.1734,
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
        home: EditProfileLocationScreen(geocodingService: geocodingService),
      ),
    );
  }

  testWidgets('shows map and address search field', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    expect(find.text('Ubicación'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text('Guardar cambios'), findsOneWidget);
  });

  testWidgets('shows search results after typing address', (tester) async {
    when(
      () => mockHttpClient.get(any(), headers: any(named: 'headers')),
    ).thenAnswer(
      (_) async => http.Response(
        jsonEncode([
          {
            'lat': '41.3851',
            'lon': '2.1734',
            'display_name': 'La Rambla, Barcelona',
            'address': {'city': 'Barcelona', 'road': 'La Rambla'},
          },
        ]),
        200,
      ),
    );

    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Rambla');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.textContaining('Barcelona'), findsWidgets);
  });

  testWidgets('saves location via auth provider', (tester) async {
    when(
      () => mockAuthService.updateProfile(any()),
    ).thenAnswer((_) async => {'success': true});
    when(() => mockAuthService.getCurrentUser()).thenAnswer(
      (_) async => UserModel(
        id: 1,
        email: 'user@test.com',
        username: 'testuser',
        locationText: 'Nueva dirección',
        locationLat: 41.39,
        locationLon: 2.17,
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
                    child: EditProfileLocationScreen(
                      geocodingService: geocodingService,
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

    await tester.enterText(find.byType(TextField), 'Nueva dirección');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    verify(() => mockAuthService.updateProfile(any())).called(1);
  });
}
