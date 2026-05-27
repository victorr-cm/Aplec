import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:aplec/services/api_service.dart';

class MockHttpClient extends Mock implements http.Client {}

void main() {
  late ApiService apiService;
  late MockHttpClient mockHttpClient;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
    registerFallbackValue(Uri.parse('http://localhost'));
    registerFallbackValue(<String, String>{});
    registerFallbackValue(
      http.MultipartRequest('POST', Uri.parse('http://localhost')),
    );

    const secureStorageChannel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (call) async => null);
  });

  setUp(() {
    mockHttpClient = MockHttpClient();
    apiService = ApiService(client: mockHttpClient);
  });

  group('ApiService baseUrl', () {
    test('uses API_BASE_URL from dotenv', () {
      expect(ApiService.baseUrl, 'http://test.com/api');
    });
  });

  group('ApiService HTTP verbs', () {
    test('get calls client.get with correct URL', () async {
      when(
        () => mockHttpClient.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response('{}', 200));

      await apiService.get('/test/', requiresAuth: false);

      verify(
        () => mockHttpClient.get(
          Uri.parse('http://test.com/api/test/'),
          headers: any(named: 'headers'),
        ),
      ).called(1);
    });

    test('post calls client.post with encoded body', () async {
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
          Uri.parse('http://test.com/api/test/'),
          headers: any(named: 'headers'),
          body: jsonEncode(body),
        ),
      ).called(1);
    });

    test('put calls client.put with encoded body', () async {
      final body = {'key': 'value'};
      when(
        () => mockHttpClient.put(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async => http.Response('{}', 200));

      await apiService.put('/test/', body, requiresAuth: false);

      verify(
        () => mockHttpClient.put(
          Uri.parse('http://test.com/api/test/'),
          headers: any(named: 'headers'),
          body: jsonEncode(body),
        ),
      ).called(1);
    });

    test('patch calls client.patch with encoded body', () async {
      final body = {'key': 'value'};
      when(
        () => mockHttpClient.patch(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async => http.Response('{}', 200));

      await apiService.patch('/test/', body, requiresAuth: false);

      verify(
        () => mockHttpClient.patch(
          Uri.parse('http://test.com/api/test/'),
          headers: any(named: 'headers'),
          body: jsonEncode(body),
        ),
      ).called(1);
    });

    test('delete calls client.delete', () async {
      when(
        () => mockHttpClient.delete(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response('', 204));

      await apiService.delete('/test/', requiresAuth: false);

      verify(
        () => mockHttpClient.delete(
          Uri.parse('http://test.com/api/test/'),
          headers: any(named: 'headers'),
        ),
      ).called(1);
    });

    test('post rethrows SocketException', () async {
      when(
        () => mockHttpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenThrow(const SocketException('offline'));

      expect(
        () => apiService.post('/test/', {}, requiresAuth: false),
        throwsA(isA<SocketException>()),
      );
    });

    test('get rethrows TimeoutException', () async {
      when(
        () => mockHttpClient.get(any(), headers: any(named: 'headers')),
      ).thenThrow(TimeoutException('timeout'));

      expect(
        () => apiService.get('/test/', requiresAuth: false),
        throwsA(isA<TimeoutException>()),
      );
    });
  });

  group('ApiService multipart', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('aplec_multipart_');
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    http.StreamedResponse _okResponse() {
      return http.StreamedResponse(
        Stream.value(utf8.encode('{"ok":true}')),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    test('postMultipart sends multipart POST request', () async {
      when(
        () => mockHttpClient.send(any()),
      ).thenAnswer((_) async => _okResponse());

      final response = await apiService.postMultipart('/upload/', {
        'name': 'test',
      });

      expect(response.statusCode, 200);
      verify(() => mockHttpClient.send(any())).called(1);
    });

    test('postMultipart with file path attaches file', () async {
      final file = File('${tempDir.path}/photo.jpg');
      await file.writeAsBytes([1, 2, 3]);

      when(() => mockHttpClient.send(any())).thenAnswer((invocation) async {
        final request =
            invocation.positionalArguments[0] as http.MultipartRequest;
        expect(request.method, 'POST');
        expect(request.files, isNotEmpty);
        return _okResponse();
      });

      await apiService.postMultipart('/upload/', {
        'title': 'Event',
      }, filePath: file.path);

      verify(() => mockHttpClient.send(any())).called(1);
    });

    test('putMultipart sends multipart PUT request', () async {
      when(() => mockHttpClient.send(any())).thenAnswer((invocation) async {
        final request =
            invocation.positionalArguments[0] as http.MultipartRequest;
        expect(request.method, 'PUT');
        return _okResponse();
      });

      await apiService.putMultipart('/upload/1/', {'title': 'Updated'});

      verify(() => mockHttpClient.send(any())).called(1);
    });

    test('multipartPost sends file with field key', () async {
      final file = File('${tempDir.path}/avatar.png');
      await file.writeAsBytes([4, 5, 6]);

      when(() => mockHttpClient.send(any())).thenAnswer((invocation) async {
        final request =
            invocation.positionalArguments[0] as http.MultipartRequest;
        expect(request.method, 'POST');
        expect(request.files.single.field, 'avatar');
        return _okResponse();
      });

      final response = await apiService.multipartPost(
        '/avatar/',
        'avatar',
        file,
        requiresAuth: false,
      );

      expect(response.statusCode, 200);
    });

    test('postMultipart rethrows SocketException', () async {
      when(
        () => mockHttpClient.send(any()),
      ).thenThrow(const SocketException('offline'));

      expect(
        () => apiService.postMultipart('/upload/', {}),
        throwsA(isA<SocketException>()),
      );
    });
  });
}
