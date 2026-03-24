import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/services/auth_service.dart';
import 'package:aplec/models/user_model.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  late AuthProvider authProvider;
  late MockAuthService mockAuthService;

  setUp(() {
    mockAuthService = MockAuthService();
    // We mock getCurrentUser to return null by default for the constructor's checkAuthStatus
    when(() => mockAuthService.getCurrentUser()).thenAnswer((_) async => null);
    authProvider = AuthProvider(authService: mockAuthService);
  });

  group('AuthProvider Login', () {
    const email = 'test@example.com';
    const password = 'password123';

    test('should update user and status when login is successful', () async {
      // Arrange
      final user = UserModel(id: 1, email: email, username: 'testuser');

      when(
        () => mockAuthService.login(email, password),
      ).thenAnswer((_) async => {'success': true, 'user': user});

      when(
        () => mockAuthService.getCurrentUser(),
      ).thenAnswer((_) async => user);

      // Act
      final loginFuture = authProvider.login(email, password);

      // Assert status is loading
      expect(authProvider.isLoading, true);

      final result = await loginFuture;

      expect(result, true);
      expect(authProvider.currentUser, user);
      expect(authProvider.isLoading, false);
      expect(authProvider.isAuthenticated, true);
      verify(() => mockAuthService.login(email, password)).called(1);
    });

    test('should update error when login fails', () async {
      // Arrange
      when(() => mockAuthService.login(email, password)).thenAnswer(
        (_) async => {'success': false, 'message': 'Error credenciales'},
      );

      // Act
      final result = await authProvider.login(email, password);

      // Assert
      expect(result, false);
      expect(authProvider.currentUser, null);
      expect(authProvider.error, 'Error credenciales');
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

    test('should handle connection error during register', () async {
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
}
