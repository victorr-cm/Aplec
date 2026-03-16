import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:aplec/services/auth_service.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/models/user_model.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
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

    test('should return success false when login fails', () async {
      // Arrange
      final responseBody = jsonEncode({'detail': 'Invalid credentials'});
      when(
        () => mockApiService.post(
          any(),
          any(),
          requiresAuth: any(named: 'requiresAuth'),
        ),
      ).thenAnswer((_) async => http.Response(responseBody, 401));

      // Act
      final result = await authService.login(email, password);

      // Assert
      expect(result['success'], false);
      expect(result['message'], 'Invalid credentials');
    });
  });
}
