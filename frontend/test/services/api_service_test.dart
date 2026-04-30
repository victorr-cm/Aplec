import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:aplec/services/api_service.dart';

class MockHttpClient extends Mock implements http.Client {}

void main() {
  late ApiService apiService;
  late MockHttpClient mockHttpClient;

  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
    registerFallbackValue(Uri.parse('http://localhost'));
  });

  setUp(() {
    mockHttpClient = MockHttpClient();
    apiService = ApiService(client: mockHttpClient);
  });

  group('ApiService Tests', () {
    test('get should call client.get with correct URL', () async {
      when(
        () => mockHttpClient.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response('{}', 200));

      await apiService.get('/test/', requiresAuth: false);

      verify(
        () => mockHttpClient.get(
          Uri.parse('${ApiService.baseUrl}/test/'),
          headers: any(named: 'headers'),
        ),
      ).called(1);
    });

    test('post should call client.post with correct body', () async {
      final body = {'key': 'value'};
      when(
        () => mockHttpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async => http.Response('{}', 201));

      await apiService.post('/test/', body, requiresAuth: false);

      verify(
        () => mockHttpClient.post(
          Uri.parse('${ApiService.baseUrl}/test/'),
          headers: any(named: 'headers'),
          body: jsonEncode(body),
        ),
      ).called(1);
    });
  });
}
