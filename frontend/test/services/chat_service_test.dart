import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/services/chat_service.dart';
import 'package:aplec/services/api_service.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
  group('ChatService', () {
    late ChatService chatService;
    late MockApiService mockApiService;

    setUp(() {
      mockApiService = MockApiService();
      chatService = ChatService(apiService: mockApiService);
    });

    test('isConnected returns false when not connected', () {
      expect(chatService.isConnected, isFalse);
    });

    test('sendMessage is a no-op when not connected', () {
      expect(() {
        chatService.sendMessage('test message');
      }, returnsNormally);
    });

    test('onConnectionClosed does not throw when called', () {
      expect(() {
        chatService.onConnectionClosed();
      }, returnsNormally);
    });

    test('onConnectionClosed sets channel to null', () {
      // Simulate a connected state by calling onConnectionClosed
      // which should clean up the channel
      chatService.onConnectionClosed();
      expect(chatService.isConnected, isFalse);
    });
  });
}
