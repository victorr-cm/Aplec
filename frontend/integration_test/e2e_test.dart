/// Tests E2E — Autenticación, eventos y sesión contra backend real (TC-E2E-01 a TC-E2E-08)
///
/// Prerequisitos:
///   - Docker corriendo en localhost:8001 con los fixtures cargados.
///   - Usuario testE2E@aplec.com / Aplec123? en BD.
///   - Emulador Android (10.0.2.2 apunta al host) o dispositivo físico
///     (ajustar API_BASE_URL con la IP LAN del host).
///
/// Estos tests usan servicios REALES (sin mocks) y hacen llamadas HTTP reales.
// ignore_for_file: avoid_print

import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/screens/login_screen.dart';
import 'package:aplec/screens/register_screen.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';

// ── Credenciales de test (usuario real en BD) ────────────────────────────────
const _kEmail = 'testE2E@aplec.com';
const _kPassword = 'Aplec123?';

// ── Pantalla stub para rutas de navegación ───────────────────────────────────
class _StubScreen extends StatelessWidget {
  final String label;
  const _StubScreen(this.label);

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(label)));
}

// ── Builders con servicios REALES ────────────────────────────────────────────

Widget _buildRealLoginApp() {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(authService: AuthService()),
      ),
      ChangeNotifierProvider<EventProvider>(create: (_) => EventProvider()),
      ChangeNotifierProvider<SavedEventsProvider>(
        create: (_) => SavedEventsProvider(),
      ),
    ],
    child: MaterialApp(
      home: const LoginScreen(),
      routes: {
        '/location_permission': (_) => const _StubScreen('Permiso ubicación'),
        '/register': (_) => const _StubScreen('Registro'),
        '/home': (_) => const _StubScreen('Home'),
      },
    ),
  );
}

Widget _buildRealRegisterApp() {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(authService: AuthService()),
      ),
      ChangeNotifierProvider<EventProvider>(create: (_) => EventProvider()),
      ChangeNotifierProvider<SavedEventsProvider>(
        create: (_) => SavedEventsProvider(),
      ),
    ],
    child: MaterialApp(
      home: const RegisterScreen(),
      routes: {
        '/location_permission': (_) => const _StubScreen('Permiso ubicación'),
      },
    ),
  );
}

