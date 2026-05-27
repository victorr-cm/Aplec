import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:aplec/models/user_model.dart';

class MockAuthService extends Mock implements AuthService {}

class _FakeFile extends Fake implements File {}

void main() {
  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
    registerFallbackValue(_FakeFile());
  });

  late AuthProvider authProvider;
  late MockAuthService mockAuthService;

  setUp(() {
    mockAuthService = MockAuthService();
    when(() => mockAuthService.getCurrentUser()).thenAnswer((_) async => null);
    authProvider = AuthProvider(authService: mockAuthService);
  });

  group('AuthProvider Login', () {
    const identifier = 'test@example.com';
    const password = 'password123';

    test('should update user and status when login is successful', () async {
      final user = UserModel(id: 1, email: identifier, username: 'testuser');

      when(
        () => mockAuthService.login(identifier, password),
      ).thenAnswer((_) async => {'success': true, 'user': user});

      when(
        () => mockAuthService.getCurrentUser(),
      ).thenAnswer((_) async => user);

      final loginFuture = authProvider.login(identifier, password);

      expect(authProvider.isLoading, true);

      final result = await loginFuture;

      expect(result, true);
      expect(authProvider.currentUser, user);
      expect(authProvider.isLoading, false);
      expect(authProvider.isAuthenticated, true);
      verify(() => mockAuthService.login(identifier, password)).called(1);
    });

    test('should update error when login fails', () async {
      when(() => mockAuthService.login(identifier, password)).thenAnswer(
        (_) async => {
          'success': false,
          'message': 'Email/usuario o contraseña incorrectos.',
        },
      );

      final result = await authProvider.login(identifier, password);

      expect(result, false);
      expect(authProvider.currentUser, null);
      expect(authProvider.error, 'Email/usuario o contraseña incorrectos.');
      expect(authProvider.isLoading, false);
    });

    test('should accept username as identifier', () async {
      const username = 'myuser';

      when(() => mockAuthService.login(username, password)).thenAnswer(
        (_) async => {'success': false, 'message': 'Credenciales incorrectas.'},
      );

      final result = await authProvider.login(username, password);

      expect(result, false);
      verify(() => mockAuthService.login(username, password)).called(1);
    });

    test('should handle SocketException during login', () async {
      when(
        () => mockAuthService.login(identifier, password),
      ).thenThrow(const SocketException('No connection'));

      final result = await authProvider.login(identifier, password);

      expect(result, false);
      expect(authProvider.error, 'Sin conexión a internet. Comprueba tu red.');
      expect(authProvider.isLoading, false);
    });

    test('should handle TimeoutException during login', () async {
      when(
        () => mockAuthService.login(identifier, password),
      ).thenThrow(TimeoutException('Timeout'));

      final result = await authProvider.login(identifier, password);

      expect(result, false);
      expect(
        authProvider.error,
        'El servidor no responde. Inténtalo más tarde.',
      );
      expect(authProvider.isLoading, false);
    });

    test('should handle generic exception during login', () async {
      when(
        () => mockAuthService.login(identifier, password),
      ).thenThrow(Exception('unexpected'));

      final result = await authProvider.login(identifier, password);

      expect(result, false);
      expect(authProvider.error, 'Error de conexión con el servidor.');
      expect(authProvider.isLoading, false);
    });
  });

  group('AuthProvider loginWithGoogle', () {
    test('should update user when Google login succeeds', () async {
      final user = UserModel(
        id: 1,
        email: 'google@test.com',
        username: 'googleuser',
      );

      when(() => mockAuthService.loginWithGoogle()).thenAnswer(
        (_) async => {'success': true, 'user': user, 'is_new_user': false},
      );

      when(
        () => mockAuthService.getCurrentUser(),
      ).thenAnswer((_) async => user);

      final result = await authProvider.loginWithGoogle();

      expect(result, true);
      expect(authProvider.currentUser, user);
      expect(authProvider.isAuthenticated, true);
      expect(authProvider.isLoading, false);
    });

    test(
      'should return false without error when user cancels Google sign-in',
      () async {
        when(
          () => mockAuthService.loginWithGoogle(),
        ).thenAnswer((_) async => {'success': false, 'cancelled': true});

        final result = await authProvider.loginWithGoogle();

        expect(result, false);
        expect(authProvider.error, null);
        expect(authProvider.isLoading, false);
      },
    );

    test('should update error when Google login fails', () async {
      when(() => mockAuthService.loginWithGoogle()).thenAnswer(
        (_) async => {
          'success': false,
          'message': 'Error al autenticar con Google. Inténtalo de nuevo.',
        },
      );

      final result = await authProvider.loginWithGoogle();

      expect(result, false);
      expect(
        authProvider.error,
        'Error al autenticar con Google. Inténtalo de nuevo.',
      );
      expect(authProvider.isLoading, false);
    });

    test('should handle SocketException during Google login', () async {
      when(
        () => mockAuthService.loginWithGoogle(),
      ).thenThrow(const SocketException('No connection'));

      final result = await authProvider.loginWithGoogle();

      expect(result, false);
      expect(authProvider.error, 'Sin conexión a internet. Comprueba tu red.');
      expect(authProvider.isLoading, false);
    });

    test('should handle generic exception during Google login', () async {
      when(
        () => mockAuthService.loginWithGoogle(),
      ).thenThrow(Exception('unexpected'));

      final result = await authProvider.loginWithGoogle();

      expect(result, false);
      expect(authProvider.error, 'Error al iniciar sesión con Google.');
      expect(authProvider.isLoading, false);
    });
  });

  group('AuthProvider Register', () {
    const email = 'new@example.com';
    const username = 'newuser';
    const password = 'SecurePass1!';
    const passwordConfirm = 'SecurePass1!';

    test('should update user when register is successful', () async {
      final user = UserModel(id: 2, email: email, username: username);

      when(
        () => mockAuthService.register(
          email,
          username,
          password,
          passwordConfirm,
        ),
      ).thenAnswer((_) async => {'success': true, 'user': user});

      when(
        () => mockAuthService.getCurrentUser(),
      ).thenAnswer((_) async => user);

      final registerFuture = authProvider.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(authProvider.isLoading, true);

      final result = await registerFuture;

      expect(result, true);
      expect(authProvider.currentUser, user);
      expect(authProvider.isAuthenticated, true);
      expect(authProvider.isLoading, false);
    });

    test('should update error when register fails', () async {
      when(
        () => mockAuthService.register(
          email,
          username,
          password,
          passwordConfirm,
        ),
      ).thenAnswer(
        (_) async => {
          'success': false,
          'message': 'Este email ya está registrado.',
        },
      );

      final result = await authProvider.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result, false);
      expect(authProvider.currentUser, null);
      expect(authProvider.error, 'Este email ya está registrado.');
      expect(authProvider.isLoading, false);
    });

    test('should handle SocketException during register', () async {
      when(
        () => mockAuthService.register(
          email,
          username,
          password,
          passwordConfirm,
        ),
      ).thenThrow(const SocketException('No connection'));

      final result = await authProvider.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result, false);
      expect(authProvider.error, 'Sin conexión a internet. Comprueba tu red.');
      expect(authProvider.isLoading, false);
    });

    test('should handle TimeoutException during register', () async {
      when(
        () => mockAuthService.register(
          email,
          username,
          password,
          passwordConfirm,
        ),
      ).thenThrow(TimeoutException('Timeout'));

      final result = await authProvider.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result, false);
      expect(
        authProvider.error,
        'El servidor no responde. Inténtalo más tarde.',
      );
      expect(authProvider.isLoading, false);
    });

    test('should handle generic exception during register', () async {
      when(
        () => mockAuthService.register(
          email,
          username,
          password,
          passwordConfirm,
        ),
      ).thenThrow(Exception('connection failed'));

      final result = await authProvider.register(
        email,
        username,
        password,
        passwordConfirm,
      );

      expect(result, false);
      expect(authProvider.error, 'Error de conexión con el servidor.');
      expect(authProvider.isLoading, false);
    });
  });

  group('AuthProvider updateProfile', () {
    test('returns success and refreshes user on successful update', () async {
      final user = UserModel(id: 1, email: 'a@b.com', username: 'old');
      final updated = UserModel(id: 1, email: 'a@b.com', username: 'new');

      when(
        () => mockAuthService.getCurrentUser(),
      ).thenAnswer((_) async => user);
      when(
        () => mockAuthService.updateProfile(any()),
      ).thenAnswer((_) async => {'success': true});

      final provider = AuthProvider(authService: mockAuthService);
      await provider.checkAuthStatus();

      when(
        () => mockAuthService.getCurrentUser(),
      ).thenAnswer((_) async => updated);

      final result = await provider.updateProfile(username: 'new', bio: 'bio');

      expect(result['success'], true);
      expect(provider.currentUser?.username, 'new');
    });

    test('returns failure message when update fails', () async {
      when(
        () => mockAuthService.updateProfile(any()),
      ).thenAnswer((_) async => {'success': false, 'message': 'Invalid'});

      final result = await authProvider.updateProfile(username: 'x');

      expect(result['success'], false);
      expect(result['message'], 'Invalid');
      expect(authProvider.error, 'Invalid');
    });

    test('handles exception during updateProfile', () async {
      when(
        () => mockAuthService.updateProfile(any()),
      ).thenThrow(Exception('network'));

      final result = await authProvider.updateProfile(username: 'x');

      expect(result['success'], false);
      expect(authProvider.error, 'Error de conexión con el servidor.');
    });
  });

  group('AuthProvider changeAvatar', () {
    test('returns success when upload succeeds', () async {
      final file = File('avatar_test.jpg');
      if (!file.existsSync()) {
        await file.writeAsBytes([1, 2, 3]);
      }
      addTearDown(() {
        if (file.existsSync()) file.deleteSync();
      });

      when(() => mockAuthService.uploadAvatar(any())).thenAnswer(
        (_) async => {'success': true, 'avatar': 'http://img/a.png'},
      );
      when(() => mockAuthService.getCurrentUser()).thenAnswer(
        (_) async => UserModel(id: 1, email: 'a@b.com', username: 'u'),
      );

      final result = await authProvider.changeAvatar(file);

      expect(result['success'], true);
    });
  });
}
