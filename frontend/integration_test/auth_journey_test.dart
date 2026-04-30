/// Tests de integración — Journey de autenticación (TC-IT-AUTH-01 a TC-IT-AUTH-11)
///
/// Cubre todos los flujos de autenticación: login, validaciones de registro
/// y logout. Organizado por grupos para una lectura clara del journey.
// ignore_for_file: avoid_print

import 'package:aplec/screens/profile_screen.dart';
import 'package:aplec/screens/register_screen.dart';
import 'package:aplec/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/test_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthService mockAuth;
  late MockSavedEventService mockSaved;
  late MockApiServiceFiltros mockFiltros;

  setUpAll(() async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
    await markOnboardingSeenForTest();
  });

  setUp(() {
    suppressNetworkImageErrors();
    mockAuth = MockAuthService();
    mockSaved = MockSavedEventService();
    mockFiltros = MockApiServiceFiltros();
    stubSavedEvents(mockSaved);
    stubFilteredEvents(mockFiltros, events: testEvents);
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: Login
  // ══════════════════════════════════════════════════════════════════

  group('Login', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-IT-AUTH-01: LoginScreen renderiza campos y botón de acceso
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Equivalence Class válida: pantalla cargada → campos y botón visibles
    testWidgets(
      'TC-IT-AUTH-01: LoginScreen renderiza campos email/usuario, contraseña y botón Ingresar',
      (tester) async {
        setupUnauthenticated(mockAuth);

        await tester.pumpWidget(buildAppFromLogin(mockAuth));
        await tester.pumpAndSettle();

        expect(find.byType(TextFormField), findsAtLeastNWidgets(2));
        expect(find.text(AppStrings.loginButton), findsOneWidget);

        print('TC-IT-AUTH-01 PASSED: campos y botón de login visibles');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-AUTH-02: Login con credenciales incorrectas — error inline
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class inválida
    // Input: credenciales incorrectas → error visible en pantalla (no navega)
    testWidgets(
      'TC-IT-AUTH-02: login con credenciales incorrectas muestra error inline',
      (tester) async {
        setupUnauthenticated(mockAuth);
        when(() => mockAuth.login(any(), any())).thenAnswer(
          (_) async => {
            'success': false,
            'message': 'Email/usuario o contraseña incorrectos.',
          },
        );

        await tester.pumpWidget(buildAppFromLogin(mockAuth));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'wrong@email.com',
        );
        await tester.enterText(find.byType(TextFormField).last, 'wrongpass1');
        await tester.tap(find.text(AppStrings.loginButton));
        await tester.pumpAndSettle();

        expect(find.textContaining('incorrectos'), findsOneWidget);

        print(
          'TC-IT-AUTH-02 PASSED: error de credenciales incorrectas visible',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-AUTH-03: Login exitoso navega a /location_permission
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    // Input: credenciales válidas (mock devuelve testUser) → navegación
    testWidgets(
      'TC-IT-AUTH-03: login exitoso navega a la pantalla de permiso de ubicación',
      (tester) async {
        setupUnauthenticated(mockAuth);
        when(
          () => mockAuth.login(any(), any()),
        ).thenAnswer((_) async => {'success': true, 'user': testUser});

        await tester.pumpWidget(buildAppFromLogin(mockAuth));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'test@aplec.cat',
        );
        await tester.enterText(find.byType(TextFormField).last, 'Password1!');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(AppStrings.loginButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.loginButton));
        await tester.pumpAndSettle();

        expect(find.text('Permiso ubicación'), findsOneWidget);

        print(
          'TC-IT-AUTH-03 PASSED: login exitoso navega a permiso de ubicación',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-AUTH-04: Username sin @ pasa la validación del campo
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    // Input: identificador sin '@' (username) → no falla validación local
    testWidgets(
      'TC-IT-AUTH-04: username sin "@" no genera error de validación de cliente',
      (tester) async {
        setupUnauthenticated(mockAuth);
        when(
          () => mockAuth.login(any(), any()),
        ).thenAnswer((_) async => {'success': true, 'user': testUser});

        await tester.pumpWidget(buildAppFromLogin(mockAuth));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, 'testuser');
        await tester.enterText(find.byType(TextFormField).last, 'Password1!');
        await tester.tap(find.text(AppStrings.loginButton));
        await tester.pumpAndSettle();

        expect(find.textContaining('Email inválido'), findsNothing);
        expect(find.text('Permiso ubicación'), findsOneWidget);

        print(
          'TC-IT-AUTH-04 PASSED: username sin "@" pasa la validación de cliente',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-AUTH-05: Logout navega de vuelta a LoginScreen
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Verifica el flujo completo: ProfileScreen → logout → "/"  (LoginScreen)
    testWidgets(
      'TC-IT-AUTH-05: logout desde ProfileScreen navega a LoginScreen',
      (tester) async {
        setupDefaultAuthMocks(mockAuth);
        when(() => mockAuth.logout()).thenAnswer((_) async => true);

        await tester.pumpWidget(
          buildAppFromMain(
            mockAuth: mockAuth,
            mockSaved: mockSaved,
            mockFiltros: mockFiltros,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Perfil'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Cerrar Sesión'),
          100,
          scrollable: find.descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.tap(find.text('Cerrar Sesión'));
        await tester.pumpAndSettle();

        expect(find.text('Login'), findsOneWidget);

        print(
          'TC-IT-AUTH-05 PASSED: logout navega correctamente a LoginScreen',
        );
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: Registro
  // ══════════════════════════════════════════════════════════════════

  group('Registro', () {
    /// Navega a RegisterScreen desde una pantalla stub con botón.
    Future<void> navigateToRegister(WidgetTester tester) async {
      suppressNetworkImageErrors(); // Llamado aquí para envolver el handler del binding
      setupUnauthenticated(mockAuth);
      await tester.pumpWidget(
        buildScreenWithAuth(
          Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  ),
                  child: const Text('Ir a Registro'),
                ),
              ),
            ),
          ),
          mockAuth,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ir a Registro'));
      await tester.pumpAndSettle();
    }

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-AUTH-06: RegisterScreen muestra todos los campos del formulario
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Equivalence Class válida: pantalla cargada → campos visibles
    testWidgets(
      'TC-IT-AUTH-06: RegisterScreen muestra todos los campos del formulario',
      (tester) async {
        await navigateToRegister(tester);

        expect(find.text('Correo electrónico'), findsOneWidget);
        expect(find.text('Nombre de usuario'), findsOneWidget);
        expect(find.text('Contraseña'), findsOneWidget);
        expect(find.text('Confirmar contraseña'), findsOneWidget);
        expect(find.text('Crear cuenta'), findsOneWidget);

        print(
          'TC-IT-AUTH-06 PASSED: todos los campos visibles en RegisterScreen',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-AUTH-07: Username con menos de 3 caracteres — hint inline
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    // Boundary: longitud 2 < mínimo 3 → hint "Mínimo 3 caracteres"
    testWidgets(
      'TC-IT-AUTH-07: username de 2 chars muestra hint "Mínimo 3 caracteres"',
      (tester) async {
        await navigateToRegister(tester);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nombre de usuario'),
          'ab',
        );
        await tester.pump();

        expect(find.text('Mínimo 3 caracteres'), findsOneWidget);

        print('TC-IT-AUTH-07 PASSED: hint de mínimo caracteres visible');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-AUTH-08: Username con carácter especial — hint inline
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class inválida
    // Input: "a!b" (carácter '!' no permitido) → hint de formato
    testWidgets(
      'TC-IT-AUTH-08: username con carácter especial muestra hint de formato',
      (tester) async {
        await navigateToRegister(tester);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nombre de usuario'),
          'a!b',
        );
        await tester.pump();

        expect(
          find.text('Solo letras, números y guiones bajos'),
          findsOneWidget,
        );

        print(
          'TC-IT-AUTH-08 PASSED: hint de formato visible para carácter inválido',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-AUTH-09: Contraseñas que no coinciden — error en submit
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class inválida
    // Input: password ≠ confirmPassword → "Las contraseñas no coinciden"
    testWidgets('TC-IT-AUTH-09: contraseñas que no coinciden muestran error', (
      tester,
    ) async {
      await navigateToRegister(tester);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'test@aplec.cat');
      await tester.enterText(fields.at(1), 'usuarioTest');
      await tester.enterText(fields.at(2), 'Password1!');
      await tester.enterText(fields.at(3), 'DifferentPass1!');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      // Extra pump to let the Android IME finish dismissing (platform channel,
      // not tracked by Flutter's animation system).
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Crear cuenta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear cuenta'));
      await tester.pumpAndSettle();

      expect(find.textContaining('no coinciden'), findsOneWidget);

      print(
        'TC-IT-AUTH-09 PASSED: error de contraseñas no coincidentes visible',
      );
    });

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-AUTH-10: Indicador de fortaleza muestra "Débil" y "Fuerte"
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    // Verifica que el indicador cambia según la contraseña introducida
    testWidgets(
      'TC-IT-AUTH-10: indicador de fortaleza muestra "Débil" y luego "Fuerte"',
      (tester) async {
        await navigateToRegister(tester);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Contraseña'),
          'abc',
        );
        await tester.pump();

        expect(find.text('Débil'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Contraseña'),
          'Secure1!',
        );
        await tester.pump();

        expect(find.text('Fuerte'), findsOneWidget);

        print(
          'TC-IT-AUTH-10 PASSED: indicador de fortaleza funciona correctamente',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-IT-AUTH-11: Submit con campos vacíos — mensaje de error
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Boundary Value
    // Equivalence Class inválida: todos los campos vacíos → mensaje de error
    testWidgets(
      'TC-IT-AUTH-11: submit con campos vacíos muestra "rellena todos los campos"',
      (tester) async {
        await navigateToRegister(tester);

        await tester.ensureVisible(find.text('Crear cuenta'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Crear cuenta'));
        await tester.pumpAndSettle();

        expect(find.textContaining('rellena todos los campos'), findsOneWidget);

        print('TC-IT-AUTH-11 PASSED: error de campos vacíos visible');
      },
    );
  });
}
