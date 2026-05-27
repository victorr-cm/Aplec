import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:aplec/services/auth_service.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/models/user_model.dart';

class MockApiService extends Mock implements ApiService {}

class _FakeFile extends Fake implements File {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
    registerFallbackValue(_FakeFile());
  });
  late AuthService authService;
  late MockApiService mockApiService;

  setUp(() {
    mockApiService = MockApiService();
    authService = AuthService(apiService: mockApiService);
  });

  group('AuthService Login', () {
    const email = 'test@example.com';
    const password = 'password123';

    test(
      'should return success true and user when login is successful',
      () async {
        // Arrange
        final userJson = {'id': 1, 'email': email, 'username': 'testuser'};

        final responseBody = jsonEncode({
          'access': 'access_token',
          'refresh': 'refresh_token',
          'user': userJson,
        });

        when(
          () => mockApiService.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(responseBody, 200));

        when(
          () => mockApiService.saveTokens(
            access: any(named: 'access'),
            refresh: any(named: 'refresh'),
          ),
        ).thenAnswer((_) async => {});

        // Act
        final result = await authService.login(email, password);

        // Assert
        expect(result['success'], true);
        expect(result['user'], isA<UserModel>());
        verify(
          () => mockApiService.post('/auth/login/', {
            'email': email,
            'password': password,
          }, requiresAuth: false),
        ).called(1);
        verify(
          () => mockApiService.saveTokens(
            access: 'access_token',
            refresh: 'refresh_token',
          ),
        ).called(1);
      },
    );

    test(
      'should return error message when credentials are wrong (401)',
      () async {
        final responseBody = jsonEncode({
          'detail': 'Credenciales incorrectas.',
        });
        when(
          () => mockApiService.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(responseBody, 401));

        final result = await authService.login(email, password);

        expect(result['success'], false);
        expect(result['message'], 'Email/usuario o contraseña incorrectos.');
      },
    );

    test(
      'should return deactivated message when account is inactive (401)',
      () async {
        final responseBody = jsonEncode({
          'detail': 'Esta cuenta está desactivada.',
        });
        when(
          () => mockApiService.post(
            any(),
            any(),
            requiresAuth: any(named: 'requiresAuth'),
          ),
        ).thenAnswer((_) async => http.Response(responseBody, 401));

        final result = await authService.login(email, password);

        expect(result['success'], false);
        expect(
          result['message'],
          'Esta cuenta está desactivada. Contacta con soporte.',
        );
      },
    );

    test('should return server error message on 500', () async {
      final responseBody = jsonEncode({'detail': 'Internal Server Error'});
      when(
        () => mockApiService.post(
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenAnswer((_) async => http.Response(responseBody, 500));

      final result = await authService.login(email, password);

      expect(result['success'], false);
      expect(result['message'], 'Error del servidor. Inténtalo más tarde.');
    });

    test('should return validation error on 400', () async {
      final responseBody = jsonEncode({
        'email': ['Enter a valid email address.'],
      });
      when(
        () => mockApiService.post(
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenAnswer((_) async => http.Response(responseBody, 400));

      final result = await authService.login('notanemail', password);

      expect(result['success'], false);
      expect(result['message'], 'Credenciales incorrectas.');
    });

    test('should return network error on SocketException', () async {
      when(
        () => mockApiService.post(
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenThrow(const SocketException('No connection'));

      final result = await authService.login(email, password);

      expect(result['success'], false);
      expect(result['message'], 'Sin conexión a internet. Comprueba tu red.');
    });

    test('should return timeout error on TimeoutException', () async {
      when(
        () => mockApiService.post(
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenThrow(TimeoutException('Timeout'));

      final result = await authService.login(email, password);

      expect(result['success'], false);
      expect(
        result['message'],
        'El servidor no responde. Inténtalo más tarde.',
      );
    });

    test('should return generic error on unexpected exception', () async {
      when(
        () => mockApiService.post(
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenThrow(Exception('unexpected'));

      final result = await authService.login(email, password);

      expect(result['success'], false);
      expect(result['message'], 'Error inesperado. Inténtalo de nuevo.');
    });

    test('should send identifier as email field to backend', () async {
      const username = 'myuser';
      final responseBody = jsonEncode({'detail': 'Credenciales incorrectas.'});
      when(
        () => mockApiService.post(
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenAnswer((_) async => http.Response(responseBody, 401));

      await authService.login(username, password);

      verify(
        () => mockApiService.post('/auth/login/', {
          'email': username,
          'password': password,
        }, requiresAuth: false),
      ).called(1);
    });
  });

  group('AuthService Register', () {
    const email = 'new@example.com';
    const username = 'newuser';
    const password = 'SecurePass1!';
    const passwordConfirm = 'SecurePass1!';

    void stubLoginSuccess() {
      final loginBody = jsonEncode({
        'access': 'access_token',
        'refresh': 'refresh_token',
        'user': {'id': 1, 'email': email, 'username': username},
      });
      when(
        () => mockApiService.post('/auth/login/', {
          'email': email,
          'password': password,
        }, requiresAuth: false),
      ).thenAnswer((_) async => http.Response(loginBody, 200));
      when(
        () => mockApiService.saveTokens(
          access: any(named: 'access'),
          refresh: any(named: 'refresh'),
        ),
      ).thenAnswer((_) async => {});
    }

    test('should register and login on 201', () async {
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response('', 201));
      stubLoginSuccess();

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], true);
      expect(result['user'], isA<UserModel>());
    });

    test('should send username in register body', () async {
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response('', 201));
      stubLoginSuccess();

      await authService.register(email, username, password, passwordConfirm);

      verify(
        () => mockApiService.post('/auth/register/', {
          'email': email,
          'username': username,
          'password': password,
          'password_confirm': passwordConfirm,
        }, requiresAuth: false),
      ).called(1);
    });

    test('should return translated error for duplicate email', () async {
      final body = jsonEncode({
        'email': ['Este email ya está registrado.'],
      });
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response(body, 400));

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], false);
      expect(result['message'], 'Este email ya está registrado.');
    });

    test('should return translated error for duplicate username', () async {
      final body = jsonEncode({
        'username': ['Este nombre de usuario ya está en uso.'],
      });
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response(body, 400));

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], false);
      expect(result['message'], 'Este nombre de usuario ya está en uso.');
    });

    test('should translate invalid email error to Spanish', () async {
      final body = jsonEncode({
        'email': ['Enter a valid email address.'],
      });
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response(body, 400));

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], false);
      expect(result['message'], 'Introduce un correo electrónico válido.');
    });

    test('should translate too short password error', () async {
      final body = jsonEncode({
        'password': [
          'This password is too short. It must contain at least 8 characters.',
        ],
      });
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response(body, 400));

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], false);
      expect(
        result['message'],
        'La contraseña debe tener al menos 8 caracteres.',
      );
    });

    test('should translate too common password error', () async {
      final body = jsonEncode({
        'password': ['This password is too common.'],
      });
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response(body, 400));

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], false);
      expect(result['message'], 'La contraseña es demasiado común.');
    });

    test('should translate entirely numeric password error', () async {
      final body = jsonEncode({
        'password': ['This password is entirely numeric.'],
      });
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response(body, 400));

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], false);
      expect(
        result['message'],
        'La contraseña no puede ser completamente numérica.',
      );
    });

    test('should return password_confirm mismatch error', () async {
      final body = jsonEncode({
        'password_confirm': ['Las contraseñas no coinciden.'],
      });
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response(body, 400));

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], false);
      expect(result['message'], 'Las contraseñas no coinciden.');
    });

    test('should prioritize email error over username error', () async {
      final body = jsonEncode({
        'email': ['Este email ya está registrado.'],
        'username': ['Este nombre de usuario ya está en uso.'],
      });
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response(body, 400));

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], false);
      expect(result['message'], 'Este email ya está registrado.');
    });

    test('should return server error message for 500', () async {
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], false);
      expect(
        result['message'],
        'Error interno del servidor. Inténtalo de nuevo más tarde.',
      );
    });

    test('should handle non_field_errors', () async {
      final body = jsonEncode({
        'non_field_errors': ['Algo salió mal.'],
      });
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response(body, 400));

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], false);
      expect(result['message'], 'Algo salió mal.');
    });

    test('should handle malformed JSON gracefully', () async {
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response('not json', 400));

      final result = await authService.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result['success'], false);
      expect(result['message'], 'Error inesperado. Inténtalo de nuevo.');
    });
  });

  group('AuthService checkUsername', () {
    test('should return true when username is available', () async {
      final body = jsonEncode({'available': true});
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response(body, 200));

      final result = await authService.checkUsername('freeuser');

      expect(result, true);
      verify(
        () => mockApiService.get(
          '/auth/check-username/?username=freeuser',
          requiresAuth: false,
        ),
      ).called(1);
    });

    test('should return false when username is taken', () async {
      final body = jsonEncode({'available': false});
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response(body, 200));

      final result = await authService.checkUsername('takenuser');

      expect(result, false);
    });

    test('should return null on non-200 response', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenAnswer((_) async => http.Response('', 500));

      final result = await authService.checkUsername('anyuser');

      expect(result, null);
    });

    test('should return null on network error', () async {
      when(
        () =>
            mockApiService.get(any(), requiresAuth: any(named: 'requiresAuth')),
      ).thenThrow(Exception('no connection'));

      final result = await authService.checkUsername('anyuser');

      expect(result, null);
    });
  });

  group('AuthService logout', () {
    test('clears tokens even when server logout fails', () async {
      when(
        () => mockApiService.getRefreshToken(),
      ).thenAnswer((_) async => 'ref');
      when(
        () => mockApiService.post(any(), any(), requiresAuth: true),
      ).thenThrow(Exception('server down'));
      when(() => mockApiService.clearTokens()).thenAnswer((_) async {});

      final result = await authService.logout();

      expect(result, true);
      verify(() => mockApiService.clearTokens()).called(1);
    });

    test('posts refresh token when available', () async {
      when(
        () => mockApiService.getRefreshToken(),
      ).thenAnswer((_) async => 'ref');
      when(
        () => mockApiService.post('/auth/logout/', {
          'refresh': 'ref',
        }, requiresAuth: true),
      ).thenAnswer((_) async => http.Response('', 200));
      when(() => mockApiService.clearTokens()).thenAnswer((_) async {});

      await authService.logout();

      verify(
        () => mockApiService.post('/auth/logout/', {
          'refresh': 'ref',
        }, requiresAuth: true),
      ).called(1);
    });
  });

  group('AuthService getCurrentUser', () {
    test('returns user on 200', () async {
      when(() => mockApiService.getToken()).thenAnswer((_) async => 'token');
      when(
        () => mockApiService.get('/perfil/me/', requiresAuth: true),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({'id': 1, 'email': 'a@b.com', 'username': 'user'}),
          200,
        ),
      );

      final user = await authService.getCurrentUser();

      expect(user, isNotNull);
      expect(user!.email, 'a@b.com');
    });

    test('returns null and clears tokens on 401', () async {
      when(() => mockApiService.getToken()).thenAnswer((_) async => 'token');
      when(
        () => mockApiService.get('/perfil/me/', requiresAuth: true),
      ).thenAnswer((_) async => http.Response('', 401));
      when(() => mockApiService.clearTokens()).thenAnswer((_) async {});

      final user = await authService.getCurrentUser();

      expect(user, isNull);
      verify(() => mockApiService.clearTokens()).called(1);
    });

    test('returns null when no token', () async {
      when(() => mockApiService.getToken()).thenAnswer((_) async => null);

      final user = await authService.getCurrentUser();
      expect(user, isNull);
    });

    test('returns null on server error', () async {
      when(() => mockApiService.getToken()).thenAnswer((_) async => 'token');
      when(
        () => mockApiService.get('/perfil/me/', requiresAuth: true),
      ).thenAnswer((_) async => http.Response('', 500));

      final user = await authService.getCurrentUser();
      expect(user, isNull);
    });

    test('returns null on network error', () async {
      when(() => mockApiService.getToken()).thenAnswer((_) async => 'token');
      when(
        () => mockApiService.get('/perfil/me/', requiresAuth: true),
      ).thenThrow(const SocketException('offline'));

      final user = await authService.getCurrentUser();
      expect(user, isNull);
    });
  });

  group('AuthService updateProfile', () {
    test('returns success true for empty data', () async {
      final result = await authService.updateProfile({});
      expect(result['success'], true);
    });

    test('returns success on 200', () async {
      when(
        () => mockApiService.patch('/perfil/me/', {
          'bio': 'hola',
        }, requiresAuth: true),
      ).thenAnswer((_) async => http.Response('', 200));

      final result = await authService.updateProfile({'bio': 'hola'});
      expect(result['success'], true);
    });

    test('returns error message on failure', () async {
      when(
        () => mockApiService.patch(any(), any(), requiresAuth: true),
      ).thenAnswer(
        (_) async => http.Response(jsonEncode({'detail': 'Invalid'}), 400),
      );

      final result = await authService.updateProfile({'bio': 'x'});
      expect(result['success'], false);
      expect(result['message'], 'Invalid');
    });

    test('returns network error on SocketException', () async {
      when(
        () => mockApiService.patch(any(), any(), requiresAuth: true),
      ).thenThrow(const SocketException('offline'));

      final result = await authService.updateProfile({'bio': 'x'});
      expect(result['success'], false);
      expect(result['message'], contains('Sin conexión'));
    });

    test('returns timeout error on TimeoutException', () async {
      when(
        () => mockApiService.patch(any(), any(), requiresAuth: true),
      ).thenThrow(TimeoutException('timeout'));

      final result = await authService.updateProfile({'bio': 'x'});
      expect(result['success'], false);
      expect(result['message'], contains('servidor no responde'));
    });

    test('returns generic error on unexpected exception', () async {
      when(
        () => mockApiService.patch(any(), any(), requiresAuth: true),
      ).thenThrow(Exception('unexpected'));

      final result = await authService.updateProfile({'bio': 'x'});
      expect(result['success'], false);
      expect(result['message'], 'Error inesperado al actualizar el perfil.');
    });
  });

  group('AuthService password flows', () {
    test('requestPasswordReset succeeds on 200', () async {
      when(
        () => mockApiService.post(
          '/auth/password-reset/',
          any(),
          requiresAuth: false,
        ),
      ).thenAnswer((_) async => http.Response('', 200));

      final result = await authService.requestPasswordReset('user@test.com');
      expect(result['success'], true);
    });

    test('confirmPasswordReset succeeds on 200', () async {
      when(
        () => mockApiService.post(
          '/auth/password-reset/confirm/',
          any(),
          requiresAuth: false,
        ),
      ).thenAnswer((_) async => http.Response('', 200));

      final result = await authService.confirmPasswordReset(
        email: 'user@test.com',
        code: '123456',
        newPassword: 'NewPass123!',
        confirmPassword: 'NewPass123!',
      );
      expect(result['success'], true);
    });

    test('changePassword succeeds on 200', () async {
      when(
        () => mockApiService.post(
          '/perfil/me/change-password/',
          any(),
          requiresAuth: true,
        ),
      ).thenAnswer((_) async => http.Response('', 200));

      final result = await authService.changePassword(
        'old',
        'new12345',
        'new12345',
      );
      expect(result['success'], true);
    });

    test('requestPasswordReset returns error on failure', () async {
      when(
        () => mockApiService.post(
          '/auth/password-reset/',
          any(),
          requiresAuth: false,
        ),
      ).thenAnswer(
        (_) async =>
            http.Response(jsonEncode({'detail': 'Email inválido'}), 400),
      );

      final result = await authService.requestPasswordReset('bad');
      expect(result['success'], false);
      expect(result['message'], 'Email inválido');
    });

    test('requestPasswordReset handles SocketException', () async {
      when(
        () => mockApiService.post(
          '/auth/password-reset/',
          any(),
          requiresAuth: false,
        ),
      ).thenThrow(const SocketException('offline'));

      final result = await authService.requestPasswordReset('user@test.com');
      expect(result['success'], false);
      expect(result['message'], contains('Sin conexión'));
    });

    test('requestPasswordReset handles TimeoutException', () async {
      when(
        () => mockApiService.post(
          '/auth/password-reset/',
          any(),
          requiresAuth: false,
        ),
      ).thenThrow(TimeoutException('timeout'));

      final result = await authService.requestPasswordReset('user@test.com');
      expect(result['success'], false);
      expect(result['message'], contains('servidor no responde'));
    });

    test('confirmPasswordReset parses invalid code message', () async {
      when(
        () => mockApiService.post(
          '/auth/password-reset/confirm/',
          any(),
          requiresAuth: false,
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({'detail': 'Código incorrecto o expirado.'}),
          400,
        ),
      );

      final result = await authService.confirmPasswordReset(
        email: 'user@test.com',
        code: '000000',
        newPassword: 'NewPass123!',
        confirmPassword: 'NewPass123!',
      );

      expect(result['success'], false);
      expect(result['message'], 'Código incorrecto o expirado.');
    });

    test('confirmPasswordReset translates short password error', () async {
      when(
        () => mockApiService.post(
          '/auth/password-reset/confirm/',
          any(),
          requiresAuth: false,
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'new_password': [
              'This password is too short. It must contain at least 8 characters.',
            ],
          }),
          400,
        ),
      );

      final result = await authService.confirmPasswordReset(
        email: 'user@test.com',
        code: '123456',
        newPassword: 'short',
        confirmPassword: 'short',
      );

      expect(result['success'], false);
      expect(
        result['message'],
        'La contraseña debe tener al menos 8 caracteres.',
      );
    });

    test('changePassword handles TimeoutException', () async {
      when(
        () => mockApiService.post(
          '/perfil/me/change-password/',
          any(),
          requiresAuth: true,
        ),
      ).thenThrow(TimeoutException('timeout'));

      final result = await authService.changePassword(
        'old',
        'new12345',
        'new12345',
      );
      expect(result['success'], false);
      expect(result['message'], contains('servidor no responde'));
    });
  });

  group('AuthService uploadAvatar', () {
    test('returns avatar url on success', () async {
      when(
        () => mockApiService.multipartPost(
          '/perfil/me/avatar/',
          'avatar',
          any(),
          requiresAuth: true,
        ),
      ).thenAnswer(
        (_) async =>
            http.Response(jsonEncode({'avatar': 'http://img.test/a.png'}), 200),
      );

      final file = File('avatar_test.png');
      if (!file.existsSync()) {
        await file.writeAsBytes([1, 2, 3]);
      }
      addTearDown(() {
        if (file.existsSync()) file.deleteSync();
      });

      final result = await authService.uploadAvatar(file);
      expect(result['success'], true);
      expect(result['avatar'], 'http://img.test/a.png');
    });

    test('returns error on upload failure', () async {
      when(
        () => mockApiService.multipartPost(
          any(),
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenAnswer(
        (_) async =>
            http.Response(jsonEncode({'detail': 'Invalid image'}), 400),
      );

      final file = File('avatar_fail_test.png');
      if (!file.existsSync()) {
        await file.writeAsBytes([1, 2, 3]);
      }
      addTearDown(() {
        if (file.existsSync()) file.deleteSync();
      });

      final result = await authService.uploadAvatar(file);
      expect(result['success'], false);
      expect(result['message'], 'Invalid image');
    });

    test('handles SocketException on upload', () async {
      when(
        () => mockApiService.multipartPost(
          any(),
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenThrow(const SocketException('offline'));

      final file = File('avatar_socket_test.png');
      if (!file.existsSync()) {
        await file.writeAsBytes([1, 2, 3]);
      }
      addTearDown(() {
        if (file.existsSync()) file.deleteSync();
      });

      final result = await authService.uploadAvatar(file);
      expect(result['success'], false);
      expect(result['message'], contains('Sin conexión'));
    });

    test('handles TimeoutException on upload', () async {
      when(
        () => mockApiService.multipartPost(
          any(),
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenThrow(TimeoutException('timeout'));

      final file = File('avatar_timeout_test.png');
      if (!file.existsSync()) {
        await file.writeAsBytes([1, 2, 3]);
      }
      addTearDown(() {
        if (file.existsSync()) file.deleteSync();
      });

      final result = await authService.uploadAvatar(file);
      expect(result['success'], false);
      expect(result['message'], contains('servidor no responde'));
    });

    test('handles unexpected exception on upload', () async {
      when(
        () => mockApiService.multipartPost(
          any(),
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenThrow(Exception('unexpected'));

      final file = File('avatar_unexpected_test.png');
      if (!file.existsSync()) {
        await file.writeAsBytes([1, 2, 3]);
      }
      addTearDown(() {
        if (file.existsSync()) file.deleteSync();
      });

      final result = await authService.uploadAvatar(file);
      expect(result['success'], false);
      expect(result['message'], 'Error inesperado al subir la foto de perfil.');
    });
  });

  group('AuthService gustos', () {
    test('getUserGustos parses list of ints', () async {
      when(() => mockApiService.getToken()).thenAnswer((_) async => 'token');
      when(
        () => mockApiService.get('/perfil/me/gustos/', requiresAuth: true),
      ).thenAnswer((_) async => http.Response(jsonEncode([1, 2, 3]), 200));

      final gustos = await authService.getUserGustos();
      expect(gustos, [1, 2, 3]);
    });

    test('getUserGustos parses list of maps', () async {
      when(() => mockApiService.getToken()).thenAnswer((_) async => 'token');
      when(
        () => mockApiService.get('/perfil/me/gustos/', requiresAuth: true),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode([
            {'id': 4},
            {'id': 5},
          ]),
          200,
        ),
      );

      final gustos = await authService.getUserGustos();
      expect(gustos, [4, 5]);
    });

    test('updateUserGustos succeeds on 200', () async {
      when(
        () =>
            mockApiService.put('/perfil/me/gustos/', any(), requiresAuth: true),
      ).thenAnswer((_) async => http.Response('', 200));

      final result = await authService.updateUserGustos([1, 2]);
      expect(result['success'], true);
    });

    test('getUserGustos returns empty list when no token', () async {
      when(() => mockApiService.getToken()).thenAnswer((_) async => null);

      final gustos = await authService.getUserGustos();
      expect(gustos, isEmpty);
    });

    test('getUserGustos returns empty list on API error', () async {
      when(() => mockApiService.getToken()).thenAnswer((_) async => 'token');
      when(
        () => mockApiService.get('/perfil/me/gustos/', requiresAuth: true),
      ).thenAnswer((_) async => http.Response('', 500));

      final gustos = await authService.getUserGustos();
      expect(gustos, isEmpty);
    });

    test('updateUserGustos handles SocketException', () async {
      when(
        () =>
            mockApiService.put('/perfil/me/gustos/', any(), requiresAuth: true),
      ).thenThrow(const SocketException('offline'));

      final result = await authService.updateUserGustos([1]);
      expect(result['success'], false);
      expect(result['message'], contains('Sin conexión'));
    });

    test('updateUserGustos returns API error message', () async {
      when(
        () =>
            mockApiService.put('/perfil/me/gustos/', any(), requiresAuth: true),
      ).thenAnswer(
        (_) async =>
            http.Response(jsonEncode({'detail': 'Invalid gustos'}), 400),
      );

      final result = await authService.updateUserGustos([99]);
      expect(result['success'], false);
      expect(result['message'], 'Invalid gustos');
    });

    test('updateUserGustos handles TimeoutException', () async {
      when(
        () =>
            mockApiService.put('/perfil/me/gustos/', any(), requiresAuth: true),
      ).thenThrow(TimeoutException('timeout'));

      final result = await authService.updateUserGustos([1]);
      expect(result['success'], false);
      expect(result['message'], contains('servidor no responde'));
    });
  });

  group('AuthService register error translations', () {
    test('register translates password similar to email error', () async {
      final body = jsonEncode({
        'password': ['The password is too similar to the email address.'],
      });
      when(
        () =>
            mockApiService.post('/auth/register/', any(), requiresAuth: false),
      ).thenAnswer((_) async => http.Response(body, 400));

      final result = await authService.register(
        'user@test.com',
        'user123',
        'user@test.com123',
        'user@test.com123',
      );

      expect(result['success'], false);
      expect(
        result['message'],
        'La contraseña es demasiado similar al correo electrónico.',
      );
    });
  });

  group('AuthService registerFCMToken', () {
    test('completes without throwing on success', () async {
      when(
        () => mockApiService.post(
          '/notifications/dispositivo/',
          any(),
          requiresAuth: true,
        ),
      ).thenAnswer((_) async => http.Response('', 201));

      await expectLater(authService.registerFCMToken('fcm-token'), completes);
    });

    test('completes without throwing when API returns error status', () async {
      when(
        () => mockApiService.post(
          '/notifications/dispositivo/',
          any(),
          requiresAuth: true,
        ),
      ).thenAnswer((_) async => http.Response('', 500));

      await expectLater(authService.registerFCMToken('fcm-token'), completes);
    });
  });

  group('AuthService changePassword errors', () {
    test('returns parsed error message on failure', () async {
      when(
        () => mockApiService.post(
          '/perfil/me/change-password/',
          any(),
          requiresAuth: true,
        ),
      ).thenAnswer(
        (_) async =>
            http.Response(jsonEncode({'detail': 'Wrong password'}), 400),
      );

      final result = await authService.changePassword(
        'old',
        'new12345',
        'new12345',
      );
      expect(result['success'], false);
      expect(result['message'], 'Wrong password');
    });
  });
}