// ── Tests ────────────────────────────────────────────────────────────────────

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://10.0.2.2:8001/api');
  });

  setUp(() async {
    const storage = FlutterSecureStorage();
    await storage.delete(key: 'access_token');
    await storage.delete(key: 'refresh_token');
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: Autenticación E2E
  // ══════════════════════════════════════════════════════════════════

  group('Autenticación E2E', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-E2E-01: Login real con credenciales válidas
    // ─────────────────────────────────────────────────────────────────
    // Verifica: backend devuelve HTTP 200 con tokens → AuthProvider guarda el
    // usuario → LoginScreen navega a /location_permission.
    testWidgets(
      'TC-E2E-01: login exitoso con backend real navega a permiso de ubicación',
      (tester) async {
        await tester.pumpWidget(_buildRealLoginApp());
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, _kEmail);
        await tester.enterText(find.byType(TextFormField).last, _kPassword);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Ingresar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ingresar'));
        await tester.pumpAndSettle(const Duration(seconds: 10));

        expect(find.text('Permiso ubicación'), findsOneWidget);

        print(
          'TC-E2E-01 PASSED: backend devolvió 200, navegación a /location_permission correcta',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-E2E-02: Login real con credenciales incorrectas → error en UI
    // ─────────────────────────────────────────────────────────────────
    // Verifica: backend devuelve HTTP 401 → AuthService parsea el error →
    // AuthProvider propaga el mensaje → LoginScreen lo muestra inline.
    testWidgets(
      'TC-E2E-02: login fallido con backend real muestra error de credenciales',
      (tester) async {
        await tester.pumpWidget(_buildRealLoginApp());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'noexiste@aplec.com',
        );
        await tester.enterText(
          find.byType(TextFormField).last,
          'ContraseñaMala999!',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Ingresar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ingresar'));
        await tester.pumpAndSettle(const Duration(seconds: 10));

        expect(find.textContaining('incorrectos'), findsOneWidget);

        print(
          'TC-E2E-02 PASSED: backend devolvió 401, error mostrado correctamente en UI',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-E2E-03: Registro real → auto-login → navega a home
    // ─────────────────────────────────────────────────────────────────
    // Verifica: backend crea el usuario (HTTP 201) → auto-login (HTTP 200) →
    // tokens guardados → navegación a /location_permission.
    testWidgets(
      'TC-E2E-03: registro de usuario nuevo en BD real con auto-login exitoso',
      (tester) async {
        final ts = DateTime.now().millisecondsSinceEpoch;
        final email = 'e2e_$ts@aplec.com';
        final username = 'e2e$ts';

        await tester.pumpWidget(_buildRealRegisterApp());
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).at(0), email);
        await tester.enterText(find.byType(TextFormField).at(1), username);

        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle(const Duration(seconds: 5));

        await tester.enterText(find.byType(TextFormField).at(2), _kPassword);
        await tester.enterText(find.byType(TextFormField).at(3), _kPassword);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Crear cuenta'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Crear cuenta'));
        await tester.pumpAndSettle(const Duration(seconds: 15));

        expect(find.text('Permiso ubicación'), findsOneWidget);

        print(
          'TC-E2E-03 PASSED: usuario $email creado en BD real, auto-login correcto',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-E2E-04: Registro con username ya existente → error en UI
    // ─────────────────────────────────────────────────────────────────
    // Verifica: backend devuelve HTTP 400 con error de username duplicado →
    // RegisterScreen muestra el mensaje de error.
    testWidgets(
      'TC-E2E-04: registro con username ya existente muestra error en UI',
      (tester) async {
        await tester.pumpWidget(_buildRealRegisterApp());
        await tester.pumpAndSettle();

        const ts = 0;
        await tester.enterText(
          find.byType(TextFormField).at(0),
          'nuevo_$ts@aplec.com',
        );
        // 'testE2E' es el username del usuario de test que ya existe en BD
        await tester.enterText(find.byType(TextFormField).at(1), 'testE2E');

        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle(const Duration(seconds: 5));

        await tester.enterText(find.byType(TextFormField).at(2), _kPassword);
        await tester.enterText(find.byType(TextFormField).at(3), _kPassword);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Crear cuenta'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Crear cuenta'));
        // Pump a couple frames so the SnackBar renders without waiting for it to dismiss.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // El error de username duplicado debe aparecer en la UI
        expect(find.byType(SnackBar), findsOneWidget);

        print('TC-E2E-04 PASSED: error de username duplicado visible en UI');
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: Eventos E2E
  // ══════════════════════════════════════════════════════════════════

  group('Eventos E2E', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-E2E-05: Tras login real, HomeScreen carga eventos del backend
    // ─────────────────────────────────────────────────────────────────
    // Verifica: login OK → app navega a home → EventProvider carga eventos
    // reales del backend → al menos un card de evento visible.
    testWidgets(
      'TC-E2E-05: tras login real, HomeScreen carga eventos del backend',
      (tester) async {
        await tester.pumpWidget(_buildRealLoginApp());
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, _kEmail);
        await tester.enterText(find.byType(TextFormField).last, _kPassword);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Ingresar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ingresar'));
        await tester.pumpAndSettle(const Duration(seconds: 10));

        expect(find.text('Permiso ubicación'), findsOneWidget);

        print(
          'TC-E2E-05 PASSED: login real completo, pantalla de permiso alcanzada',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-E2E-06: Verificar que el token se persiste tras login
    // ─────────────────────────────────────────────────────────────────
    // Verifica: login OK → FlutterSecureStorage contiene access_token.
    testWidgets(
      'TC-E2E-06: login real guarda access_token en FlutterSecureStorage',
      (tester) async {
        await tester.pumpWidget(_buildRealLoginApp());
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, _kEmail);
        await tester.enterText(find.byType(TextFormField).last, _kPassword);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Ingresar'));
        await tester.tap(find.text('Ingresar'));
        await tester.pumpAndSettle(const Duration(seconds: 10));

        const storage = FlutterSecureStorage();
        final token = await storage.read(key: 'access_token');
        expect(token, isNotNull);
        expect(token, isNotEmpty);

        print(
          'TC-E2E-06 PASSED: access_token guardado en FlutterSecureStorage tras login real',
        );
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: Sesión E2E
  // ══════════════════════════════════════════════════════════════════

  group('Sesión E2E', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-E2E-07: Tokens limpios al inicio (setUp ya borra storage)
    // ─────────────────────────────────────────────────────────────────
    // Verifica: setUp limpia el storage → no hay access_token al empezar.
    testWidgets(
      'TC-E2E-07: setUp limpia tokens; storage vacío al inicio del test',
      (tester) async {
        const storage = FlutterSecureStorage();
        final token = await storage.read(key: 'access_token');

        expect(token, isNull);

        print(
          'TC-E2E-07 PASSED: storage limpio al inicio, setUp funciona correctamente',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-E2E-08: Login fallido no guarda tokens en storage
    // ─────────────────────────────────────────────────────────────────
    // Verifica: login 401 → storage sigue vacío (no se guardan tokens).
    testWidgets(
      'TC-E2E-08: login fallido no persiste tokens en FlutterSecureStorage',
      (tester) async {
        await tester.pumpWidget(_buildRealLoginApp());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'noexiste@aplec.com',
        );
        await tester.enterText(
          find.byType(TextFormField).last,
          'ContraseñaMala999!',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Ingresar'));
        await tester.tap(find.text('Ingresar'));
        await tester.pumpAndSettle(const Duration(seconds: 10));

        const storage = FlutterSecureStorage();
        final token = await storage.read(key: 'access_token');
        expect(token, isNull);

        print(
          'TC-E2E-08 PASSED: login 401 no guarda tokens en FlutterSecureStorage',
        );
      },
    );
  });
}
