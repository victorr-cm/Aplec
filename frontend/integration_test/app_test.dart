/// Integration tests para L'APLEC (Flutter)
///
/// Estos tests se ejecutan en un dispositivo/emulador real usando:
///   flutter test integration_test/app_test.dart
///
/// Cubren los flujos principales de la interfaz de usuario verificando
/// la interacción entre componentes (LoginScreen ↔ AuthProvider ↔ navegación).
///
/// Enfoque: Bottom-up integration — los componentes de bajo nivel (AuthService,
/// ApiService) ya están verificados por unit tests; aquí se prueba cómo se
/// integran con la capa de UI.
///
/// Técnica de testing: Black-box — los tests se derivan de la especificación
/// funcional (qué debe hacer la pantalla) sin conocer la implementación interna.

// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:aplec/screens/login_screen.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:aplec/utils/constants.dart';

class MockAuthService extends Mock implements AuthService {}

class _StubScreen extends StatelessWidget {
  final String label;
  const _StubScreen(this.label);
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(label)));
}

Widget _buildApp(MockAuthService mockAuth) {
  return ChangeNotifierProvider<AuthProvider>(
    create: (_) => AuthProvider(authService: mockAuth),
    child: MaterialApp(
      home: const LoginScreen(),
      routes: {
        '/register': (_) => const _StubScreen('Registro'),
        '/location_permission': (_) => const _StubScreen('Permiso ubicación'),
        '/main': (_) => const _StubScreen('Pantalla principal'),
      },
    ),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthService mockAuth;

  setUpAll(() async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  setUp(() {
    mockAuth = MockAuthService();
    when(() => mockAuth.getCurrentUser()).thenAnswer((_) async => null);
  });

  // ─────────────────────────────────────────────────────────────────
  // TC-IT-01: Login screen renderiza todos sus elementos
  // ─────────────────────────────────────────────────────────────────
  // Tipo: Integration Test — Black-box
  // Equivalence Class válida: pantalla cargada sin usuario autenticado
  testWidgets(
    'TC-IT-01: LoginScreen muestra todos los elementos de la interfaz',
    (tester) async {
      await tester.pumpWidget(_buildApp(mockAuth));
      await tester.pumpAndSettle();

      // Campos de entrada
      expect(find.text('Email o nombre de usuario'), findsOneWidget);
      expect(find.text(AppStrings.passwordLabel), findsOneWidget);

      // Botón de login
      expect(find.text(AppStrings.loginButton), findsOneWidget);

      // Botón de Google
      expect(find.text('Continuar con Google'), findsOneWidget);

      // Enlace de registro
      expect(find.text('Regístrate'), findsOneWidget);

      print('TC-IT-01 PASSED: LoginScreen muestra todos sus elementos');
    },
  );

  // ─────────────────────────────────────────────────────────────────
  // TC-IT-02: Validación de formulario — campos vacíos
  // ─────────────────────────────────────────────────────────────────
  // Tipo: Integration Test — Black-box
  // Boundary Value: input vacío → debe mostrar error de validación
  testWidgets(
    'TC-IT-02: submit con campos vacíos muestra mensajes de error de validación',
    (tester) async {
      await tester.pumpWidget(_buildApp(mockAuth));
      await tester.pumpAndSettle();

      // Tap en el botón de login sin rellenar nada
      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pumpAndSettle();

      // El formulario debe mostrar errores de validación
      expect(find.text('El campo es obligatorio'), findsWidgets);

      print('TC-IT-02 PASSED: Validación muestra errores con campos vacíos');
    },
  );

  // ─────────────────────────────────────────────────────────────────
  // TC-IT-03: Validación de contraseña — demasiado corta
  // ─────────────────────────────────────────────────────────────────
  // Tipo: Integration Test — Black-box
  // Boundary Value: password con < 8 caracteres → error específico
  testWidgets(
    'TC-IT-03: contraseña menor de 8 caracteres muestra error de longitud',
    (tester) async {
      await tester.pumpWidget(_buildApp(mockAuth));
      await tester.pumpAndSettle();

      // Rellenar usuario
      await tester.enterText(
        find.byType(TextFormField).first,
        'usuario@aplec.cat',
      );

      // Contraseña demasiado corta (Boundary: 7 caracteres < mínimo de 8)
      await tester.enterText(find.byType(TextFormField).last, '1234567');

      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pumpAndSettle();

      expect(find.textContaining('caracteres'), findsOneWidget);

      print('TC-IT-03 PASSED: Contraseña corta muestra error de longitud');
    },
  );

  // ─────────────────────────────────────────────────────────────────
  // TC-IT-04: Toggle de visibilidad de contraseña
  // ─────────────────────────────────────────────────────────────────
  // Tipo: Integration Test — Interacción entre widget de campo y su icono
  // Verifica que LoginScreen (UI) y su estado interno interactúan correctamente
  testWidgets(
    'TC-IT-04: el toggle de visibilidad alterna el estado del campo contraseña',
    (tester) async {
      await tester.pumpWidget(_buildApp(mockAuth));
      await tester.pumpAndSettle();

      // Por defecto la contraseña está oculta (obscureText = true)
      final passwordField = tester.widget<EditableText>(
        find.descendant(
          of: find.byType(TextFormField).last,
          matching: find.byType(EditableText),
        ),
      );
      expect(passwordField.obscureText, isTrue);

      // Tap en el icono de visibilidad
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pumpAndSettle();

      // Ahora la contraseña debe estar visible
      final passwordFieldAfter = tester.widget<EditableText>(
        find.descendant(
          of: find.byType(TextFormField).last,
          matching: find.byType(EditableText),
        ),
      );
      expect(passwordFieldAfter.obscureText, isFalse);

      print('TC-IT-04 PASSED: Toggle visibilidad funciona correctamente');
    },
  );

  // ─────────────────────────────────────────────────────────────────
  // TC-IT-05: Navegación a pantalla de registro
  // ─────────────────────────────────────────────────────────────────
  // Tipo: Integration Test — Verifica integración de LoginScreen con el router
  testWidgets(
    'TC-IT-05: tap en "Regístrate" navega a la pantalla de registro',
    (tester) async {
      await tester.pumpWidget(_buildApp(mockAuth));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Regístrate'));
      await tester.pumpAndSettle();

      // Verifica que se ha navegado a la pantalla stub de registro
      expect(find.text('Registro'), findsOneWidget);

      print('TC-IT-05 PASSED: Navegación a registro funciona correctamente');
    },
  );
}
