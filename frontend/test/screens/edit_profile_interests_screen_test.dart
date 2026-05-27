import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/screens/edit_profile_interests_screen.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthService extends Mock implements AuthService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

void main() {
  late MockAuthService mockAuthService;
  late MockApiServiceFiltros mockFiltrosService;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    mockAuthService = MockAuthService();
    mockFiltrosService = MockApiServiceFiltros();

    when(() => mockAuthService.getUserGustos()).thenAnswer((_) async => [1]);
    when(() => mockFiltrosService.getCategorias()).thenAnswer(
      (_) async => [
        {'id': 1, 'nombre': 'Música'},
        {'id': 2, 'nombre': 'Teatro'},
      ],
    );
  });

  Widget buildScreen() {
    return MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: EditProfileInterestsScreen(
        authService: mockAuthService,
        filtrosService: mockFiltrosService,
      ),
    );
  }

  testWidgets('loads categories and shows chips', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Intereses'), findsOneWidget);
    expect(find.text('Música'), findsOneWidget);
    expect(find.text('Teatro'), findsOneWidget);
    expect(find.text('Guardar cambios'), findsOneWidget);
  });

  testWidgets('toggles category selection', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('Teatro'));
    await tester.pump();

    expect(find.byType(FilterChip), findsNWidgets(2));
  });

  testWidgets('saves selected interests', (tester) async {
    when(
      () => mockAuthService.updateUserGustos(any()),
    ).thenAnswer((_) async => {'success': true});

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
                  builder: (_) => EditProfileInterestsScreen(
                    authService: mockAuthService,
                    filtrosService: mockFiltrosService,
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

    await tester.tap(find.text('Guardar cambios'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    verify(() => mockAuthService.updateUserGustos(any())).called(1);
  });

  testWidgets('shows error snackbar when load fails', (tester) async {
    when(() => mockAuthService.getUserGustos()).thenThrow(Exception('fail'));

    await tester.pumpWidget(buildScreen());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text('Error al cargar las categorías. Inténtalo de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('shows error snackbar when save fails', (tester) async {
    when(() => mockAuthService.updateUserGustos(any())).thenAnswer(
      (_) async => {'success': false, 'message': 'Error al guardar'},
    );

    await tester.pumpWidget(buildScreen());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('Guardar cambios'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Error al guardar'), findsOneWidget);
  });
}
