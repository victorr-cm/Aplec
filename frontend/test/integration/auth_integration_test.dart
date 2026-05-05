/// Tests de integración de componentes — AuthService ↔ AuthProvider
/// (TC-INT-AUTH-01 a TC-INT-AUTH-12)
///
/// Estrategia: usar implementaciones REALES de AuthService y AuthProvider,
/// mockeando únicamente ApiService. Esto contrasta con:
///   - unit tests (mock AuthService + real AuthProvider)
///   - integration_test/ (mock AuthService completo)
///
/// Propósito: detectar fallos de interfaz entre capas — por ejemplo, que
/// AuthService parsea el JSON correcto, que el Provider actualiza el estado
/// adecuadamente según la respuesta del servicio, o que el URL de logout
/// lleva el token de refresco en el body.
// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aplec/models/user_model.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
  late MockApiService mockApi;
  late AuthService authService;
  late AuthProvider authProvider;

  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    mockApi = MockApiService();
    // Stub getCurrentUser (llamado en AuthProvider constructor vía checkAuthStatus)
    when(() => mockApi.getToken()).thenAnswer((_) async => null);

    authService = AuthService(apiService: mockApi);
    authProvider = AuthProvider(authService: authService);
  });

  // ─── Helpers ──────────────────────────────────────────────────────────────

  void stubLoginSuccess({
    String email = 'test@aplec.cat',
    String username = 'testuser',
  }) {
    when(
      () =>
          mockApi.post(any(), any(), requiresAuth: any(named: 'requiresAuth')),
    ).thenAnswer(
      (_) async => http.Response(
        jsonEncode({
          'access': 'acc_tok',
          'refresh': 'ref_tok',
          'user': {'id': 1, 'email': email, 'username': username},
        }),
        200,
      ),
    );
    when(
      () => mockApi.saveTokens(
        access: any(named: 'access'),
        refresh: any(named: 'refresh'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockApi.getToken()).thenAnswer((_) async => 'acc_tok');
    when(
      () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
    ).thenAnswer(
      (_) async => http.Response(
        jsonEncode({'id': 1, 'email': email, 'username': username}),
        200,
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // Grupo: Login — data format y estado del Provider
  // ══════════════════════════════════════════════════════════════════

  group('Login — data format y estado del Provider', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-01: HTTP 200 → UserModel correcto, Provider autenticado
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    // Verifica: AuthService parsea la respuesta HTTP real del backend,
    // AuthProvider actualiza el estado (isAuthenticated, currentUser).
    test(
      'TC-INT-AUTH-01: HTTP 200 → UserModel correcto y Provider autenticado',
      () async {
        stubLoginSuccess();

        final result = await authProvider.login('test@aplec.cat', 'Password1!');

        expect(result, true);
        expect(authProvider.isAuthenticated, true);
        expect(authProvider.currentUser, isNotNull);
        expect(authProvider.currentUser!.email, 'test@aplec.cat');
        expect(authProvider.currentUser!.username, 'testuser');
        expect(authProvider.error, isNull);

        print(
          'TC-INT-AUTH-01 PASSED: HTTP 200 → UserModel correcto, Provider autenticado',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-02: HTTP 401 → error "incorrectos" en Provider
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class inválida
    // Verifica: AuthService parsea 401 y devuelve mensaje español,
    // AuthProvider propaga el error sin autenticar.
    test(
      'TC-INT-AUTH-02: HTTP 401 → error "incorrectos" propagado al Provider',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode({'detail': 'Credenciales incorrectas.'}),
            401,
          ),
        );

        final result = await authProvider.login('bad@email.com', 'wrongpass');

        expect(result, false);
        expect(authProvider.isAuthenticated, false);
        expect(authProvider.error, contains('incorrectos'));

        print(
          'TC-INT-AUTH-02 PASSED: HTTP 401 → mensaje "incorrectos" en Provider',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-03: SocketException → error "Sin conexión" en Provider
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class inválida (red)
    test(
      'TC-INT-AUTH-03: SocketException → "Sin conexión" en Provider',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenThrow(const SocketException('No connection'));

        final result = await authProvider.login('test@aplec.cat', 'pass');

        expect(result, false);
        expect(authProvider.error, contains('Sin conexión'));

        print(
          'TC-INT-AUTH-03 PASSED: SocketException → "Sin conexión" en Provider',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-04: TimeoutException → error "El servidor" en Provider
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class inválida (timeout)
    test(
      'TC-INT-AUTH-04: TimeoutException → "El servidor" en Provider',
      () async {
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenThrow(TimeoutException('timeout'));

        final result = await authProvider.login('test@aplec.cat', 'pass');

        expect(result, false);
        expect(authProvider.error, contains('El servidor'));

        print(
          'TC-INT-AUTH-04 PASSED: TimeoutException → "El servidor" en Provider',
        );
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: Estado del Provider (state machine)
  // ══════════════════════════════════════════════════════════════════

  group('Estado del Provider (state machine)', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-05: isLoading=true durante login, isLoading=false al terminar
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    test(
      'TC-INT-AUTH-05: isLoading=true durante la llamada, false al terminar',
      () async {
        final completer = Completer<http.Response>();
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) => completer.future);

        final loginFuture = authProvider.login('test@aplec.cat', 'pass');

        // Inmediatamente después de llamar, isLoading debería ser true
        expect(authProvider.isLoading, true);

        // Completar con un 401 para terminar limpio
        completer.complete(
          http.Response(
            jsonEncode({'detail': 'Credenciales incorrectas.'}),
            401,
          ),
        );
        await loginFuture;

        expect(authProvider.isLoading, false);

        print(
          'TC-INT-AUTH-05 PASSED: isLoading=true durante login, false al terminar',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-06: Login exitoso → isAuthenticated=true, currentUser != null
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Black-box
    test(
      'TC-INT-AUTH-06: login exitoso → isAuthenticated=true, currentUser!=null',
      () async {
        stubLoginSuccess();

        await authProvider.login('test@aplec.cat', 'Password1!');

        expect(authProvider.isAuthenticated, true);
        expect(authProvider.currentUser, isA<UserModel>());
        expect(authProvider.isLoading, false);
        expect(authProvider.error, isNull);

        print(
          'TC-INT-AUTH-06 PASSED: estado del Provider correcto tras login exitoso',
        );
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: Registro — data format
  // ══════════════════════════════════════════════════════════════════

  group('Registro — data format', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-07: HTTP 201 → auto-login exitoso → Provider autenticado
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Equivalence Class válida
    // Verifica: register 201 → AuthService llama a login → AuthProvider
    // queda autenticado con el usuario creado.
    test(
      'TC-INT-AUTH-07: HTTP 201 → auto-login exitoso → Provider autenticado',
      () async {
        stubLoginSuccess();
        when(
          () => mockApi.post('/auth/register/', any(), requiresAuth: false),
        ).thenAnswer((_) async => http.Response('', 201));

        final result = await authProvider.register(
          'new@aplec.cat',
          'newuser',
          'SecurePass1!',
          'SecurePass1!',
        );

        expect(result, true);
        expect(authProvider.isAuthenticated, true);
        expect(authProvider.error, isNull);

        print(
          'TC-INT-AUTH-07 PASSED: register 201 → auto-login → Provider autenticado',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-08: HTTP 400 "contraseña común" → traducción española
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Interface Contract
    // Verifica: AuthService traduce mensajes de error en inglés del backend
    // al español antes de propagarlos al AuthProvider.
    test(
      'TC-INT-AUTH-08: HTTP 400 "too common" → mensaje español en Provider',
      () async {
        when(
          () => mockApi.post('/auth/register/', any(), requiresAuth: false),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode({
              'password': ['This password is too common.'],
            }),
            400,
          ),
        );

        final result = await authProvider.register(
          'new@aplec.cat',
          'newuser',
          'password',
          'password',
        );

        expect(result, false);
        expect(authProvider.error, 'La contraseña es demasiado común.');

        print(
          'TC-INT-AUTH-08 PASSED: "too common" traducido a español correctamente',
        );
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════
  // Grupo: Logout y ciclo de vida del token
  // ══════════════════════════════════════════════════════════════════

  group('Logout — ciclo de vida del token', () {
    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-09: logout() llama a POST /auth/logout/ con refresh_token
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Interface Contract
    // Verifica: AuthService.logout() envía el refresh_token en el body
    // al endpoint /auth/logout/ (contrato con el backend).
    test(
      'TC-INT-AUTH-09: logout() llama a POST /auth/logout/ con refresh_token en body',
      () async {
        when(
          () => mockApi.getRefreshToken(),
        ).thenAnswer((_) async => 'my_refresh_token');
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response('', 200));
        when(() => mockApi.clearTokens()).thenAnswer((_) async {});

        await authService.logout();

        verify(
          () => mockApi.post('/auth/logout/', {
            'refresh': 'my_refresh_token',
          }, requiresAuth: true),
        ).called(1);

        print(
          'TC-INT-AUTH-09 PASSED: logout() llama a /auth/logout/ con refresh_token',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-10: logout() llama a clearTokens() al final
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Interface Contract
    test(
      'TC-INT-AUTH-10: logout() siempre llama a clearTokens() al final',
      () async {
        when(
          () => mockApi.getRefreshToken(),
        ).thenAnswer((_) async => 'ref_tok');
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response('', 200));
        when(() => mockApi.clearTokens()).thenAnswer((_) async {});

        await authService.logout();

        verify(() => mockApi.clearTokens()).called(1);

        print('TC-INT-AUTH-10 PASSED: clearTokens() llamado tras logout');
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-11: clearTokens() llamado incluso si el POST falla
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Interface Contract (robustez)
    // Verifica: logout() limpia tokens localmente incluso si el servidor
    // responde con error (garantía de sesión cerrada local).
    test(
      'TC-INT-AUTH-11: clearTokens() llamado incluso si POST /auth/logout/ falla',
      () async {
        when(
          () => mockApi.getRefreshToken(),
        ).thenAnswer((_) async => 'ref_tok');
        when(
          () => mockApi.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenThrow(const SocketException('No connection'));
        when(() => mockApi.clearTokens()).thenAnswer((_) async {});

        await authService.logout();

        verify(() => mockApi.clearTokens()).called(1);

        print(
          'TC-INT-AUTH-11 PASSED: clearTokens() llamado incluso con error en servidor',
        );
      },
    );

    // ─────────────────────────────────────────────────────────────────
    // TC-INT-AUTH-12: checkUsername() → URL contiene '?username=X'
    // ─────────────────────────────────────────────────────────────────
    // Tipo: Integration Test — Interface Contract (URL format)
    // Verifica: AuthService.checkUsername() construye el URL correcto para
    // la llamada al backend (formato de query string).
    test(
      'TC-INT-AUTH-12: checkUsername("testuser") → GET con URL ?username=testuser',
      () async {
        when(
          () => mockApi.get(any(), requiresAuth: any(named: 'requiresAuth')),
        ).thenAnswer(
          (_) async => http.Response(jsonEncode({'available': true}), 200),
        );

        await authService.checkUsername('testuser');

        verify(
          () => mockApi.get(
            '/auth/check-username/?username=testuser',
            requiresAuth: false,
          ),
        ).called(1);

        print(
          'TC-INT-AUTH-12 PASSED: URL de checkUsername contiene "?username=testuser"',
        );
      },
    );
  });
}
